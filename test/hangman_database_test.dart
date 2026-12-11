import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:isim_sehir_hayvan/database/database_downloader.dart';
import 'package:isim_sehir_hayvan/database/database_manager.dart';
import 'package:isim_sehir_hayvan/database/database_update_service.dart';
import 'package:isim_sehir_hayvan/hangman/hangman_dictionary.dart';
import 'package:isim_sehir_hayvan/hangman/hangman_solo_page.dart';
import 'package:isim_sehir_hayvan/harf_al/harf_al_clue_policy.dart';
import 'package:isim_sehir_hayvan/harf_al/harf_al_engine.dart';
import 'package:isim_sehir_hayvan/l10n/app_localizations.dart';
import 'package:isim_sehir_hayvan/wordle/wordle_options.dart'
    show WordleSpelling;
import 'package:path/path.dart' as p;
import 'package:sqflite_common_ffi/sqflite_ffi.dart';

import '../tool/database/local_database_release_source.dart';

void main() {
  final release = LocalDatabaseReleaseSource('database_release/v8.8.0');
  final downloads = <String>[];
  late String dataPath;
  late DatabaseManager manager;

  DatabaseUpdateService store(DatabasePackageSource source) =>
      DatabaseUpdateService(
          rootPath: dataPath, factory: databaseFactoryFfi, source: source);

  setUpAll(() async {
    sqfliteFfiInit();
    final directory = await Directory.systemTemp.createTemp('hangman-v93-');
    dataPath = await directory.resolveSymbolicLinks();
    final temp = await Directory.systemTemp.resolveSymbolicLinks();
    if (p.dirname(dataPath) == temp &&
        p.basename(dataPath).startsWith('hangman-v93-')) {
      addTearDown(() => Directory(dataPath).delete(recursive: true));
    }
    manager = await DatabaseManager.open(
      manifest: await release.loadManifest(),
      updates: store(_Source((package) {
        downloads.add(package.id);
        return release.open(package);
      })),
    );
  });

  test('the first Spanish game downloads only its puzzle package', () async {
    final progress = <int>[];
    await HangmanDictionary.open(
      manager,
      const HangmanOptions(language: DatabaseLanguage.es, length: 11),
      onProgress: (event) => progress.add(event.receivedBytes),
    );
    expect(downloads, ['es_puzzle']);
    expect(progress.first, 0);
    expect(
        progress.last,
        manager
            .packageFor(DatabaseGame.adamAsmaca, DatabaseLanguage.es)
            .downloadBytes);
  });

  group('V8.8.0 real question pools', () {
    for (final language in DatabaseLanguage.values) {
      for (final difficulty in HangmanOptions.difficulties) {
        for (final length in HangmanOptions.lengths) {
          test('${language.name} ${difficulty.name} $length letters', () async {
            final game = await HangmanDictionary.open(
                manager,
                HangmanOptions(
                    language: language,
                    difficulty: difficulty,
                    length: length));
            final questions = await game.pick(count: 3);
            expect(questions.map((row) => row.word).toSet(), hasLength(3));
            final letters = HangmanOptions.keyboard(language).toSet();
            await manager.withDatabase(DatabaseGame.adamAsmaca, language,
                (db) async {
              final pool = await db.query('question_pool',
                  columns: ['word'],
                  where: 'length = ? AND difficulty = ?',
                  whereArgs: [length, difficulty.code]);
              final words = {for (final row in pool) row['word']! as String};
              expect(words, isNotEmpty);
              for (final word in words) {
                final display = WordleSpelling.display(word, language);
                expect(display, hasLength(length));
                expect(display.split('').every(letters.contains), isTrue,
                    reason: display);
              }
              for (final question in questions) {
                expect(words,
                    contains(WordleSpelling.key(question.word, language)));
                expect(question.category, isNull);
                expect(question.clue, isNotEmpty, reason: question.word);
                expect(
                    HarfAlCluePolicy.check(
                        question.word, question.clue!, language),
                    isNull,
                    reason: question.word);
              }
            }, requiredRevision: game.config.revision);
          });
        }
      }
    }
  });

  const hintLabels = {
    DatabaseLanguage.en: 'Hint: ',
    DatabaseLanguage.de: 'Hinweis: ',
    DatabaseLanguage.es: 'Pista: ',
  };

  for (final entry in hintLabels.entries) {
    testWidgets('${entry.key.name} shows a definition in the solo round',
        (tester) async {
      tester.view.devicePixelRatio = 1;
      tester.view.physicalSize = const Size(320, 480);
      addTearDown(tester.view.reset);
      final hint = find.textContaining(entry.value);
      await tester.runAsync(() async {
        final dictionary = await HangmanDictionary.open(
            manager, HangmanOptions(language: entry.key));
        await tester.pumpWidget(MaterialApp(
          locale: Locale(entry.key.name),
          localizationsDelegates: AppLocalizations.localizationsDelegates,
          supportedLocales: AppLocalizations.supportedLocales,
          home: HangmanSoloPage(
              language: entry.key.name,
              oyuncuAdi: 'Misafir',
              dictionary: dictionary),
        ));
        for (var i = 0; i < 300 && hint.evaluate().isEmpty; i++) {
          await Future<void>.delayed(const Duration(milliseconds: 10));
          await tester.pump();
        }
      });
      expect(hint, findsOneWidget);
      expect(tester.widget<Text>(hint).data!.substring(entry.value.length),
          isNotEmpty);
      expect(tester.takeException(), isNull);
      await tester.pumpWidget(const SizedBox.shrink());
    });
  }

  test('Harf Al reuses the installed Turkish puzzle and supplies real clues',
      () async {
    const language = DatabaseLanguage.tr;
    final before = downloads.length;
    final hangman =
        await manager.ensurePackage(DatabaseGame.adamAsmaca, language);
    final harfAl = await manager.ensurePackage(DatabaseGame.harfAl, language);
    final questions = await HarfAlEngine.puzzleSorulari(manager);
    expect(hangman.path, harfAl.path);
    expect(hangman.package.revision, harfAl.package.revision);
    expect(downloads.length, before);
    expect(downloads.toSet(),
        {'tr_puzzle', 'en_puzzle', 'de_puzzle', 'es_puzzle'});
    expect(downloads, hasLength(4));
    expect(questions.map((question) => question.harfSayisi),
        [4, 4, 5, 5, 6, 6, 7, 7, 8, 8, 9, 9, 10, 10]);
    expect(questions.every((question) => question.tanim.isNotEmpty), isTrue);
    expect(questions.map((question) => question.kelime).toSet(), hasLength(14));
  });

  test('offline restart and exact room revision preserve the chosen settings',
      () async {
    const options = HangmanOptions(
        language: DatabaseLanguage.es,
        difficulty: DatabaseDifficulty.hard,
        length: 11);
    final original = await HangmanDictionary.open(manager, options);
    final config = original.config;
    final offline = await DatabaseManager.open(
      updates: store(_Source((_) => Stream.error(StateError('Offline')))),
    );
    final reopened = await HangmanDictionary.open(offline, options,
        requiredRevision: config.revision);
    expect(reopened.config.identity, config.identity);
    expect((await reopened.pick()).single.word, hasLength(11));
    await expectLater(
      HangmanDictionary.open(offline, options, requiredRevision: (
        packageId: config.revision.packageId,
        version: '8.8.1',
        schemaVersion: config.revision.schemaVersion,
        databaseSha256: config.revision.databaseSha256,
      )),
      throwsStateError,
    );
    final room = <String, dynamic>{
      'odaDili': 'es',
      HangmanRoomConfig.field: config.toJson(),
      HangmanRoomConfig.verifiedField: {
        'host': config.identity,
        'guest': config.identity
      },
    };
    const players = ['host', 'guest'];
    expect(HangmanRoomConfig.read(room)?.identity, config.identity);
    expect(HangmanRoomConfig.allowsPlay(room, config, players), isTrue);
    expect(HangmanRoomConfig.allowsPlay(room, null, players), isFalse);
    expect(HangmanRoomConfig.allowsPlay(room, config, [...players, 'other']),
        isFalse);
    for (final (key, value) in <(String, Object)>[
      ('language', 'de'),
      ('difficulty', 0),
      ('length', 3),
      ('length', 9),
      ('packageId', 'es_wordle'),
      ('version', '8.8.1'),
      ('schemaVersion', '8.8.1'),
      ('databaseSha256', '0' * 64),
    ]) {
      expect(
          HangmanRoomConfig.allowsPlay({
            ...room,
            HangmanRoomConfig.field: {...config.toJson(), key: value},
          }, config, players),
          isFalse,
          reason: key);
    }
    expect(
        HangmanRoomConfig.allowsPlay({'odaDili': 'tr'}, null, players), isTrue);
  });
}

class _Source implements DatabasePackageSource {
  _Source(this._open);

  final Stream<List<int>> Function(DatabasePackage) _open;

  @override
  Stream<List<int>> open(DatabasePackage package) => _open(package);
}
