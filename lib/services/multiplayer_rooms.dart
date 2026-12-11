import 'dart:math';

import 'package:cloud_firestore/cloud_firestore.dart';

import '../database/database_manifest.dart';
import '../hangman/hangman_dictionary.dart';
import '../harf_al/harf_al_dictionary.dart';
import '../kelime_avi/kelime_avi_dictionary.dart';
import '../kelime_islem/kelime_islem_dictionary.dart';
import '../son_harf/son_harf_dictionary.dart';
import '../wordle/wordle_dictionary.dart';
import '../wordle/wordle_options.dart';
import 'app_language.dart';

const isimSehirGame = 'ISIM_SEHIR';
const multiplayerGameTypes = {
  isimSehirGame,
  'ADAM_ASMACA',
  'KELIME_ISLEM',
  'WORDLE',
  'HARF_AL',
  'SON_HARF',
  'KELIME_AVI',
};

class RoomMembership {
  const RoomMembership(this.code, this.gameType,
      {required this.isHost, this.wordleDictionary, this.hangmanDictionary,
      this.harfAlDictionary, this.sonHarfDictionary, this.kelimeIslemDictionary,
      this.kelimeAviDictionary});

  final String code;
  final String gameType;
  final bool isHost;
  final WordleDictionary? wordleDictionary;
  final HangmanDictionary? hangmanDictionary;
  final HarfAlDictionary? harfAlDictionary;
  final SonHarfDictionary? sonHarfDictionary;
  final KelimeIslemDictionary? kelimeIslemDictionary;
  final KelimeAviDictionary? kelimeAviDictionary;
}

class RoomException implements Exception {
  const RoomException(this._tr) : _en = null, _de = null, _es = null;
  const RoomException.localized(this._tr, this._en, this._de, this._es);

  final String _tr;
  final String? _en;
  final String? _de;
  final String? _es;

  String get message => DatabaseLanguage.fromCode(appLocale.value.languageCode)
      .text(_tr, _en ?? _tr, _de ?? _tr, _es ?? _tr);

  @override
  String toString() => message;
}

const _settingsMismatch = RoomException.localized(
  'Odanın dili veya kelime paketi uyuşmuyor.',
  'The room language or word pack does not match.',
  'Die Raumsprache oder das Wortpaket stimmt nicht überein.',
  'El idioma o el paquete de palabras de la sala no coincide.',
);
const _invalidSettings = RoomException.localized(
  'Oda ayarları geçersiz.',
  'The room settings are invalid.',
  'Die Raumeinstellungen sind ungültig.',
  'La configuración de la sala no es válida.',
);
const _settingsChanged = RoomException.localized(
  'Oda ayarları değişti. Tekrar katılın.',
  'The room settings changed. Please rejoin.',
  'Die Raumeinstellungen wurden geändert. Bitte tritt erneut bei.',
  'La configuración de la sala cambió. Vuelve a unirte.',
);
const _packUnavailable = RoomException.localized(
  'Bu odanın kelime paketi açılamadı.',
  'Could not open the word pack required by this room.',
  'Das benötigte Wortpaket konnte nicht geöffnet werden.',
  'No se pudo abrir el paquete de palabras necesario para esta sala.',
);
const _verificationMissing = RoomException.localized(
  'Odanın kelime paketi doğrulanamadı.',
  'Could not verify the room’s word pack.',
  'Das Wortpaket des Raums konnte nicht geprüft werden.',
  'No se pudo verificar el paquete de palabras de la sala.',
);

class MultiplayerRooms {
  static const int roomCapacity = 10;
  static const int inviteLimit = 10;

  static final _random = Random.secure();
  static FirebaseFirestore get _firestore => FirebaseFirestore.instance;
  static CollectionReference<Map<String, dynamic>> get _rooms =>
      _firestore.collection('odalar');

  static List<String> activePlayers(Map<String, dynamic> data) =>
      List<String>.from(data['aktifOyuncular'] ?? data['oyuncular'] ?? []);

  static Future<String> create({
    required String host,
    required String gameType,
    required String language,
    Iterable<String> invitees = const [],
    WordleRoomConfig? wordle,
    HangmanRoomConfig? hangman,
    HarfAlDictionary? harfAl,
    SonHarfRoomConfig? sonHarf,
    KelimeIslemRoomConfig? kelimeIslem,
    KelimeAviRoomConfig? kelimeAvi,
  }) async {
    if (gameType == KelimeAviRoomConfig.gameType
        ? kelimeAvi == null || kelimeAvi.options.language.name != language
        : kelimeAvi != null) {
      throw _settingsMismatch;
    }
    if (gameType == KelimeIslemRoomConfig.gameType
        ? kelimeIslem == null || kelimeIslem.options.language.name != language
        : kelimeIslem != null) {
      throw _settingsMismatch;
    }
    if (gameType == SonHarfRoomConfig.gameType
        ? sonHarf == null || sonHarf.options.language.name != language
        : sonHarf != null) {
      throw _settingsMismatch;
    }
    if (gameType == HarfAlRoomConfig.gameType
        ? harfAl == null || harfAl.options.language.name != language
        : harfAl != null) {
      throw _settingsMismatch;
    }
    harfAl?.requireComplete();
    if (wordle != null && (gameType != WordleRoomConfig.gameType ||
        wordle.options.language.name != language)) {
      throw _settingsMismatch;
    }
    if (hangman != null && (gameType != HangmanRoomConfig.gameType ||
        hangman.options.language.name != language)) {
      throw _settingsMismatch;
    }
    final recipients = invitees.map((name) => name.trim()).toSet()
      ..remove('')
      ..remove(host);
    if (recipients.length > inviteLimit) {
      throw const RoomException.localized(
          'Bir seferde en fazla $inviteLimit arkadaş davet edebilirsin.',
          'You can invite up to $inviteLimit friends at a time.',
          'Du kannst bis zu $inviteLimit Freunde gleichzeitig einladen.',
          'Puedes invitar a un máximo de $inviteLimit amigos a la vez.',
        );
    }
    final inviteRefs = {
      for (final recipient in recipients)
        recipient: _firestore.collection('oyun_davetleri').doc(),
    };

    for (var attempt = 0; attempt < 30; attempt++) {
      final code = (1000 + _random.nextInt(9000)).toString();
      final room = _rooms.doc(code);
      final matchId = _rooms.doc().id;

      final created = await _firestore.runTransaction((tx) async {
        if ((await tx.get(room)).exists) return false;
        tx.set(room, {
          'odaKodu': code,
          'macId': matchId,
          'oyunTuru': gameType,
          'kurucu': host,
          'oyuncular': [host],
          'aktifOyuncular': [host],
          'maxOyuncu': roomCapacity,
          'durum': 'BEKLENIYOR',
          'odaDili': language,
          if (wordle != null) ...{
            WordleRoomConfig.field: wordle.toJson(),
            WordleRoomConfig.verifiedField: {host: wordle.identity},
          },
          if (hangman != null) ...{
            HangmanRoomConfig.field: hangman.toJson(),
            HangmanRoomConfig.verifiedField: {host: hangman.identity},
          },
          if (harfAl != null) ...{
            HarfAlRoomConfig.field: harfAl.config.toJson(),
            HarfAlRoomConfig.verifiedField: {host: harfAl.config.identity},
          },
          if (sonHarf != null) ...{
            SonHarfRoomConfig.field: sonHarf.toJson(),
            SonHarfRoomConfig.verifiedField: {host: sonHarf.identity},
          },
          if (kelimeIslem != null) ...{
            KelimeIslemRoomConfig.field: kelimeIslem.toJson(),
            KelimeIslemRoomConfig.verifiedField: {host: kelimeIslem.identity},
          },
          if (kelimeAvi != null) ...{
            KelimeAviRoomConfig.field: kelimeAvi.toJson(),
            KelimeAviRoomConfig.verifiedField: {host: kelimeAvi.identity},
          },
          'olusturulmaTarihi': FieldValue.serverTimestamp(),
        });
        for (final entry in inviteRefs.entries) {
          tx.set(entry.value, {
            'gonderen': host,
            'alici': entry.key,
            'odaKodu': code,
            'macId': matchId,
            'oyunTuru': gameType,
            'durum': 'bekliyor',
            'tarih': FieldValue.serverTimestamp(),
          });
        }
        return true;
      });
      if (created) return code;
    }
    throw const RoomException.localized(
          'Boş oda kodu bulunamadı. Tekrar deneyin.',
          'No room code was available. Try again.',
          'Es war kein Raumcode verfügbar. Versuche es erneut.',
          'No había ningún código de sala disponible. Inténtalo de nuevo.',
        );
  }

  static Future<RoomMembership> join({
    required String code,
    required String player,
    required String language,
    String? expectedGame,
    String? expectedMatch,
  }) async {
    if (!RegExp(r'^\d{4}$').hasMatch(code)) {
      throw const RoomException.localized(
          'Geçersiz oda kodu.',
          'Invalid room code.',
          'Ungültiger Raumcode.',
          'Código de sala no válido.',
        );
    }
    final ref = _rooms.doc(code);
    WordleDictionary? prepared;
    HangmanDictionary? preparedHangman;
    HarfAlDictionary? preparedHarfAl;
    SonHarfDictionary? preparedSonHarf;
    KelimeIslemDictionary? preparedKelimeIslem;
    KelimeAviDictionary? preparedKelimeAvi;
    String? preparedMatchId;
    while (true) {
      final result = await _firestore.runTransaction<Object>((tx) async {
        final data = (await tx.get(ref)).data();
        if (data == null ||
            data['isRandomMatch'] == true ||
            (expectedMatch != null && data['macId'] != expectedMatch) ||
            (preparedMatchId != null && data['macId'] != preparedMatchId)) {
          return const RoomException.localized(
          'Oda bulunamadı veya davetin süresi doldu.',
          'The room was not found or the invitation expired.',
          'Der Raum wurde nicht gefunden oder die Einladung ist abgelaufen.',
          'No se encontró la sala o la invitación caducó.',
        );
        }
        RoomMembership membership;
        try {
          membership = checkMembership(data,
              code: code,
              player: player,
              language: language,
              expectedGame: expectedGame);
        } on RoomException catch (error) {
          return error;
        }
        final updates = <String, dynamic>{};
        if (membership.gameType == KelimeAviRoomConfig.gameType) {
          final KelimeAviRoomConfig config;
          try {
            config = KelimeAviRoomConfig.read(data);
          } on FormatException {
            return _invalidSettings;
          }
          final matchId = data['macId'];
          final prior = data[KelimeAviRoomConfig.verifiedField];
          if (matchId is! String || matchId.isEmpty || prior is! Map) {
            return _verificationMissing;
          }
          final dictionary = preparedKelimeAvi;
          if (dictionary == null) return (kelimeAvi: config, matchId: matchId);
          if (dictionary.config.identity != config.identity) {
            return _settingsChanged;
          }
          if (prior[player] != config.identity) {
            updates[KelimeAviRoomConfig.verifiedField] =
                Map<String, dynamic>.from(prior)..[player] = config.identity;
          }
          membership = RoomMembership(code, membership.gameType,
              isHost: membership.isHost, kelimeAviDictionary: dictionary);
        }
        if (membership.gameType == KelimeIslemRoomConfig.gameType) {
          final KelimeIslemRoomConfig config;
          try {
            config = KelimeIslemRoomConfig.read(data);
          } on FormatException {
            return _invalidSettings;
          }
          final matchId = data['macId'];
          final prior = data[KelimeIslemRoomConfig.verifiedField];
          if (matchId is! String || matchId.isEmpty || prior is! Map) {
            return _verificationMissing;
          }
          final dictionary = preparedKelimeIslem;
          if (dictionary == null) return (kelimeIslem: config, matchId: matchId);
          if (dictionary.config.identity != config.identity ||
              (data['durum'] == 'BASLADI' &&
                  !_validKelimeIslemOpening(data, dictionary))) {
            return _settingsChanged;
          }
          if (prior[player] != config.identity) {
            updates[KelimeIslemRoomConfig.verifiedField] =
                Map<String, dynamic>.from(prior)..[player] = config.identity;
          }
          membership = RoomMembership(code, membership.gameType,
              isHost: membership.isHost, kelimeIslemDictionary: dictionary);
        }
        if (membership.gameType == SonHarfRoomConfig.gameType) {
          final SonHarfRoomConfig config;
          try {
            config = SonHarfRoomConfig.read(data);
          } on FormatException {
            return _invalidSettings;
          }
          final matchId = data['macId'];
          final prior = data[SonHarfRoomConfig.verifiedField];
          if (matchId is! String || matchId.isEmpty || prior is! Map) {
            return _verificationMissing;
          }
          final dictionary = preparedSonHarf;
          if (dictionary == null) return (sonHarf: config, matchId: matchId);
          if (dictionary.config.identity != config.identity) {
            return _settingsChanged;
          }
          if (prior[player] != config.identity) {
            updates[SonHarfRoomConfig.verifiedField] =
                Map<String, dynamic>.from(prior)..[player] = config.identity;
          }
          membership = RoomMembership(code, membership.gameType,
              isHost: membership.isHost, sonHarfDictionary: dictionary);
        }
        if (membership.gameType == HarfAlRoomConfig.gameType) {
          final HarfAlRoomConfig config;
          try {
            config = HarfAlRoomConfig.read(data);
          } on FormatException {
            return _invalidSettings;
          }
          final matchId = data['macId'];
          if (matchId is! String || matchId.isEmpty) {
            return _invalidSettings;
          }
          final dictionary = preparedHarfAl;
          if (dictionary == null) return (harfAl: config, matchId: matchId);
          if (dictionary.config.identity != config.identity ||
              (data['durum'] == 'BASLADI' &&
                  !dictionary.containsDeck(data[HarfAlRoomConfig.deckField]))) {
            return _settingsChanged;
          }
          final prior = data[HarfAlRoomConfig.verifiedField];
          if (prior is! Map) {
            return _verificationMissing;
          }
          final verified = Map<String, dynamic>.from(prior);
          if (verified[player] != config.identity) {
            verified[player] = config.identity;
            updates[HarfAlRoomConfig.verifiedField] = verified;
          }
          membership = RoomMembership(code, membership.gameType,
              isHost: membership.isHost, harfAlDictionary: dictionary);
        }
        if (membership.gameType == HangmanRoomConfig.gameType) {
          final HangmanRoomConfig? config;
          try {
            config = HangmanRoomConfig.read(data);
          } on FormatException {
            return _invalidSettings;
          }
          if (config != null) {
            final matchId = data['macId'];
            if (matchId is! String || matchId.isEmpty) {
              return _invalidSettings;
            }
            final dictionary = preparedHangman;
            if (dictionary == null) return (hangman: config, matchId: matchId);
            if (dictionary.config.identity != config.identity) {
              return _settingsChanged;
            }
            final prior = data[HangmanRoomConfig.verifiedField];
            final verified = prior is Map
                ? Map<String, dynamic>.from(prior)
                : <String, dynamic>{};
            if (verified[player] != config.identity) {
              verified[player] = config.identity;
              updates[HangmanRoomConfig.verifiedField] = verified;
            }
            membership = RoomMembership(code, membership.gameType,
                isHost: membership.isHost, hangmanDictionary: dictionary);
          } else if (preparedHangman != null) {
            return _settingsChanged;
          }
        }
        if (membership.gameType == WordleRoomConfig.gameType) {
          final WordleRoomConfig? config;
          try {
            config = WordleRoomConfig.read(data);
          } on FormatException {
            return _invalidSettings;
          }
          if (config == null
              ? !WordleRuntime.supportsLegacyRooms
              : !WordleRuntime.usesPackages) {
            return _settingsMismatch;
          }
          if (config != null) {
            final matchId = data['macId'];
            if (matchId is! String || matchId.isEmpty) {
              return _invalidSettings;
            }
            // Prepare the package outside the retried Firestore transaction.
            if (prepared == null) return (wordle: config, matchId: matchId);
            if (prepared.config?.identity != config.identity) {
              return _settingsChanged;
            }
            final verified = Map<String, dynamic>.from(
                data[WordleRoomConfig.verifiedField] as Map? ?? {});
            if (verified[player] != config.identity) {
              verified[player] = config.identity;
              updates[WordleRoomConfig.verifiedField] = verified;
            }
            membership = RoomMembership(code, membership.gameType,
                isHost: membership.isHost, wordleDictionary: prepared);
          }
        }
        final players = List<String>.from(data['oyuncular'] ?? []);
        if (!players.contains(player)) {
          final active = activePlayers(data);
          updates['oyuncular'] = FieldValue.arrayUnion([player]);
          updates['aktifOyuncular'] = [...active, if (!active.contains(player)) player];
        }
        if (updates.isNotEmpty) tx.update(ref, updates);
        return membership;
      });
      switch (result) {
        case RoomMembership member:
          return member;
        case RoomException error:
          throw error;
        case (hangman: final HangmanRoomConfig hangman, matchId: final String matchId):
          try {
            preparedHangman = await HangmanDictionary.prepare(hangman.options,
                requiredRevision: hangman.revision);
            preparedMatchId = matchId;
          } catch (_) {
            throw _packUnavailable;
          }
        case (harfAl: final HarfAlRoomConfig harfAl, matchId: final String matchId):
          try {
            preparedHarfAl = await HarfAlDictionary.prepare(harfAl.options,
                requiredRevision: harfAl.revision);
            preparedMatchId = matchId;
          } catch (error) {
            throw _packUnavailable;
          }
        case (sonHarf: final SonHarfRoomConfig sonHarf, matchId: final String matchId):
          try {
            preparedSonHarf = await SonHarfDictionary.prepare(sonHarf.options,
                requiredRevision: sonHarf.revision);
            preparedMatchId = matchId;
          } catch (_) {
            throw _packUnavailable;
          }
        case (kelimeAvi: final KelimeAviRoomConfig kelimeAvi, matchId: final String matchId):
          try {
            preparedKelimeAvi = await KelimeAviDictionary.prepare(
                kelimeAvi.options,
                requiredRevision: kelimeAvi.revision);
            preparedMatchId = matchId;
          } catch (_) {
            throw _packUnavailable;
          }
        case (kelimeIslem: final KelimeIslemRoomConfig kelimeIslem, matchId: final String matchId):
          try {
            preparedKelimeIslem = await KelimeIslemDictionary.prepare(kelimeIslem.options,
                requiredRevision: kelimeIslem.revision);
            preparedMatchId = matchId;
          } catch (_) {
            throw _packUnavailable;
          }
        case (wordle: final WordleRoomConfig wordle, matchId: final String matchId):
          try {
            prepared = await WordleRuntime.prepare(wordle.options, room: wordle);
            preparedMatchId = matchId;
          } catch (_) {
            throw _packUnavailable;
          }
        default:
          throw StateError('Unexpected room join result');
      }
    }
  }

  static RoomMembership checkMembership(
    Map<String, dynamic> data, {
    required String code,
    required String player,
    required String language,
    String? expectedGame,
  }) {
    final gameType = (data['oyunTuru'] ?? isimSehirGame).toString();
    if (!multiplayerGameTypes.contains(gameType) ||
        (expectedGame != null && gameType != expectedGame)) {
      throw const RoomException.localized(
          'Bu kod başka bir oyuna ait.',
          'This code belongs to another game.',
          'Dieser Code gehört zu einem anderen Spiel.',
          'Este código pertenece a otro juego.',
        );
    }
    if ((data['odaDili'] ?? 'tr') != language) {
      throw const RoomException.localized(
          'Oda dili ile seçili oyun dili farklı.',
          'The room uses a different language.',
          'Im Raum wird in einer anderen Sprache gespielt.',
          'La sala usa otro idioma.',
        );
    }
    final players = List<String>.from(data['oyuncular'] ?? []);
    final playing = data['durum'] == 'BASLADI' && !_finished(data);
    final isMember = players.contains(player);
    if (data['durum'] != 'BEKLENIYOR' &&
        !(playing && isMember && activePlayers(data).contains(player))) {
      throw const RoomException.localized(
          'Oyun başlamış veya oda kapatılmış.',
          'The game has started or the room has closed.',
          'Das Spiel hat begonnen oder der Raum wurde geschlossen.',
          'La partida ya empezó o la sala se cerró.',
        );
    }
    final capacity = (data['maxOyuncu'] as num?)?.toInt() ?? roomCapacity;
    if (!isMember && players.length >= capacity) {
      throw RoomException.localized(
          'Oda dolu (en fazla $capacity oyuncu).',
          'The room is full (maximum $capacity players).',
          'Der Raum ist voll (höchstens $capacity Personen).',
          'La sala está llena (máximo $capacity jugadores).',
        );
    }
    return RoomMembership(code, gameType, isHost: data['kurucu'] == player);
  }

  static bool _finished(Map<String, dynamic> data) =>
      data['arenaState']?['phase'] == 'game_over' ||
      data['harfAlState']?['phase'] == 'game_over' ||
      data['sonHarfState']?['phase'] == 'game_over' ||
      data['kelimeAviState']?['phase'] == 'finished' ||
      data['wordleState']?['phase'] == 'finished';

  static bool _validKelimeIslemOpening(
      Map<String, dynamic> room, KelimeIslemDictionary dictionary) {
    final rack = room[KelimeIslemRoomConfig.openingField];
    return rack is List && rack.every((tile) => tile is String) &&
        dictionary.isRack(List<String>.from(rack));
  }

  static Future<void> leaveWaiting(String code, String player) async {
    final ref = _rooms.doc(code);
    await _firestore.runTransaction((tx) async {
      final data = (await tx.get(ref)).data();
      if (data == null || data['durum'] != 'BEKLENIYOR') return;
      final players = List<String>.from(data['oyuncular'] ?? []);
      if (!players.remove(player)) return;
      if (players.isEmpty) {
        tx.delete(ref);
      } else {
        final verified = data[WordleRoomConfig.verifiedField];
        final hangmanVerified = data[HangmanRoomConfig.verifiedField];
        final harfAlVerified = data[HarfAlRoomConfig.verifiedField];
        final sonHarfVerified = data[SonHarfRoomConfig.verifiedField];
        final kelimeIslemVerified = data[KelimeIslemRoomConfig.verifiedField];
        final kelimeAviVerified = data[KelimeAviRoomConfig.verifiedField];
        tx.update(ref, {
          'oyuncular': players,
          'aktifOyuncular': FieldValue.arrayRemove([player]),
          if (data['kurucu'] == player) 'kurucu': players.first,
          if (data['oyunTuru'] == WordleRoomConfig.gameType && verified is Map)
            WordleRoomConfig.verifiedField: Map<String, dynamic>.from(verified)..remove(player),
          if (data['oyunTuru'] == HangmanRoomConfig.gameType && hangmanVerified is Map)
            HangmanRoomConfig.verifiedField: Map<String, dynamic>.from(hangmanVerified)..remove(player),
          if (data['oyunTuru'] == HarfAlRoomConfig.gameType && harfAlVerified is Map)
            HarfAlRoomConfig.verifiedField: Map<String, dynamic>.from(harfAlVerified)..remove(player),
          if (data['oyunTuru'] == SonHarfRoomConfig.gameType && sonHarfVerified is Map)
            SonHarfRoomConfig.verifiedField: Map<String, dynamic>.from(sonHarfVerified)..remove(player),
          if (data['oyunTuru'] == KelimeIslemRoomConfig.gameType && kelimeIslemVerified is Map)
            KelimeIslemRoomConfig.verifiedField: Map<String, dynamic>.from(kelimeIslemVerified)..remove(player),
          if (data['oyunTuru'] == KelimeAviRoomConfig.gameType && kelimeAviVerified is Map)
            KelimeAviRoomConfig.verifiedField: Map<String, dynamic>.from(kelimeAviVerified)..remove(player),
        });
      }
    });
  }

  static Future<void> start(String code, String player,
      {String? letter, WordleRoomConfig? wordle, HangmanRoomConfig? hangman,
      HarfAlDictionary? harfAl, SonHarfDictionary? sonHarf,
      KelimeIslemDictionary? kelimeIslem,
      KelimeAviDictionary? kelimeAvi}) async {
    final ref = _rooms.doc(code);
    final deck = harfAl?.pick().map((question) => question.toJson()).toList();
    final opening = await sonHarf?.opening();
    final wordRack = (await kelimeIslem?.round())?.harfler;
    final kelimeAviBoard = kelimeAvi?.generateBoard().toJson();
    final started = await _firestore.runTransaction((tx) async {
      final data = (await tx.get(ref)).data();
      if (data == null ||
          data['durum'] != 'BEKLENIYOR' ||
          data['kurucu'] != player ||
          List<String>.from(data['oyuncular'] ?? []).length < 2) {
        return false;
      }
      final players = List<String>.from(data['oyuncular'] ?? []);
      if (data['oyunTuru'] == WordleRoomConfig.gameType &&
          !WordleRoomConfig.allowsPlay(data, wordle, players)) {
        return false;
      }
      if (data['oyunTuru'] == HangmanRoomConfig.gameType &&
          !HangmanRoomConfig.allowsPlay(data, hangman, players)) {
        return false;
      }
      if (data['oyunTuru'] == HarfAlRoomConfig.gameType
          ? harfAl == null || !harfAl.config.allowsPlay(data, players)
          : harfAl != null) {
        return false;
      }
      if (data['oyunTuru'] == SonHarfRoomConfig.gameType
          ? sonHarf == null || !sonHarf.config.allowsPlay(data, players)
          : sonHarf != null) {
        return false;
      }
      if (data['oyunTuru'] == KelimeAviRoomConfig.gameType
          ? kelimeAvi == null || !kelimeAvi.config.allowsPlay(data, players)
          : kelimeAvi != null) {
        return false;
      }
      if (data['oyunTuru'] == KelimeIslemRoomConfig.gameType
          ? kelimeIslem == null || !kelimeIslem.config.allowsPlay(data, players)
          : kelimeIslem != null) {
        return false;
      }
      tx.update(ref, {
        'durum': 'BASLADI',
        'aktifOyuncular': players,
        if (deck != null) HarfAlRoomConfig.deckField: deck,
        if (opening != null) SonHarfRoomConfig.openingField: opening,
        if (wordRack != null) KelimeIslemRoomConfig.openingField: wordRack,
        if (kelimeAviBoard != null) KelimeAviRoomConfig.boardField: kelimeAviBoard,
        if (letter != null) ...{
          'mevcutTur': 1,
          'toplamTurSayisi': 3,
          'secilenHarf': letter,
          'turBaslangici': FieldValue.serverTimestamp(),
        },
      });
      return true;
    });
    if (!started) throw const RoomException.localized(
          'Oda şu anda başlatılamıyor.',
          'The game cannot start right now.',
          'Das Spiel kann gerade nicht starten.',
          'La partida no puede empezar en este momento.',
        );
  }

  static Future<({String code, bool joined})> findRandom({
    required String player,
    required String language,
    required int rounds,
    required String letter,
  }) async {
    final queue = _rooms.doc('eslesme_${language}_$rounds');
    for (var attempt = 0; attempt < 30; attempt++) {
      // Realtime Database accepts room presence paths with four-digit codes.
      final newRoom = _rooms.doc((1000 + _random.nextInt(9000)).toString());
      final matchId = _rooms.doc().id;
      final result = await _firestore
          .runTransaction<({String code, bool joined})?>((tx) async {
        final queueData = (await tx.get(queue)).data();
        final waitingCode = queueData?['odaKodu'] as String?;
        final queuedAt = queueData?['tarih'] as Timestamp?;
        if (waitingCode != null &&
            queuedAt != null &&
            DateTime.now().difference(queuedAt.toDate()) <
                const Duration(seconds: 15)) {
          final waitingRoom = _rooms.doc(waitingCode);
          final data = (await tx.get(waitingRoom)).data();
          final players = List<String>.from(data?['oyuncular'] ?? []);
          if (data?['durum'] == 'BEKLIYOR' &&
              players.length == 1 &&
              data?['isRandomMatch'] == true &&
              data?['odaDili'] == language &&
              data?['toplamTurSayisi'] == rounds) {
            if (players.single == player) {
              return (code: waitingCode, joined: false);
            }
            final updated = [...players, player];
            tx.update(waitingRoom, {
              'oyuncular': updated,
              'aktifOyuncular': updated,
              'durum': 'BASLADI',
              'secilenHarf': letter,
              'turBaslangici': FieldValue.serverTimestamp(),
            });
            tx.delete(queue);
            return (code: waitingCode, joined: true);
          }
        }

        if ((await tx.get(newRoom)).exists) return null;
        tx.set(newRoom, {
          'odaKodu': newRoom.id,
          'macId': matchId,
          'oyunTuru': isimSehirGame,
          'kurucu': player,
          'oyuncular': [player],
          'aktifOyuncular': [player],
          'durum': 'BEKLIYOR',
          'isRandomMatch': true,
          'toplamTurSayisi': rounds,
          'odaDili': language,
          'mevcutTur': 1,
          'olusturulmaTarihi': FieldValue.serverTimestamp(),
        });
        tx.set(queue,
            {'odaKodu': newRoom.id, 'tarih': FieldValue.serverTimestamp()});
        return (code: newRoom.id, joined: false);
      });
      if (result != null) return result;
    }
    throw const RoomException.localized(
          'Rakip odası oluşturulamadı. Tekrar deneyin.',
          'Could not create a match room. Try again.',
          'Der Spielraum konnte nicht erstellt werden. Versuche es erneut.',
          'No se pudo crear una sala para la partida. Inténtalo de nuevo.',
        );
  }

  static Future<void> initializeGame(
    DocumentReference<Map<String, dynamic>> room,
    String player,
    String stateField,
    Map<String, dynamic> state, {
    bool Function(Map<String, dynamic>)? canUpdate,
  }) {
    return _firestore.runTransaction((tx) async {
      final data = (await tx.get(room)).data();
      if (data == null ||
          data['durum'] != 'BASLADI' ||
          data['kurucu'] != player ||
          data[stateField] != null ||
          canUpdate?.call(data) == false) return;
      tx.update(room, {stateField: state});
    });
  }

  static Future<void> updateGamePhase(
    DocumentReference<Map<String, dynamic>> room, {
    required String host,
    required String stateField,
    required Object? round,
    required String phase,
    required Map<String, dynamic> changes,
    bool Function(Map<String, dynamic>)? canUpdate,
  }) {
    return _firestore.runTransaction((tx) async {
      final data = (await tx.get(room)).data();
      final state = data?[stateField] as Map?;
      if (data == null ||
          data['durum'] != 'BASLADI' ||
          data['kurucu'] != host ||
          state?['round'] != round ||
          state?['phase'] != phase ||
          canUpdate?.call(data) == false) return;
      tx.update(room, changes);
    });
  }

  static Future<Map<String, dynamic>?> resolveRandomTimeout({
    required String code,
    required String player,
  }) async {
    final ref = _rooms.doc(code);
    return _firestore.runTransaction((tx) async {
      final data = (await tx.get(ref)).data();
      if (data == null) return null;
      if (data['durum'] == 'BASLADI') return data;
      if (data['durum'] == 'BEKLIYOR' && data['kurucu'] == player) {
        tx.delete(ref);
      }
      return null;
    });
  }
}
