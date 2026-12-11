import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:isim_sehir_hayvan/kelime_islem/kelime_islem_engine.dart';
import 'package:isim_sehir_hayvan/services/isim_sehir_match.dart';
import 'package:isim_sehir_hayvan/services/multiplayer_rooms.dart';
import 'package:isim_sehir_hayvan/services/room_invites.dart';

void main() {
  group('Room invitations', () {
    test('WhatsApp and system sharing preserve the playable link', () {
      final message = roomInviteMessage('Odaya katıl! Türkçe & 🚀', '4826');
      final url = Uri.parse(message.split('\n').last);
      expect(url.host, 'www.isimsehiroyunu.com');
      expect(url.path, '/join');
      expect(roomCodeFromInvite(url), '4826');
      expect(whatsappInviteUrl(message).queryParameters['text'], message);
      expect(whatsappInviteUrl(message, native: true).queryParameters['text'],
          message);
    });

    test('older links and explicitly enabled local previews work', () {
      expect(
          roomCodeFromInvite(
              Uri.parse('https://isim-sehir-multiplayer.web.app/join?code=4826')),
          '4826');
      expect(
          roomCodeFromInvite(
              Uri.parse('https://oyun.ortaokulingilizce.org/?code=4826')),
          '4826');
      final local = Uri.parse('http://localhost:7365/join?code=4826');
      expect(roomCodeFromInvite(local), isNull);
      expect(roomCodeFromInvite(local, allowLocal: true), '4826');
    });

    test('rejects unrelated paths, foreign hosts and ambiguous codes', () {
      for (final url in [
        'https://example.org/join?code=4826',
        'https://www.isimsehiroyunu.com/profile?code=4826',
        'https://www.isimsehiroyunu.com/join?code=123',
        'https://www.isimsehiroyunu.com/join?code=4826&code=4827',
        'https://www.isimsehiroyunu.com/join?code=%FF',
      ]) {
        expect(roomCodeFromInvite(Uri.parse(url)), isNull);
      }
      expect(() => roomInviteUrl('123'), throwsArgumentError);
    });
  });

  group('Multiplayer room membership', () {
    final waiting = {
      'oyunTuru': 'ADAM_ASMACA',
      'durum': 'BEKLENIYOR',
      'kurucu': 'Deniz',
      'oyuncular': ['Deniz', 'Ece'],
      'maxOyuncu': 2,
    };

    RoomMembership check(Map<String, dynamic> data, String player,
        {String? expectedGame}) {
      return MultiplayerRooms.checkMembership(
        data,
        code: '1203',
        player: player,
        language: 'tr',
        expectedGame: expectedGame,
      );
    }

    test('routes shared codes to the room game and preserves the host', () {
      final room = check(waiting, 'Deniz');
      expect(room.gameType, 'ADAM_ASMACA');
      expect(room.isHost, isTrue);
      expect(() => check(waiting, 'Ece', expectedGame: isimSehirGame),
          throwsA(isA<RoomException>()));
    });

    test('an existing member can open a full lobby', () {
      expect(check(waiting, 'Ece').isHost, isFalse);
      expect(() => check(waiting, 'Can'), throwsA(isA<RoomException>()));
    });

    test('an invitation batch cannot exceed ten distinct recipients', () async {
      await expectLater(
        MultiplayerRooms.create(
          host: 'Deniz',
          gameType: 'WORDLE',
          language: 'tr',
          invitees: List.generate(11, (index) => 'Arkadaş $index'),
        ),
        throwsA(isA<RoomException>().having(
          (error) => error.message,
          'message',
          contains('10 arkadaş'),
        )),
      );
    });

    test('only active members can rejoin a match in progress', () {
      final playing = {
        ...waiting,
        'durum': 'BASLADI',
        'aktifOyuncular': ['Deniz'],
      };
      expect(check(playing, 'Deniz').isHost, isTrue);
      expect(() => check(playing, 'Ece'), throwsA(isA<RoomException>()));
      expect(() => check(playing, 'Can'), throwsA(isA<RoomException>()));
    });

    test('rejects completed matches and the wrong İsim Şehir language', () {
      final finished = {
        ...waiting,
        'durum': 'BASLADI',
        'arenaState': {'phase': 'game_over'},
      };
      expect(() => check(finished, 'Deniz'), throwsA(isA<RoomException>()));
      expect(
        () => check(
            {...waiting, 'oyunTuru': isimSehirGame, 'odaDili': 'es'}, 'Ece'),
        throwsA(isA<RoomException>()),
      );
    });
  });

  group('İsim Şehir Hayvan scoring', () {
    test('a tie receives zero bonus and a sole winner gets 100', () {
      expect(isimSehirWinBonus(40, [40, 25]), 0);
      expect(isimSehirWinBonus(40, [30, 25]), 100);
      expect(isimSehirWinBonus(30, [40]), 0);
    });

    test('adds early finish bonus only once to the published total', () {
      expect(
          isimSehirTotals({
            'Deniz': {'1': 22, '2': 5},
            'Ece': {'1': 0, '2': 5},
          }, 'Ece'),
          {'Deniz': 27, 'Ece': 15});
    });

    test('the early end can only shorten the shared deadline', () {
      final start = DateTime.utc(2026, 1, 1);
      final round = {'turBaslangici': Timestamp.fromDate(start)};
      expect(isimSehirDeadline(round), start.add(const Duration(seconds: 90)));
      expect(
          isimSehirDeadline({
            ...round,
            'erkenBitisBaslangici':
                Timestamp.fromDate(start.add(const Duration(seconds: 30))),
          }),
          start.add(const Duration(seconds: 50)));
      expect(
          isimSehirDeadline({
            ...round,
            'erkenBitisBaslangici':
                Timestamp.fromDate(start.add(const Duration(seconds: 80))),
          }),
          start.add(const Duration(seconds: 90)));
    });
  });

  test('arena calculation score never increases farther from the target', () {
    int score(int distance) => KelimeIslemEngine.arenaIslemPuani(distance, 30);
    for (var distance = 1; distance <= 26; distance++) {
      expect(score(distance), lessThanOrEqualTo(score(distance - 1)));
    }
    expect(score(0), 115);
    expect(score(26), 0);
  });
}
