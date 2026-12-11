import 'dart:convert';
import 'dart:io';
import 'dart:math';

import 'package:flutter_test/flutter_test.dart';
import 'package:isim_sehir_hayvan/database/database_downloader.dart';
import 'package:isim_sehir_hayvan/database/database_manager.dart';
import 'package:isim_sehir_hayvan/database/database_runtime.dart';
import 'package:isim_sehir_hayvan/database/database_update_service.dart';
import 'package:isim_sehir_hayvan/hangman/hangman_dictionary.dart';
import 'package:isim_sehir_hayvan/harf_al/harf_al_clue_policy.dart';
import 'package:isim_sehir_hayvan/harf_al/harf_al_dictionary.dart';
import 'package:isim_sehir_hayvan/wordle/wordle_options.dart'
    show WordleSpelling;
import 'package:path/path.dart' as p;
import 'package:sqflite_common_ffi/sqflite_ffi.dart';

import '../tool/database/local_database_release_source.dart';

void main() {
  final release = LocalDatabaseReleaseSource('database_release/v8.8.0');
  final downloads = <String>[];
  late DatabaseManager manager;
  late String rootPath;
  final matrix = <Map<String, Object>>[];
  IOSink? audit;

  setUpAll(() async {
    sqfliteFfiInit();
    final folder = await Directory.systemTemp.createTemp('harf-al-v94-');
    rootPath = await folder.resolveSymbolicLinks();
    final temp = await Directory.systemTemp.resolveSymbolicLinks();
    if (p.dirname(rootPath) == temp &&
        p.basename(rootPath).startsWith('harf-al-v94-')) {
      addTearDown(() => Directory(rootPath).delete(recursive: true));
    }
    manager = await DatabaseManager.open(
      manifest: await release.loadManifest(),
      updates: DatabaseUpdateService(
          rootPath: rootPath,
          factory: databaseFactoryFfi,
          source: _Source(release, downloads)),
    );
    GameDatabaseRuntime.useDevelopmentManager(() async => manager);
    if (Platform.environment['HARF_AL_WRITE_AUDIT'] == '1') {
      final directory =
          await Directory('build/harf-al-audit').create(recursive: true);
      audit = File(p.join(directory.path, 'definitions.jsonl')).openWrite();
      addTearDown(() async {
        await audit!.close();
        await File(p.join(directory.path, 'matrix.json'))
            .writeAsString(const JsonEncoder.withIndent('  ').convert(matrix));
      });
    }
  });

  test('Spanish Harf Al installs only its puzzle and Hangman reuses it',
      () async {
    final game = await HarfAlDictionary.prepare(
        const HarfAlOptions(language: DatabaseLanguage.es));
    final hangman = await HangmanDictionary.open(
        manager, const HangmanOptions(language: DatabaseLanguage.es),
        requiredRevision: game.config.revision);
    expect(hangman.config.revision, game.config.revision);
    expect(downloads, ['es_puzzle']);
    if (audit != null) {
      await File('build/harf-al-audit/native-es-config.json')
          .writeAsString(jsonEncode(game.config.toJson()));
    }
  });

  test('German Hangman installs its puzzle and Harf Al reuses it', () async {
    final hangman = await HangmanDictionary.open(
        manager, const HangmanOptions(language: DatabaseLanguage.de));
    final game = await HarfAlDictionary.prepare(
        const HarfAlOptions(language: DatabaseLanguage.de),
        requiredRevision: hangman.config.revision);
    expect(game.config.revision, hangman.config.revision);
    expect(downloads, ['es_puzzle', 'de_puzzle']);
  });

  for (final language in DatabaseLanguage.values) {
    for (final difficulty in HarfAlOptions.difficulties) {
      group('${language.name} difficulty ${difficulty.code}', () {
        late HarfAlDictionary game;
        final reasons = <int, Map<String, int>>{};
        setUpAll(() async {
          game = await HarfAlDictionary.open(manager,
              HarfAlOptions(language: language, difficulty: difficulty),
              audit: (length, word, id, rejection) {
            final key = rejection?.name ?? 'passesAutomaticScreening';
            final counts = reasons.putIfAbsent(length, () => {});
            counts.update(key, (count) => count + 1, ifAbsent: () => 1);
            audit?.writeln(jsonEncode({
              'language': language.name,
              'difficulty': difficulty.code,
              'length': length,
              'word': word,
              'definitionId': id,
              'decision': key,
              'needsHumanReview': id != null &&
                  (rejection == null ||
                      rejection == HarfAlRejection.uncertainLanguage ||
                      rejection == HarfAlRejection.wrongLanguage),
            }));
          });
        });
        for (final length in HarfAlOptions.lengths) {
          test('$length letters have two or more distinct questions', () {
            final words = game.wordCount(length);
            final clues = game.clueCount(length);
            matrix.add({
              'language': language.name,
              'difficulty': difficulty.code,
              'length': length,
              'questions': words,
              'distinctWordDefinitionPairs': clues,
              'rowDecisions': reasons[length]!,
            });
            expect(words, greaterThanOrEqualTo(2));
            expect(clues, greaterThanOrEqualTo(words));
          });
        }
        test('picks 14 unique eligible answers and validates the ordered deck',
            () async {
          final questions = game.pick(random: Random(94));
          final deck = questions.map((question) => question.toJson()).toList();
          expect(questions.map((question) => question.harfSayisi),
              [4, 4, 5, 5, 6, 6, 7, 7, 8, 8, 9, 9, 10, 10]);
          expect(questions.map((question) => question.kelime).toSet(),
              hasLength(14));
          expect(game.containsDeck(deck), isTrue);
          expect(game.containsDeck([...deck.skip(1), deck.first]), isFalse);
          expect(game.containsDeck([deck.first, ...deck.take(13)]), isFalse);
          expect(
              game.containsDeck([
                {...deck.first, 'tanim': 'another definition'},
                ...deck.skip(1),
              ]),
              isFalse);
          final keys =
              HarfAlOptions.keyboard(language).expand((row) => row).toSet();
          await manager.withDatabase(DatabaseGame.harfAl, language, (db) async {
            for (final question in questions) {
              expect(question.kelime.split('').every(keys.contains), isTrue);
              final word = WordleSpelling.key(question.kelime, language);
              final rows = await db.rawQuery('''
                SELECT d.definition FROM question_pool q JOIN definitions d USING(word)
                WHERE q.word = ? AND q.length = ? AND q.difficulty = ?
              ''', [word, question.harfSayisi, difficulty.code]);
              expect(
                  rows.map((r) =>
                      HarfAlCluePolicy.clean(r['definition']! as String)),
                  contains(question.tanim));
            }
          }, requiredRevision: game.config.revision);
        });
      });
    }
  }

  test('all four package caches can reopen offline after manager restart',
      () async {
    final offline = await DatabaseManager.open(
        updates: DatabaseUpdateService(
            rootPath: rootPath,
            factory: databaseFactoryFfi,
            source: const _Offline()));
    for (final language in DatabaseLanguage.values) {
      final game = await HarfAlDictionary.open(
          offline, HarfAlOptions(language: language));
      expect(game.pick(), hasLength(14));
    }
    expect(downloads.toSet(),
        {'tr_puzzle', 'en_puzzle', 'de_puzzle', 'es_puzzle'});
    expect(downloads, hasLength(4));
  });

  test('definition screening catches structure, language, and answer leaks',
      () {
    HarfAlRejection? check(String word, String clue,
            [DatabaseLanguage language = DatabaseLanguage.en]) =>
        HarfAlCluePolicy.check(word, HarfAlCluePolicy.clean(clue), language);
    expect(check('paper', '  '), HarfAlRejection.missingDefinition);
    expect(check('paper', 'Material'), HarfAlRejection.tooShort);
    expect(check('paper', '<i>A thin sheet</i>'), HarfAlRejection.markup);
    expect(check('paper', 'See also thin material'), HarfAlRejection.redirect);
    expect(
        check('paper', 'A sheet of PAPER for writing'), HarfAlRejection.answer);
    expect(check('child', 'A group of children who play together'),
        HarfAlRejection.inflection);
    expect(check('swim', 'A competition for swimming in a pool'),
        HarfAlRejection.inflection);
    expect(check('paper', 'Una cosa que se utiliza con los demás'),
        HarfAlRejection.wrongLanguage);
    expect(check('paper', 'A pornographic product for adults'),
        HarfAlRejection.inappropriate);
    expect(
        check('kitap', 'Kitabın kenarına konan bir ayraç', DatabaseLanguage.tr),
        HarfAlRejection.inflection);
    expect(
        check('straße', 'Die größte der Straßen in der Stadt',
            DatabaseLanguage.de),
        HarfAlRejection.inflection);
    expect(check('niña', 'Las niñas caminan por la calle', DatabaseLanguage.es),
        HarfAlRejection.inflection);
    expect(check('lápiz', 'Un instrumento para escribir o dibujar'),
        HarfAlRejection.wrongLanguage);
    expect(
        check('lápiz', 'Un instrumento para escribir o dibujar',
            DatabaseLanguage.es),
        isNull);
  });

  test(
      'keyboards and displayed words preserve the selected language characters',
      () {
    const words = {
      DatabaseLanguage.tr: ('ılık', 'ILIK'),
      DatabaseLanguage.en: ('first', 'FIRST'),
      DatabaseLanguage.de: ('süß', 'SÜẞ'),
      DatabaseLanguage.es: ('niñez', 'NIÑEZ'),
    };
    for (final entry in words.entries) {
      final (word, display) = entry.value;
      final keys =
          HarfAlOptions.keyboard(entry.key).expand((row) => row).toSet();
      expect(WordleSpelling.display(word, entry.key), display);
      expect(WordleSpelling.key(display, entry.key), word);
      expect(display.length, word.length);
      expect(display.split('').every(keys.contains), isTrue);
    }
    expect(WordleSpelling.display('iş', DatabaseLanguage.tr), 'İŞ');
    expect(
        WordleSpelling.display('camio\u0301n', DatabaseLanguage.es), 'CAMIÓN');
  });
}

class _Source implements DatabasePackageSource {
  _Source(this.release, this.downloads);
  final LocalDatabaseReleaseSource release;
  final List<String> downloads;

  @override
  Stream<List<int>> open(DatabasePackage package) {
    downloads.add(package.id);
    return release.open(package);
  }
}

class _Offline implements DatabasePackageSource {
  const _Offline();

  @override
  Stream<List<int>> open(DatabasePackage package) =>
      Stream.error(StateError('No network for ${package.id}'));
}
