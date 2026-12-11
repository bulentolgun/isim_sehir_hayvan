import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:isim_sehir_hayvan/database/database_downloader.dart';
import 'package:isim_sehir_hayvan/database/database_manager.dart';
import 'package:isim_sehir_hayvan/database/database_update_service.dart';
import 'package:isim_sehir_hayvan/kelime_islem/kelime_islem_dictionary.dart';
import 'package:path/path.dart' as p;
import 'package:sqflite_common_ffi/sqflite_ffi.dart';

import '../tool/database/local_database_release_source.dart';

const _game = DatabaseGame.kelimeIslem;

void main() {
  final release = LocalDatabaseReleaseSource('database_release/v8.8.0');
  final downloads = <String>[];
  final productionSamples = <int>[];
  final solutionSamples = <int>[];
  late DatabaseManager manager;

  setUpAll(() async {
    sqfliteFfiInit();
    final temp = await Directory.systemTemp.createTemp('kelime-islem-v96-');
    final root = await temp.resolveSymbolicLinks();
    if (p.dirname(root) == await Directory.systemTemp.resolveSymbolicLinks() &&
        p.basename(root).startsWith('kelime-islem-v96-')) {
      addTearDown(() => Directory(root).delete(recursive: true));
    }
    manager = await DatabaseManager.open(
      manifest: await release.loadManifest(),
      updates: DatabaseUpdateService(
          rootPath: root,
          factory: databaseFactoryFfi,
          source: _RecordedSource(release, downloads)),
    );
  });

  test('first play installs the requested Spanish package only', () async {
    final game = await KelimeIslemDictionary.open(
        manager, const KelimeIslemOptions(language: DatabaseLanguage.es));
    expect(await game.round(), isNotNull);
    expect(downloads, ['es_bir_kelime_bir_islem']);
  });

  for (final language in DatabaseLanguage.values) {
    for (final difficulty in KelimeIslemOptions.difficulties) {
      test('${language.name} ${difficulty.name} produces solvable SQLite racks',
          () async {
        final game = await KelimeIslemDictionary.open(manager,
            KelimeIslemOptions(language: language, difficulty: difficulty));
        final seeds = <String>{};
        for (var count = 0; count < 8; count++) {
          final timer = Stopwatch()..start();
          final round = await game.round();
          productionSamples.add(timer.elapsedMicroseconds);
          final rack = round.harfler;
          final word = round.ornekUzunKelime;
          expect(game.isRack(rack), isTrue);
          expect(word, hasLength(8));
          expect(await game.accepts(word, rack), isTrue);
          expect(await game.accepts(word.substring(0, 2), rack), isFalse);
          expect(await game.accepts('????????', rack), isFalse);
          seeds.add(game.options.key(word));
          timer.reset();
          final solutions = await game.solutions(rack);
          solutionSamples.add(timer.elapsedMicroseconds);
          expect(solutions, isNotEmpty);
          final lengths = solutions.map((solution) => solution.length).toList();
          expect(lengths,
              orderedEquals([...lengths]..sort((a, b) => b.compareTo(a))));
          expect(solutions.toSet(), hasLength(solutions.length));
          for (final solution in solutions) {
            expect(await game.accepts(solution, rack), isTrue);
          }
        }
        await manager.withDatabase(_game, language, (db) async {
          final levels = await db.rawQuery(
              'SELECT difficulty FROM question_pool WHERE word IN (${List.filled(seeds.length, '?').join(',')})',
              seeds.toList());
          expect(levels, hasLength(seeds.length));
          expect(levels.every((row) => row['difficulty'] == difficulty.code),
              isTrue);
        }, requiredRevision: game.config.revision);
      });
    }

    test('${language.name} indexed solutions match an independent full scan',
        () async {
      final game = await KelimeIslemDictionary.open(
          manager, KelimeIslemOptions(language: language));
      final sample = await manager.withDatabase(_game, language, (db) async {
        final data = await db.rawQuery('''
          SELECT word FROM answer_pool WHERE length = 9 ORDER BY word LIMIT 1
        ''');
        final sizes = await db.rawQuery('''
          SELECT difficulty, COUNT(*) AS total, SUM(length = 8) AS seeds
          FROM answer_pool GROUP BY difficulty
        ''');
        // Large IN lists should still use the signature index.
        final plan = await db.rawQuery(
          'EXPLAIN QUERY PLAN SELECT word FROM answer_pool '
          'WHERE letter_signature IN (${List.filled(800, '?').join(',')})',
          List.filled(800, 'abc'),
        );
        expect(plan.map((row) => row['detail']).join(' '),
            contains('idx_signature'));
        // ignore: avoid_print
        print(
            '${language.name} counts=$sizes queryPlan=${plan.single['detail']}');
        return data.single['word']! as String;
      }, requiredRevision: game.config.revision);
      final rack = [
        ...game.options.display(sample.substring(1)).split(''),
        '★'
      ];
      expect(await game.accepts(game.options.display(sample), rack), isTrue);
      final indexedTimer = Stopwatch()..start();
      final indexed = await game.solutions(rack, limit: 100000);
      indexedTimer.stop();
      expect(indexed, contains(game.options.display(sample)));

      final scanTimer = Stopwatch()..start();
      final plain = rack.take(8).map(game.options.key).toList();
      final scanned = await manager.withDatabase(_game, language, (db) async {
        final rows = await db.query('answer_pool', columns: ['word']);
        return {
          for (final row in rows)
            if (_missing(row['word']! as String, plain) <= 1)
              game.options.display(row['word']! as String),
        };
      }, requiredRevision: game.config.revision);
      scanTimer.stop();
      expect(indexed.toSet(), scanned);
      // ignore: avoid_print
      print(
          '${language.name} exhaustive indexed=${indexedTimer.elapsedMicroseconds}us '
          'full scan=${scanTimer.elapsedMicroseconds}us solutions=${indexed.length}');
    });
  }

  test('duplicates use separate tiles and the joker can replace only one',
      () async {
    final english = await KelimeIslemDictionary.open(
        manager, const KelimeIslemOptions(language: DatabaseLanguage.en));
    final noT = ['L', 'E', 'E', 'R', 'A', 'I', 'O', 'S', '★'];
    final withT = [...noT]..[7] = 'T';
    expect(english.canBuild('letter', noT), isFalse);
    expect(await english.accepts('letter', withT), isTrue);
    expect(english.canBuild('letter', [...withT]..[8] = 'T'), isFalse);
    expect(english.canBuild('letter', [...noT]..[7] = '★'), isFalse);
    expect(await english.accepts('tletre', withT), isFalse);
  });

  test(
      'locale-specific letters and decomposed accents keep their tile identity',
      () async {
    final cases = {
      DatabaseLanguage.tr: (
        'acı',
        ['A', 'C', 'E', 'R', 'N', 'M', 'S', 'L', '★']
      ),
      DatabaseLanguage.de: (
        'fuß',
        ['F', 'U', 'Ü', 'Ä', 'Ö', 'A', 'E', 'B', '★']
      ),
      DatabaseLanguage.es: (
        'an\u0303o',
        ['A', 'O', 'E', 'R', 'S', 'D', 'U', 'G', '★']
      ),
    };
    for (final entry in cases.entries) {
      final game = await KelimeIslemDictionary.open(
          manager, KelimeIslemOptions(language: entry.key));
      final (word, rack) = entry.value;
      expect(await game.accepts(word, rack), isTrue);
      expect(await game.solutions(rack, limit: 100000),
          contains(game.options.display(word)));
    }
    const tr = KelimeIslemOptions();
    expect(tr.jokerLetter('i'), 'İ');
    expect(tr.jokerLetter('ı'), 'I');
    expect(tr.jokerLetter('q'), isNull);
    const de = KelimeIslemOptions(language: DatabaseLanguage.de);
    expect(de.jokerLetter('ß'), 'ẞ');
    expect(de.jokerLetter('u\u0308'), 'Ü');
    expect(de.jokerLetter('SS'), isNull);
    const es = KelimeIslemOptions(language: DatabaseLanguage.es);
    expect(es.jokerLetter('n\u0303'), 'Ñ');
    expect(es.jokerLetter('i\u0301'), 'Í');
  });

  test('one package per language and report timings after installation', () {
    expect(downloads, hasLength(4));
    expect(downloads.toSet(), {
      for (final language in DatabaseLanguage.values)
        '${language.name}_bir_kelime_bir_islem',
    });
    // ignore: avoid_print
    print(
        'rack timings ${_timings(productionSamples)}; six solutions ${_timings(solutionSamples)}');
  });
}

int _missing(String word, List<String> tiles) {
  final remaining = [...tiles];
  return word
      .split('')
      .where((character) => !remaining.remove(character))
      .length;
}

String _timings(List<int> timings) {
  timings.sort();
  return 'n=${timings.length} p50=${timings[timings.length ~/ 2]}us '
      'p95=${timings[(timings.length * .95).ceil() - 1]}us';
}

class _RecordedSource implements DatabasePackageSource {
  _RecordedSource(this.release, this.downloads);
  final LocalDatabaseReleaseSource release;
  final List<String> downloads;

  @override
  Stream<List<int>> open(DatabasePackage package) {
    downloads.add(package.id);
    return release.open(package);
  }
}
