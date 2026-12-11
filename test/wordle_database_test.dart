import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:isim_sehir_hayvan/database/database_downloader.dart';
import 'package:isim_sehir_hayvan/database/database_manager.dart';
import 'package:isim_sehir_hayvan/database/database_update_service.dart';
import 'package:isim_sehir_hayvan/wordle/wordle_board.dart';
import 'package:isim_sehir_hayvan/wordle/wordle_dictionary.dart';
import 'package:isim_sehir_hayvan/wordle/wordle_engine.dart';
import 'package:isim_sehir_hayvan/wordle/wordle_options.dart';
import 'package:isim_sehir_hayvan/wordle/wordle_solo_page.dart';
import 'package:sqflite_common_ffi/sqflite_ffi.dart';

import '../tool/database/local_database_release_source.dart';

void main() {
  final release = LocalDatabaseReleaseSource('database_release/v8.8.0');
  late Directory data;
  late DatabaseManager manager;
  final opened = <String>[];

  DatabaseUpdateService store(DatabasePackageSource source) =>
      DatabaseUpdateService(
          rootPath: data.path, factory: databaseFactoryFfi, source: source);

  setUpAll(() async {
    sqfliteFfiInit();
    data = await Directory.systemTemp.createTemp('wordle-v92-');
    addTearDown(() => data.delete(recursive: true));
    manager = await DatabaseManager.open(
        manifest: await release.loadManifest(),
        updates: store(_Source((package) {
          opened.add(package.id);
          return release.open(package);
        })));
  });

  const poolCounts = {
    DatabaseLanguage.tr: [
      (1119, 749, 768, 6609),
      (691, 643, 797, 6947),
      (542, 616, 797, 8220)
    ],
    DatabaseLanguage.en: [
      (765, 547, 740, 11752),
      (843, 690, 1064, 21612),
      (812, 715, 1179, 32947)
    ],
    DatabaseLanguage.de: [
      (574, 440, 516, 3648),
      (666, 609, 795, 5880),
      (572, 569, 847, 7860)
    ],
    DatabaseLanguage.es: [
      (564, 365, 457, 4276),
      (563, 434, 648, 6755),
      (583, 513, 799, 9059)
    ],
  };

  for (final language in DatabaseLanguage.values) {
    for (final length in WordleOptions.lengths) {
      for (final level in WordleOptions.difficulties) {
        test(
            '${language.name} $length ${level.name} draws a question and validates real answers',
            () async {
          final priorDownloads = opened.length;
          final options = WordleOptions(
              language: language, length: length, difficulty: level);
          final game = await WordleDictionary.open(manager, options);
          expect(game.config!.revision.packageId, '${language.name}_wordle');
          final target = await game.pick();
          expect(target, hasLength(length));
          final reviewGuess = await manager
              .withDatabase(DatabaseGame.wordle, language, (db) async {
            final found = await db.query('question_pool',
                where: 'word = ? AND length = ? AND difficulty = ?',
                whereArgs: [
                  WordleSpelling.key(target, language),
                  length,
                  level.code
                ]);
            expect(found, hasLength(1));
            final (easy, medium, hard, answers) =
                poolCounts[language]![length - 5];
            final questionCount = [easy, medium, hard][level.code - 1];
            expect(
                (await db.rawQuery(
                        'SELECT COUNT(*) AS total FROM question_pool WHERE length = ? AND difficulty = ?',
                        [length, level.code]))
                    .single['total'],
                questionCount);
            expect(
                (await db.rawQuery(
                        'SELECT COUNT(*) AS total FROM answer_pool WHERE length = ?',
                        [length]))
                    .single['total'],
                answers);
            return (await db.query('answer_pool',
                    columns: ['word'],
                    where: 'length = ? AND is_question = 0',
                    whereArgs: [length],
                    limit: 1))
                .single['word']! as String;
          }, requiredRevision: game.config!.revision);
          expect(await game.accepts(target), isTrue);
          expect(
              await game.accepts(WordleSpelling.display(reviewGuess, language)),
              isTrue);
          expect(await game.accepts('?' * length), isFalse);
          expect(await game.accepts('$target?'), isFalse);
          expect(
              WordleEngine.tahminiDegerlendir(target, target,
                  language: language),
              everyElement(HarfDurumu.dogruYer));
          expect(opened.skip(priorDownloads),
              everyElement('${language.name}_wordle'));
        });
      }
    }
  }

  test('a Spanish Wordle install requests only es_wordle', () async {
    final requested = <String>[];
    final selected = DatabaseManager(
        manifest: manager.manifest,
        updates: DatabaseUpdateService(
            rootPath: '${data.path}${Platform.pathSeparator}selected',
            factory: databaseFactoryFfi,
            source: _Source((package) {
              requested.add(package.id);
              return release.open(package);
            })));
    await WordleDictionary.open(
        selected, const WordleOptions(language: DatabaseLanguage.es));
    expect(requested, ['es_wordle']);
  });

  test(
      'cached manifest and pinned Spanish package work after an offline restart',
      () async {
    const options = WordleOptions(
        language: DatabaseLanguage.es,
        length: 7,
        difficulty: DatabaseDifficulty.hard);
    await WordleDictionary.open(manager, options);
    final offline = await DatabaseManager.open(
        updates: store(_Source(
            (_) => Stream.error(StateError('No network in this test')))));
    final expected =
        manager.packageFor(DatabaseGame.wordle, DatabaseLanguage.es).revision;
    final game = await WordleDictionary.open(offline, options,
        requiredRevision: expected);
    expect(game.config!.revision, expected);
    expect(await game.accepts(await game.pick()), isTrue);
    final unavailable = (
      packageId: expected.packageId,
      version: '8.9.0',
      schemaVersion: expected.schemaVersion,
      databaseSha256: '0' * 64
    );
    await expectLater(
        WordleDictionary.open(offline, options, requiredRevision: unavailable),
        throwsStateError);
  });

  test(
      'all actual question characters can be entered through the matching keyboard',
      () async {
    for (final language in DatabaseLanguage.values) {
      final keys = WordleEngine.keyboard(language, legacy: false)
          .expand((row) => row)
          .toSet();
      await manager.withDatabase(DatabaseGame.wordle, language, (db) async {
        final questions = await db.query('question_pool', columns: ['word']);
        final letters = questions
            .expand((row) =>
                WordleSpelling.display(row['word']! as String, language)
                    .split(''))
            .toSet();
        expect(letters.difference(keys), isEmpty, reason: language.name);
      });
    }
  });

  test(
      'spelling preserves Turkish dotted I, German sharp S and Spanish accents',
      () {
    expect(WordleSpelling.key('Iİıi', DatabaseLanguage.tr), 'ıiıi');
    expect(WordleSpelling.key('I\u0307ŞIK', DatabaseLanguage.tr), 'işık');
    expect(WordleSpelling.display('âlim', DatabaseLanguage.tr), 'ÂLİM');
    expect(WordleSpelling.display('außen', DatabaseLanguage.de), 'AUẞEN');
    expect(WordleSpelling.key('AUẞEN', DatabaseLanguage.de), 'außen');
    expect(WordleSpelling.key('A\u0301RBOL', DatabaseLanguage.es), 'árbol');
    expect(WordleSpelling.display('cañón', DatabaseLanguage.es), 'CAÑÓN');
    expect(WordleSpelling.key('INBOX', DatabaseLanguage.en), 'inbox');
  });

  test('repeated letters and score rules work for each board size', () {
    for (final (target, guess, colors) in [
      ('AABBC', 'BAAAA', '12100'),
      ('AABBCC', 'BAAAAB', '121001'),
      ('AABBCCD', 'BAAAABC', '1210011'),
    ]) {
      expect(
          WordleEngine.durumlariDeseneCevir(
              WordleEngine.tahminiDegerlendir(guess, target)),
          colors);
    }
    expect(
        WordleEngine.durumlariDeseneCevir(
            WordleEngine.tahminiDegerlendir('İSLAK', 'ISLAK')),
        '02222');
    expect(
        WordleEngine.durumlariDeseneCevir(WordleEngine.tahminiDegerlendir(
            'AUSEN', 'AUẞEN',
            language: DatabaseLanguage.de)),
        '22022');
    expect(WordleEngine.maksimumHak, 6);
    expect([
      for (var attempt = 1; attempt <= 6; attempt++)
        WordleEngine.puanHesapla(bildi: true, denemeSayisi: attempt)
    ], [
      100,
      85,
      70,
      55,
      40,
      25
    ]);
  });

  test(
      'Wordle room starts only when every player verified the same options and revision',
      () async {
    const options = WordleOptions(
        language: DatabaseLanguage.es,
        length: 6,
        difficulty: DatabaseDifficulty.medium);
    final host = await WordleDictionary.open(manager, options);
    final setup = host.config!;
    WordleRuntime.useDevelopmentManager(() async => manager);
    final guest = await WordleRuntime.prepare(options, room: setup);
    await expectLater(
        WordleRuntime.prepare(options.copyWith(length: 7), room: setup),
        throwsStateError);
    final room = <String, dynamic>{
      'odaDili': 'es',
      WordleRoomConfig.field: setup.toJson(),
      WordleRoomConfig.verifiedField: {
        'Ana': setup.identity,
        'Luis': guest.config!.identity
      },
    };
    const players = ['Ana', 'Luis'];
    expect(WordleRoomConfig.read(room)?.identity, setup.identity);
    expect(WordleRoomConfig.allowsPlay(room, setup, players), isTrue);
    expect(WordleRoomConfig.allowsPlay(room, null, players), isFalse);
    expect(WordleRoomConfig.allowsPlay(room, setup, [...players, 'Inés']),
        isFalse);
    for (final (key, value) in <(String, Object)>[
      ('length', 7),
      ('difficulty', 3),
      ('packageId', 'de_wordle'),
      ('language', 'en'),
      ('version', '8.8.1'),
      ('schemaVersion', '8.7.6'),
      ('databaseSha256', '0' * 64),
    ]) {
      final mismatch = {
        ...room,
        WordleRoomConfig.field: {...setup.toJson(), key: value}
      };
      expect(WordleRoomConfig.allowsPlay(mismatch, setup, players), isFalse,
          reason: key);
    }
    expect(
        WordleRoomConfig.allowsPlay({...room, 'odaDili': 'tr'}, setup, players),
        isFalse);
    expect(
        WordleRoomConfig.allowsPlay({'odaDili': 'tr'}, null, players), isTrue);
  });

  testWidgets(
      'Spanish seven-letter gameplay keeps Spanish instructions on a narrow display',
      (tester) async {
    final game = await tester.runAsync(() => WordleDictionary.open(
        manager,
        const WordleOptions(
            language: DatabaseLanguage.es,
            length: 7,
            difficulty: DatabaseDifficulty.medium)));
    tester.view.devicePixelRatio = 1;
    tester.view.physicalSize = const Size(320, 480);
    addTearDown(tester.view.reset);
    await tester.runAsync(() async {
      await tester.pumpWidget(MaterialApp(
          home: WordleSoloPage(oyuncuAdi: 'Misafir', dictionary: game!)));
      // Let the native SQLite lookup complete outside the fake widget clock.
      for (var poll = 0;
          poll < 200 && find.byType(WordleBoard).evaluate().isEmpty;
          poll++) {
        await Future<void>.delayed(const Duration(milliseconds: 10));
        await tester.pump();
      }
    });
    await tester.pumpAndSettle();
    expect(
        find.descendant(
            of: find.byType(WordleBoard),
            matching: find.byType(AnimatedContainer)),
        findsNWidgets(42));
    await tester.tap(find.widgetWithText(FilledButton, 'ENVIAR'));
    await tester.pumpAndSettle();
    expect(find.text('Introduce una palabra de 7 letras.'), findsOneWidget);
    await tester.tap(find.text('Ñ'));
    await tester.pumpAndSettle();
    expect(
        find.descendant(of: find.byType(WordleBoard), matching: find.text('Ñ')),
        findsOneWidget);
    expect(tester.takeException(), isNull);
  });
}

class _Source implements DatabasePackageSource {
  _Source(this._open);

  final Stream<List<int>> Function(DatabasePackage) _open;

  @override
  Stream<List<int>> open(DatabasePackage package) => _open(package);
}
