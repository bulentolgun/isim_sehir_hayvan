import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/foundation.dart';

const isimSehirRoundLength = Duration(seconds: 90);
const isimSehirEarlyFinishLength = Duration(seconds: 20);
const isimSehirSubmissionGrace = Duration(seconds: 15);

int isimSehirWinBonus(int score, Iterable<int> opponents) =>
    opponents.every((opponent) => score > opponent) ? 100 : 0;

DateTime? isimSehirDeadline(Map<String, dynamic> room) {
  final started = room['turBaslangici'] as Timestamp?;
  if (started == null) return null;
  final normal = started.toDate().toUtc().add(isimSehirRoundLength);
  final early = (room['erkenBitisBaslangici'] as Timestamp?)
      ?.toDate()
      .toUtc()
      .add(isimSehirEarlyFinishLength);
  return early != null && early.isBefore(normal) ? early : normal;
}

Map<String, int> isimSehirTotals(
  Map<String, dynamic> categories,
  String earlyFinisher,
) {
  return categories.map((name, raw) {
    final scores = Map<String, int>.from(raw as Map);
    return MapEntry(
      name,
      scores.values.fold(name == earlyFinisher ? 10 : 0, (sum, v) => sum + v),
    );
  });
}

class IsimSehirMatch {
  IsimSehirMatch(String roomCode)
      : room = FirebaseFirestore.instance.collection('odalar').doc(roomCode);

  final DocumentReference<Map<String, dynamic>> room;

  static List<String> activePlayers(Map<String, dynamic> data) =>
      List<String>.from(data['aktifOyuncular'] ?? data['oyuncular'] ?? []);

  static int roundNumber(Map<String, dynamic> data) =>
      (data['mevcutTur'] as num?)?.toInt() ?? 1;

  static Map<String, dynamic> field(Map<String, dynamic> data, String name) =>
      Map<String, dynamic>.from(data[name] as Map? ?? const {});

  bool _playing(Map<String, dynamic> data, int round, String player) =>
      data['durum'] == 'BASLADI' &&
      roundNumber(data) == round &&
      activePlayers(data).contains(player);

  Future<bool> endEarly(int round, String player) {
    return FirebaseFirestore.instance.runTransaction((tx) async {
      final data = (await tx.get(room)).data();
      if (data == null ||
          !_playing(data, round, player) ||
          field(data, 'puanlar').isNotEmpty ||
          field(data, 'cevaplar').containsKey(player) ||
          (data['erkenBitiren'] ?? '') != '') return false;
      tx.update(room, {
        'erkenBitiren': player,
        'erkenBitisBaslangici': FieldValue.serverTimestamp(),
      });
      return true;
    });
  }

  Future<void> submit(int round, String player, Map<String, String> answers) {
    return FirebaseFirestore.instance.runTransaction((tx) async {
      final data = (await tx.get(room)).data();
      if (data == null ||
          !_playing(data, round, player) ||
          field(data, 'puanlar').isNotEmpty) return;
      final submissions = field(data, 'cevaplar');
      if (submissions.containsKey(player)) return;
      submissions[player] = answers;
      tx.update(room, {'cevaplar': submissions});
    });
  }

  Future<void> publish(
    int round,
    String player,
    Map<String, dynamic> evaluatedRoom,
    Map<String, Map<String, int>> scores,
  ) {
    return FirebaseFirestore.instance.runTransaction((tx) async {
      final data = (await tx.get(room)).data();
      if (data == null ||
          !_playing(data, round, player) ||
          field(data, 'puanlar').isNotEmpty ||
          !listEquals(activePlayers(data), activePlayers(evaluatedRoom)) ||
          data['secilenHarf'] != evaluatedRoom['secilenHarf'] ||
          data['erkenBitiren'] != evaluatedRoom['erkenBitiren']) return;

      final submitted = field(data, 'cevaplar');
      final evaluated = field(evaluatedRoom, 'cevaplar');
      for (final name in activePlayers(data)) {
        if (!mapEquals(submitted[name] as Map?, evaluated[name] as Map?))
          return;
      }

      tx.update(room, {
        'puanlar': scores,
        'turPuanToplamlari':
            isimSehirTotals(scores, (data['erkenBitiren'] ?? '').toString()),
        'turPuanlamaZamani': FieldValue.serverTimestamp(),
      });
    });
  }

  Future<void> ready(int round, String player) {
    return FirebaseFirestore.instance.runTransaction((tx) async {
      final data = (await tx.get(room)).data();
      if (data == null ||
          !_playing(data, round, player) ||
          field(data, 'puanlar').isEmpty) return;
      tx.update(room, {
        'hazirOyuncular': FieldValue.arrayUnion([player])
      });
    });
  }

  Future<void> advance(int round, String player, String nextLetter) {
    return FirebaseFirestore.instance.runTransaction((tx) async {
      final data = (await tx.get(room)).data();
      if (data == null ||
          !_playing(data, round, player) ||
          data['kurucu'] != player ||
          field(data, 'puanlar').isEmpty ||
          round >= ((data['toplamTurSayisi'] as num?)?.toInt() ?? 3)) return;
      final scores = _totalsWithRound(data);
      final history = field(data, 'gecmisTurPuanlari');
      history['$round'] = _roundTotals(data);
      tx.update(room, {
        'macSkorlari': scores,
        'gecmisTurPuanlari': history,
        'mevcutTur': round + 1,
        'secilenHarf': nextLetter,
        'cevaplar': {},
        'puanlar': {},
        'turPuanToplamlari': {},
        'hazirOyuncular': [],
        'erkenBitiren': '',
        'erkenBitisBaslangici': FieldValue.delete(),
        'turPuanlamaZamani': FieldValue.delete(),
        'turBaslangici': FieldValue.serverTimestamp(),
      });
    });
  }

  Future<({String id, Map<String, int> scores, int bonus})?> finish({
    required int round,
    required String player,
    required int totalRounds,
    required bool forfeit,
  }) {
    return FirebaseFirestore.instance.runTransaction((tx) async {
      final data = (await tx.get(room)).data();
      if (data == null) return null;
      final finalScores = field(data, 'sonSkorlar');
      final id = (data['macId'] ?? room.id).toString();
      if (finalScores.containsKey(player) && data['durum'] == 'BITTI') {
        return (
          id: id,
          scores: Map<String, int>.from(finalScores),
          bonus: data['kazanan'] == player ? 100 : 0,
        );
      }
      if (!_playing(data, round, player) ||
          (forfeit
              ? activePlayers(data).length != 1
              : round < totalRounds || field(data, 'puanlar').isEmpty))
        return null;

      final scores = _totalsWithRound(data);
      final eligible = activePlayers(data);
      if (forfeit) {
        final mine = scores[player] ?? 0;
        final best = scores.values.fold(mine, (a, b) => a > b ? a : b);
        scores[player] = best + 10;
      }
      final winners = eligible.where((name) =>
          isimSehirWinBonus(
            scores[name] ?? 0,
            eligible
                .where((other) => other != name)
                .map((other) => scores[other] ?? 0),
          ) >
          0);
      final winner = winners.length == 1 ? winners.single : '';
      tx.update(
          room, {'durum': 'BITTI', 'sonSkorlar': scores, 'kazanan': winner});
      return (id: id, scores: scores, bonus: winner == player ? 100 : 0);
    });
  }

  Map<String, int> _roundTotals(Map<String, dynamic> data) {
    final totals = field(data, 'turPuanToplamlari');
    return totals.isNotEmpty
        ? Map<String, int>.from(totals)
        : isimSehirTotals(
            field(data, 'puanlar'), (data['erkenBitiren'] ?? '').toString());
  }

  Map<String, int> _totalsWithRound(Map<String, dynamic> data) {
    final scores = {
      for (final name in List<String>.from(data['oyuncular'] ?? [])) name: 0,
      ...Map<String, int>.from(field(data, 'macSkorlari')),
    };
    _roundTotals(data)
        .forEach((name, score) => scores[name] = (scores[name] ?? 0) + score);
    return scores;
  }
}
