import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:isim_sehir_hayvan/database/database_downloader.dart';
import 'package:isim_sehir_hayvan/database/database_manager.dart';
import 'package:isim_sehir_hayvan/database/database_update_service.dart';
import 'package:isim_sehir_hayvan/son_harf/son_harf_dictionary.dart';
import 'package:isim_sehir_hayvan/son_harf/son_harf_engine.dart';
import 'package:path/path.dart' as p;
import 'package:sqflite_common_ffi/sqflite_ffi.dart';

import '../tool/database/local_database_release_source.dart';

void main() {
  final release = LocalDatabaseReleaseSource('database_release/v8.8.0');
  final downloads = <String>[];
  late DatabaseManager manager;

  setUpAll(() async {
    sqfliteFfiInit();
    final temp = await Directory.systemTemp.createTemp('son-harf-v95-');
    final root = await temp.resolveSymbolicLinks();
    if (p.dirname(root) == await Directory.systemTemp.resolveSymbolicLinks() &&
        p.basename(root).startsWith('son-harf-v95-')) {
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

  test('one selected language loads only its own word-chain package', () async {
    final game = await SonHarfDictionary.open(
        manager, const SonHarfOptions(language: DatabaseLanguage.es));
    expect(await game.opening(), isNotEmpty);
    expect(downloads, ['es_kelime_zinciri']);
  });

  for (final language in DatabaseLanguage.values) {
    group(language.name, () {
      final starts = <String>{};
      final ends = <String>{};
      final quota = <DatabaseDifficulty, int>{};

      setUpAll(() async {
        final options = SonHarfOptions(language: language);
        await manager.withDatabase(DatabaseGame.sonHarf, language, (db) async {
          final counts = await db.rawQuery('''
            SELECT difficulty, COUNT(*) AS count FROM answer_pool GROUP BY difficulty
          ''');
          final letters = await db.rawQuery('''
            SELECT DISTINCT first_letter AS letter, 'first' AS side FROM answer_pool
            UNION ALL
            SELECT DISTINCT last_letter AS letter, 'last' AS side FROM answer_pool
          ''');
          for (final row in letters) {
            final letter = row['letter']! as String;
            if (row['side'] == 'first') {
              starts.add(options.display(letter));
            } else {
              ends.add(options.nextLetter(letter));
            }
          }
          final keys = options.keyboard.expand((row) => row).toSet();
          expect(keys.containsAll(starts.union(ends)), isTrue);
          final total =
              counts.fold(0, (sum, row) => sum + (row['count']! as int));
          print(
              '${language.name} answers=$total, human dead ends=${_list(ends.difference(starts))}');
        });
      });

      for (final difficulty in SonHarfOptions.difficulties) {
        test(
            '${difficulty.name} opening, chain, bot pool, scoring and blocked letters',
            () async {
          final options =
              SonHarfOptions(language: language, difficulty: difficulty);
          final game = await SonHarfDictionary.open(manager, options);
          final opening = await game.opening();
          expect(opening.length, inInclusiveRange(4, 7));
          final first = options.nextLetter(opening);
          final bot = (await game.botAnswer(first, [opening]))!;
          expect(await game.validate(bot, first, [opening]), isNull);
          expect(await game.validate(bot, first, [opening, options.key(bot)]),
              contains(language.text('daha önce', 'already', 'schon', 'Ya se')));
          expect(await game.validate('AA', 'A', []),
              contains(language.text('En az 3', 'at least 3', 'mindestens 3', 'al menos 3')));
          expect(
              await game.validate('ABC', 'Z', []),
              contains(language.text('ile başlamalı', 'must start', 'beginnen', 'debe empezar')));
          expect(await game.validate('${first}???', first, []),
              contains(language.text('bulunamadı', 'not in the dictionary', 'Wörterbuch', 'diccionario')));
          expect(SonHarfEngine.puanHesapla(bot, 12), bot.length * 15 + 60);

          late List<String> allStartingHere;
          late Set<String> botStarts;
          late Set<String> botEnds;
          await manager.withDatabase(DatabaseGame.sonHarf, language,
              (db) async {
            expect(await db.rawQuery('''
              SELECT word FROM question_pool WHERE difficulty = ? AND word IN (?, ?)
            ''', [difficulty.code, options.key(opening), options.key(bot)]),
                hasLength(2));
            final rows = await db.rawQuery('''
              SELECT word FROM question_pool WHERE first_letter = ? AND difficulty = ?
            ''', [options.key(first), difficulty.code]);
            allStartingHere =
                rows.map((row) => row['word']! as String).toList();
            final plan = await db.rawQuery('''
              EXPLAIN QUERY PLAN SELECT word FROM question_pool
              WHERE first_letter = ? AND difficulty = ? AND length BETWEEN 3 AND 15
              ORDER BY RANDOM()
            ''', [options.key(first), difficulty.code]);
            expect(plan.map((row) => row['detail']).join(' '),
                contains('idx_chain_first'));
            final letters = await db.rawQuery('''
              SELECT first_letter, last_letter, COUNT(*) AS count FROM question_pool
              WHERE difficulty = ? GROUP BY first_letter, last_letter
            ''', [difficulty.code]);
            quota[difficulty] =
                letters.fold(0, (sum, row) => sum + (row['count']! as int));
            botStarts = {
              for (final r in letters)
                options.display(r['first_letter']! as String)
            };
            botEnds = {
              for (final r in letters)
                options.nextLetter(r['last_letter']! as String)
            };
          }, requiredRevision: game.config.revision);
          expect(await game.botAnswer(first, allStartingHere), isNull);
          final dead = ends.difference(botStarts);
          for (final letter in dead) {
            expect(await game.botAnswer(letter, []), isNull);
          }
          print(
              '${language.name} level=${difficulty.code} questions=${quota[difficulty]}, '
              'bot dead ends=${_list(dead)}, bot can end on human dead ends=${_list(botEnds.difference(starts))}');
        });
      }

      test('players can use answer-only entries and bots cannot use them',
          () async {
        final game = await SonHarfDictionary.open(
            manager, SonHarfOptions(language: language));
        final row = await manager.withDatabase(
            DatabaseGame.sonHarf, language, (db) => db.rawQuery('''
            SELECT word, first_letter FROM answer_pool WHERE difficulty = 0 LIMIT 1
          '''));
        final options = game.options;
        final word = options.display(row.single['word']! as String);
        final first = options.display(row.single['first_letter']! as String);
        expect(await game.validate(word, first, []), isNull);
        expect(await game.botAnswer(first, []), isNot(word));
      });
    });
  }

  test('case and chain rules preserve distinct letters', () {
    const tr = SonHarfOptions();
    const de = SonHarfOptions(language: DatabaseLanguage.de);
    const es = SonHarfOptions(language: DatabaseLanguage.es);
    expect(tr.nextLetter('ÇIĞ'), 'G');
    expect(tr.nextLetter('sarı'), 'I');
    expect(tr.nextLetter('kedi'), 'İ');
    expect(tr.key('Iİ'), 'ıi');
    expect(de.display('süß'), 'SÜẞ');
    expect(de.nextLetter('süß'), 'ẞ');
    expect(de.nextLetter('ö'), 'Ö');
    expect(es.nextLetter('CAÑÓ'), 'Ó');
    expect(es.nextLetter('ñ'), 'Ñ');
    expect(es.nextLetter('á'), isNot(es.nextLetter('a')));
  });

  test('each language downloaded once', () {
    expect(downloads.toSet(), {
      for (final language in DatabaseLanguage.values)
        '${language.name}_kelime_zinciri'
    });
    expect(downloads, hasLength(4));
  });
}

String _list(Set<String> letters) =>
    letters.isEmpty ? '—' : (letters.toList()..sort()).join(', ');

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
