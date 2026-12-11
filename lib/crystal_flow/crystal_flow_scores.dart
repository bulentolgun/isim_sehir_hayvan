import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_core/firebase_core.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../database/database_manifest.dart';
import '../services/game_leaderboard.dart';
import 'crystal_flow_game.dart';

typedef CrystalScore = ({String playerId, String name, int points, int rank});

class CrystalFlowScores {
  CrystalFlowScores(this.playerName, {DatabaseLanguage? language})
      : language = GameLeaderboard.resolveLanguage(language);

  final String playerName;
  final DatabaseLanguage language;
  Future<void> _syncQueue = Future.value();

  /// Deterministic document ID derived solely from the player's name so the
  /// same player never creates duplicate rows across sessions or devices.
  static String? normalizedPlayerId(String playerName) {
    final trimmed = playerName.trim();
    if (trimmed.isEmpty || trimmed.toLowerCase() == 'misafir') return null;
    return trimmed.toLowerCase().replaceAll('/', '_');
  }

  String? get playerId {
    if (Firebase.apps.isEmpty) return null;
    return normalizedPlayerId(playerName);
  }

  CollectionReference<Map<String, dynamic>> get _players =>
      GameLeaderboard.crystalFlow.scores(language);

  /// Merges any duplicate player-name entries defensively and computes ranks.
  static List<CrystalScore> deduplicateAndRank(
    Iterable<({String docId, String name, int points})> rawEntries,
  ) {
    final merged = <String, ({String playerId, String name, int points})>{};
    for (final entry in rawEntries) {
      final key = normalizedPlayerId(entry.name);
      if (key == null || entry.points <= 0) continue;
      final existing = merged[key];
      if (existing == null) {
        merged[key] = (
          playerId: key,
          name: entry.name.trim(),
          points: entry.points,
        );
      } else {
        merged[key] = (
          playerId: existing.playerId,
          name: existing.name,
          points: existing.points + entry.points,
        );
      }
    }

    final sorted = merged.values.toList()
      ..sort((a, b) {
        final cmp = b.points.compareTo(a.points);
        return cmp != 0
            ? cmp
            : a.name.toLowerCase().compareTo(b.name.toLowerCase());
      });

    final ranked = <CrystalScore>[];
    for (final item in sorted) {
      final rank = ranked.isNotEmpty && ranked.last.points == item.points
          ? ranked.last.rank
          : ranked.length + 1;
      ranked.add((
        playerId: item.playerId,
        name: item.name,
        points: item.points,
        rank: rank,
      ));
    }
    return ranked;
  }

  Stream<List<CrystalScore>> watch(CrystalDifficulty difficulty) async* {
    final field = difficulty.name;
    yield* _players
        .where(field, isGreaterThan: 0)
        .orderBy(field, descending: true)
        .limit(100)
        .snapshots()
        .map((snapshot) {
      final entries = <({String docId, String name, int points})>[];
      for (final document in snapshot.docs) {
        final data = document.data();
        final name = data['oyuncuAdi'];
        final rawPoints = data[field];
        if (name is! String || name.trim().isEmpty || rawPoints is! num) {
          continue;
        }
        entries.add((
          docId: document.id,
          name: name,
          points: rawPoints.toInt(),
        ));
      }
      return deduplicateAndRank(entries);
    });
  }

  /// Looks up the current player's exact rank and cumulative score even if
  /// they are outside the top 100.
  Future<({int? rank, int score})> lookupPlayerStanding(
      CrystalDifficulty difficulty) async {
    final id = playerId;
    if (id == null) return (rank: null, score: 0);
    try {
      final doc = await _players.doc(id).get();
      if (!doc.exists || doc.data() == null) return (rank: null, score: 0);
      final field = difficulty.name;
      final points = (doc.data()![field] as num?)?.toInt() ?? 0;
      if (points <= 0) return (rank: null, score: 0);
      final above = await _players
          .where(field, isGreaterThan: points)
          .count()
          .get();
      return (rank: (above.count ?? 0) + 1, score: points);
    } catch (_) {
      return (rank: null, score: 0);
    }
  }

  String _pendingKey(String id, String field) =>
      'crystal_flow_pending_delta_${language.name}_${id}_$field';

  /// Accumulates [score] for the current player (never creating duplicate
  /// player entries) and syncs it to Firestore.
  Future<void> saveCompletedScore(
      CrystalDifficulty difficulty, int score) async {
    final id = playerId;
    if (id == null || score <= 0) return;
    final preferences = await SharedPreferences.getInstance();
    final key = _pendingKey(id, difficulty.name);
    final updated = (preferences.getInt(key) ?? 0) + score;
    await preferences.setInt(key, updated);
    await syncPendingScores();
  }

  Future<void> syncPendingScores() {
    final sync = _syncQueue.then((_) => _syncPendingScores());
    _syncQueue = sync.then<void>((_) {}, onError: (Object _, StackTrace __) {});
    return sync;
  }

  Future<void> _syncPendingScores() async {
    final id = playerId;
    if (id == null) return;
    final preferences = await SharedPreferences.getInstance();
    final pending = <String, int>{};
    for (final difficulty in CrystalDifficulty.values) {
      final field = difficulty.name;
      final delta = preferences.getInt(_pendingKey(id, field)) ?? 0;
      if (delta > 0) pending[field] = delta;
    }
    if (pending.isEmpty) return;

    final profile = _players.doc(id);
    await profile.firestore.runTransaction((transaction) async {
      final current = (await transaction.get(profile)).data();
      final updates = <String, Object>{
        'oyuncuAdi': playerName.trim(),
        'sonGuncelleme': FieldValue.serverTimestamp(),
      };
      var addedTotal = 0;
      for (final MapEntry(:key, :value) in pending.entries) {
        final previous = (current?[key] as num?)?.toInt() ?? 0;
        updates[key] = previous + value;
        addedTotal += value;
      }
      final prevTotal = (current?['toplamPuan'] as num?)?.toInt() ?? 0;
      updates['toplamPuan'] = prevTotal + addedTotal;
      transaction.set(profile, updates, SetOptions(merge: true));
    });

    for (final MapEntry(:key, :value) in pending.entries) {
      final pendingKey = _pendingKey(id, key);
      final remaining = (preferences.getInt(pendingKey) ?? 0) - value;
      if (remaining <= 0) {
        await preferences.remove(pendingKey);
      } else {
        await preferences.setInt(pendingKey, remaining);
      }
    }
  }
}
