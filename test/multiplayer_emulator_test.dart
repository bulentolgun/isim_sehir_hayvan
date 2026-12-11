import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:firebase_core/firebase_core.dart';
import 'package:firebase_database/firebase_database.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:isim_sehir_hayvan/services/global_social_service.dart';
import 'package:isim_sehir_hayvan/services/isim_sehir_match.dart';
import 'package:isim_sehir_hayvan/services/multiplayer_rooms.dart';
import 'package:isim_sehir_hayvan/services/multiplayer_scores.dart';
import 'package:isim_sehir_hayvan/services/room_presence.dart';
import 'package:isim_sehir_hayvan/services/room_invites.dart';

void main() {
  const enabled = bool.fromEnvironment('MULTIPLAYER_EMULATOR');
  const project = 'demo-multiplayer-local';

  group('Firebase multiplayer emulator', () {
    late CollectionReference<Map<String, dynamic>> rooms;
    late String suffix;

    setUpAll(() async {
      await Firebase.initializeApp(
          options: const FirebaseOptions(
        apiKey: 'demo-key',
        appId: '1:123456789:web:demo',
        messagingSenderId: '123456789',
        projectId: project,
        databaseURL: 'https://$project-default-rtdb.firebaseio.com',
      ));
      FirebaseFirestore.instance.useFirestoreEmulator('127.0.0.1', 18080);
      FirebaseDatabase.instance.useDatabaseEmulator('127.0.0.1', 19000);
      await FirebaseAuth.instance.useAuthEmulator('127.0.0.1', 19099);
      await FirebaseAuth.instance.signInAnonymously();
      rooms = FirebaseFirestore.instance.collection('odalar');
      suffix = DateTime.now().microsecondsSinceEpoch.toString();
    });

    test(
        'ten friend invites, share link and manual code use the same lobby in every game',
        () async {
      final recipients = [
        'Ece',
        for (var index = 1; index <= 9; index++) 'Arkadaş $index'
      ];
      for (final game in multiplayerGameTypes) {
        final code = await MultiplayerRooms.create(
          host: 'Deniz',
          gameType: game,
          language: 'tr',
          invitees: [...recipients, ' Ece ', 'Deniz', ''],
        );
        final roomBeforeJoin = (await rooms.doc(code).get()).data()!;
        expect(roomBeforeJoin['maxOyuncu'], 10);
        final invitations = (await FirebaseFirestore.instance
                .collection('oyun_davetleri')
                .where('macId', isEqualTo: roomBeforeJoin['macId'])
                .get())
            .docs
            .map((doc) => doc.data())
            .toList();
        expect(invitations.map((invite) => invite['alici']),
            unorderedEquals(recipients));
        for (final invite in invitations) {
          expect(invite['oyunTuru'], game);
          expect(invite['odaKodu'], code);
          expect(invite['gonderen'], 'Deniz');
        }
        final invitation =
            invitations.singleWhere((invite) => invite['alici'] == 'Ece');

        final friendJoin = await MultiplayerRooms.join(
          code: code,
          player: 'Ece',
          language: 'tr',
          expectedGame: invitation['oyunTuru'] as String,
          expectedMatch: invitation['macId'] as String,
        );
        final sharedCode = roomCodeFromInvite(roomInviteUrl(code))!;
        final linkJoin = await MultiplayerRooms.join(
          code: sharedCode,
          player: 'Can',
          language: 'tr',
        );
        final manualJoin = await MultiplayerRooms.join(
          code: code,
          player: 'Ada',
          language: 'tr',
          expectedGame: game,
        );
        for (final joined in [friendJoin, linkJoin, manualJoin]) {
          expect(joined.gameType, game);
          expect(joined.code, code);
        }
        final room = (await rooms.doc(code).get()).data()!;
        expect(room['durum'], 'BEKLENIYOR');
        expect(room['oyuncular'], ['Deniz', 'Ece', 'Can', 'Ada']);
      }
    });

    test('one join wins the final seat and waiting host transfers on leave',
        () async {
      final code = await MultiplayerRooms.create(
          host: 'Deniz', gameType: 'WORDLE', language: 'tr');
      final room = rooms.doc(code);
      await room.update({'maxOyuncu': 2});
      Future<bool> join(String name) async {
        try {
          await MultiplayerRooms.join(code: code, player: name, language: 'tr');
          return true;
        } on RoomException {
          return false;
        }
      }

      final results = await Future.wait([join('Ece'), join('Can')]);
      expect(results.where((result) => result), hasLength(1));
      final newHost = results.first ? 'Ece' : 'Can';
      await MultiplayerRooms.leaveWaiting(code, 'Deniz');
      final data = (await room.get()).data()!;
      expect(data['kurucu'], newHost);
      expect(data['oyuncular'], [newHost]);
    });

    test('concurrent matchmaking produces one room and timeout preserves it',
        () async {
      final results = await Future.wait([
        for (final player in ['Deniz', 'Ece'])
          MultiplayerRooms.findRandom(
              player: player, language: 'test$suffix', rounds: 1, letter: 'A'),
      ]);
      expect(results.first.code, results.last.code);
      expect(RegExp(r'^\d{4}$').hasMatch(results.first.code), isTrue);
      expect(results.where((result) => result.joined), hasLength(1));
      final host = results.first.joined ? 'Ece' : 'Deniz';
      final data = await MultiplayerRooms.resolveRandomTimeout(
          code: results.first.code, player: host);
      expect(data?['durum'], 'BASLADI');
      expect(data?['oyuncular'], unorderedEquals(['Deniz', 'Ece']));
    });

    test(
        'early finish and grading each commit once and stale answers are ignored',
        () async {
      final code = await MultiplayerRooms.create(
          host: 'Deniz', gameType: isimSehirGame, language: 'tr');
      await MultiplayerRooms.join(code: code, player: 'Ece', language: 'tr');
      await MultiplayerRooms.start(code, 'Deniz', letter: 'A');
      final room = IsimSehirMatch(code);
      final claims = await Future.wait(
          [room.endEarly(1, 'Deniz'), room.endEarly(1, 'Ece')]);
      expect(claims.where((accepted) => accepted), hasLength(1));
      await Future.wait([
        room.submit(1, 'Deniz', {'1': 'Ali'}),
        room.submit(1, 'Ece', {'1': 'Ayşe'}),
      ]);
      final input = (await room.room.get()).data()!;
      await Future.wait([
        room.publish(1, 'Deniz', input, {
          'Deniz': {'1': 10},
          'Ece': {'1': 10}
        }),
        room.publish(1, 'Ece', input, {
          'Deniz': {'1': 5},
          'Ece': {'1': 5}
        }),
      ]);
      final completed = (await room.room.get()).data()!;
      final score = completed['puanlar']['Deniz']['1'];
      expect(score, anyOf(5, 10));
      expect(completed['puanlar']['Ece']['1'], score);
      await room.advance(1, 'Deniz', 'B');
      await room.submit(1, 'Ece', {'1': 'Eski cevap'});
      final advanced = (await room.room.get()).data()!;
      expect(advanced['mevcutTur'], 2);
      expect(advanced['cevaplar'], isEmpty);
      expect(advanced['gecmisTurPuanlari']['1'], isNotEmpty);
    });

    test('a connection disappearance transfers host without closing the match',
        () async {
      final code = await MultiplayerRooms.create(
          host: 'Deniz', gameType: 'HARF_AL', language: 'tr');
      await MultiplayerRooms.join(code: code, player: 'Ece', language: 'tr');
      await MultiplayerRooms.start(code, 'Deniz');
      final room = rooms.doc(code);
      final host = RoomPresence(room, 'Deniz')
        ..updateParticipants(['Deniz', 'Ece']);
      final guest = RoomPresence(room, 'Ece')
        ..updateParticipants(['Deniz', 'Ece']);
      addTearDown(guest.dispose);
      final presence = FirebaseDatabase.instance.ref('oda_presence/$code');
      await presence.onValue.firstWhere((event) {
        final data = event.snapshot.value as Map?;
        return data?.containsKey(socialPresenceKey('Deniz')) == true &&
            data?.containsKey(socialPresenceKey('Ece')) == true;
      }).timeout(const Duration(seconds: 10));
      host.dispose();
      final changed = await room
          .snapshots()
          .firstWhere((snapshot) => snapshot.data()?['kurucu'] == 'Ece')
          .timeout(const Duration(seconds: 40));
      expect(changed.data()?['aktifOyuncular'], ['Ece']);
      expect(changed.data()?['durum'], 'BASLADI');
    }, timeout: const Timeout(Duration(seconds: 60)));

    test('parallel leaderboard writes award one score per match', () async {
      final player = 'test-$suffix';
      const collection = 'harf_al_skorlari';
      await Future.wait([
        for (var i = 0; i < 2; i++)
          saveMultiplayerScore(
              collection: collection,
              player: player,
              matchId: 'same',
              points: 42),
      ]);
      final profile = await FirebaseFirestore.instance
          .collection(collection)
          .doc(player)
          .get();
      expect(profile.data()?['toplamPuan'], 42);
    });
  }, skip: !enabled || !kIsWeb);
}
