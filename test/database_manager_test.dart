import 'dart:async';
import 'dart:convert';
import 'dart:io';

import 'package:crypto/crypto.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:isim_sehir_hayvan/database/database_downloader.dart';
import 'package:isim_sehir_hayvan/database/database_manager.dart';
import 'package:isim_sehir_hayvan/database/database_update_service.dart';
import 'package:isim_sehir_hayvan/database/database_validator.dart';
import 'package:path/path.dart' as p;
import 'package:sqflite_common_ffi/sqflite_ffi.dart';

import '../tool/database/local_database_release_source.dart';

void main() {
  final release = LocalDatabaseReleaseSource('database_release/v8.8.0');
  late Directory temporary;
  late DatabaseManifest manifest;
  late String manifestJson;

  setUpAll(() async {
    sqfliteFfiInit();
    manifest = await release.loadManifest();
    manifestJson =
        await File('database_release/v8.8.0/manifest.json').readAsString();
  });

  setUp(() async {
    temporary = await Directory.systemTemp.createTemp('game-data-test-');
    addTearDown(() => temporary.delete(recursive: true));
  });

  DatabaseUpdateService storage(DatabasePackageSource source) =>
      DatabaseUpdateService(
        rootPath: temporary.path,
        factory: databaseFactoryFfi,
        source: source,
      );

  DatabaseManager manager(DatabasePackageSource source) =>
      DatabaseManager(manifest: manifest, updates: storage(source));

  test('parses the manifest and maps the game language independently', () {
    expect(manifest.version, '8.8.0');
    expect(manifest.schemaVersion, '8.7.5');
    expect(manifest.packages, hasLength(20));
    for (final language in DatabaseLanguage.values) {
      expect(manifest.packageFor(DatabaseGame.adamAsmaca, language),
          same(manifest.packageFor(DatabaseGame.harfAl, language)));
      expect(manifest.packageFor(DatabaseGame.wordle, language).id,
          '${language.name}_wordle');
    }
    expect(DatabaseAnswerCategory.fromLegacyId(1).sqliteCode, 'name');
    expect(DatabaseAnswerCategory.fromLegacyId(5).sqliteCode, 'object');
    expect(() => DatabaseAnswerCategory.fromLegacyId(0), throwsArgumentError);
    expect(DatabaseDifficulty.values.map((d) => (d.code, d.name)),
        [(0, 'review'), (1, 'easy'), (2, 'medium'), (3, 'hard')]);
    expect(compareDatabaseVersions('8.10.0', '8.9.9'), isPositive);
  });

  test('rejects missing mappings, bad digests and non-release package paths',
      () {
    for (final bad in <String, Object>{
      'file': '../tr/wordle.db.gz',
      'download_sha256': 'not-a-sha',
      'schema_version': '9.0.0',
      'url': 'https://example.com/tr/wordle.db.gz',
    }.entries) {
      final json = jsonDecode(manifestJson) as Map<String, dynamic>;
      json['packages']['tr_wordle'][bad.key] = bad.value;
      expect(
          () => DatabaseManifest.parse(jsonEncode(json)), throwsFormatException,
          reason: bad.key);
    }
    final json = jsonDecode(manifestJson) as Map<String, dynamic>;
    json['game_package_mapping'].remove('harf_ac');
    expect(
        () => DatabaseManifest.parse(jsonEncode(json)), throwsFormatException);
  });

  test('HTTP source loads the trusted manifest and rejects a redirect',
      () async {
    final origin = Uri.parse('https://isimsehiroyunu.com');
    final client = MockClient((request) async =>
        request.url.path.endsWith('manifest.json')
            ? http.Response(manifestJson, 200)
            : http.Response('', 302,
                headers: {'location': 'https://example.com/wordle.db.gz'}));
    addTearDown(client.close);
    final downloader =
        DatabaseDownloader(client: client, trustedOrigin: origin);
    final fetched =
        await downloader.fetchManifest(origin.resolve('/manifest.json'));
    expect(fetched.packages.length, manifest.packages.length);
    await expectLater(
        downloader.open(fetched.packages['es_wordle']!).drain<void>(),
        throwsA(isA<http.ClientException>()));
    await expectLater(
        downloader
            .fetchManifest(Uri.parse('https://example.com/manifest.json')),
        throwsArgumentError);
  });

  test('checks SHA-256 across input chunks', () async {
    const digest =
        'ba7816bf8f01cfea414140de5dae2223b00361a396177a9cb410ff61f20015ad';
    const validator = DatabaseValidator();
    await validator.verifySha256(
        Stream.fromIterable([utf8.encode('a'), utf8.encode('bc')]), digest,
        label: 'test');
    await expectLater(
        validator.verifySha256(Stream.value(utf8.encode('abd')), digest,
            label: 'test'),
        throwsFormatException);
  });

  const games = {
    DatabaseGame.isimSehir: 'isim_sehir',
    DatabaseGame.wordle: 'wordle',
    DatabaseGame.adamAsmaca: 'puzzle',
    DatabaseGame.sonHarf: 'kelime_zinciri',
    DatabaseGame.kelimeIslem: 'bir_kelime_bir_islem',
  };

  for (final language in DatabaseLanguage.values) {
    for (final entry in games.entries) {
      test('${language.name}_${entry.value} installs and queries real SQLite',
          () async {
        final databases = manager(release);
        final game = entry.key;
        expect(await databases.findInstalled(game, language), isNull);
        await databases.withDatabase(game, language, (db) async {
          final metadata = await db
              .query('metadata', where: 'key = ?', whereArgs: ['language']);
          expect(metadata.single['value'], language.sqliteCode);
          if (game == DatabaseGame.isimSehir) {
            final categories =
                await db.query('categories', orderBy: 'sort_order');
            expect(categories.map((row) => row['code']),
                DatabaseAnswerCategory.values.map((c) => c.sqliteCode));
            final word = await db.query('player_answers',
                where: 'language = ? AND category = ?',
                whereArgs: [language.sqliteCode, 'animal'],
                limit: 1);
            expect(word.single['normalized_name'], isNotEmpty);
            expect(await db.query('bot_selection', limit: 1), isNotEmpty);
            if (language == DatabaseLanguage.tr) {
              for (final letter in ['I', 'İ']) {
                expect(
                    await db.query('player_answers',
                        where: 'letter = ?', whereArgs: [letter], limit: 1),
                    isNotEmpty);
              }
            }
          } else {
            final questions = await db.query('question_pool', limit: 1);
            expect(questions.single['difficulty'], inInclusiveRange(1, 3));
            final answer = await db.query('answer_pool',
                where: 'word = ?', whereArgs: [questions.single['word']]);
            expect(answer.single['word'], isNotEmpty);
            if (game == DatabaseGame.adamAsmaca) {
              expect(
                  await db.query('definitions',
                      where: 'definition IS NOT NULL', limit: 1),
                  isNotEmpty);
            }
            if (game == DatabaseGame.sonHarf) {
              final text = answer.single['word']! as String;
              expect(answer.single['first_letter'], text[0]);
              expect(answer.single['last_letter'], text[text.length - 1]);
            }
            if (game == DatabaseGame.kelimeIslem) {
              expect(answer.single['letter_signature'], isNotEmpty);
            }
            if (game == DatabaseGame.wordle) {
              expect(answer.single['length'], 5);
              final special = switch (language) {
                DatabaseLanguage.tr => ['i', 'ı'],
                DatabaseLanguage.de => ['ß', 'ä'],
                DatabaseLanguage.es => ['ñ', 'á'],
                DatabaseLanguage.en => <String>[],
              };
              for (final character in special) {
                expect(
                    await db.query('answer_pool',
                        where: 'instr(word, ?) > 0',
                        whereArgs: [character],
                        limit: 1),
                    isNotEmpty,
                    reason: '${language.name} $character');
              }
            }
          }
        });
        expect((await databases.findInstalled(game, language))?.package.id,
            '${language.name}_${entry.value}');
      });
    }
  }

  test(
      'coalesces shared puzzle installations across managers and reuses them offline',
      () async {
    final source = _TestSource(release.open);
    final progress = <double>[];
    final ad = await DatabaseManager.open(
        manifest: manifest, updates: storage(source));
    final harf = manager(source);
    final results = await Future.wait([
      ad.ensurePackage(DatabaseGame.adamAsmaca, DatabaseLanguage.es,
          onProgress: (event) => progress.add(event.percentage)),
      harf.ensurePackage(DatabaseGame.harfAl, DatabaseLanguage.es),
    ]);
    expect(source.opened, ['es_puzzle']);
    expect(results[0].path, results[1].path);
    expect(progress.first, 0);
    expect(progress.last, 100);
    expect(progress, orderedEquals([...progress]..sort()));
    final offlineSource =
        _TestSource((_) => Stream.error(StateError('offline')));
    final offline = await DatabaseManager.open(updates: storage(offlineSource));
    final cached = await offline.ensurePackage(
        DatabaseGame.harfAl, DatabaseLanguage.es,
        requiredRevision: results.first.package.revision);
    expect(cached.path, results.first.path);
    expect(offlineSource.opened, isEmpty);
    expect(
        await offline.findInstalled(DatabaseGame.wordle, DatabaseLanguage.es),
        isNull);
    expect(
        await offline.findInstalled(DatabaseGame.harfAl, DatabaseLanguage.tr),
        isNull);
  });

  test(
      'refuses a damaged GZIP and preserves the healthy previous SQLite release',
      () async {
    final original = manifest.packages['tr_wordle']!;
    final originalStore = storage(release);
    final installed = await originalStore.ensurePackage(original);
    final compressed =
        await release.open(original).expand((bytes) => bytes).toList();
    compressed[compressed.length ~/ 2] ^= 0x80;
    final update =
        DatabasePackage.fromJson({...original.toJson(), 'version': '8.8.1'});
    final corrupted = storage(_TestSource((_) => Stream.value(compressed)));

    await expectLater(
        corrupted.updatePackage(update),
        throwsA(isA<FormatException>()
            .having((e) => e.message, 'message', contains('GZIP'))));
    expect((await corrupted.ensurePackage(update)).path, installed.path);
    expect(await File(installed.path).exists(), isTrue);
    expect(
        await Directory(p.join(temporary.path, original.id)).list().length, 1);
    await expectLater(
        corrupted.ensurePackage(update, requiredRevision: update.revision),
        throwsFormatException);
  });

  test('rejects invalid GZIP, wrong SQLite digest and unsupported schema',
      () async {
    final original = manifest.packages['tr_wordle']!;
    const invalid = [1, 2, 3, 4, 5];
    final badGzip = DatabasePackage.fromJson({
      ...original.toJson(),
      'download_bytes': invalid.length,
      'download_sha256': sha256.convert(invalid).toString()
    });
    final corrupt = storage(_TestSource((_) => Stream.value(invalid)));
    await expectLater(corrupt.ensurePackage(badGzip), throwsFormatException);

    final wrongSqliteHash = DatabasePackage.fromJson(
        {...original.toJson(), 'database_sha256': 'a' * 64});
    await expectLater(
        storage(release).ensurePackage(wrongSqliteHash),
        throwsA(isA<FormatException>()
            .having((e) => e.message, 'message', contains('SQLite'))));

    final incompatible = DatabasePackage.fromJson(
        {...original.toJson(), 'schema_version': '9.0.0'});
    final source = _TestSource(release.open);
    await expectLater(
        storage(source).ensurePackage(incompatible), throwsFormatException);
    expect(source.opened, isEmpty);
  });

  test('rejects a self-consistent archive with an unexpected SQLite schema',
      () async {
    final original = manifest.packages['tr_wordle']!;
    final fixture = p.join(temporary.path, 'fixture.sqlite');
    final db = await databaseFactoryFfi.openDatabase(fixture);
    await db.execute('CREATE TABLE metadata (key TEXT, value TEXT)');
    await db.close();
    final bytes = await File(fixture).readAsBytes();
    final zipped = gzip.encode(bytes);
    final wrongSchema = DatabasePackage.fromJson({
      ...original.toJson(),
      'download_bytes': zipped.length,
      'storage_bytes': bytes.length,
      'download_sha256': sha256.convert(zipped).toString(),
      'database_sha256': sha256.convert(bytes).toString(),
    });
    final service = storage(_TestSource((_) => Stream.value(zipped)));
    await expectLater(
        service.ensurePackage(wrongSchema),
        throwsA(isA<FormatException>().having((e) => e.message, 'message',
            contains('Missing SQLite table words'))));
    expect(await service.findInstalled(wrongSchema), isNull);
  });

  test('a successful update keeps exact prior revisions available for matches',
      () async {
    final previous = manifest.packages['tr_wordle']!;
    final newer =
        DatabasePackage.fromJson({...previous.toJson(), 'version': '8.8.1'});
    final service = storage(release);
    final oldInstall = await service.ensurePackage(previous);
    final newInstall = await service.updatePackage(newer);
    expect(newInstall.package.revision, newer.revision);
    expect(newInstall.path, isNot(oldInstall.path));
    expect((await service.ensurePackage(newer)).path, newInstall.path);
    expect(
        (await service.ensurePackage(newer,
                requiredRevision: previous.revision))
            .path,
        oldInstall.path);
    expect((await service.updatePackage(previous)).path, newInstall.path);
  });

  test('removal waits for an active read and leaves other packages available',
      () async {
    final databases = manager(release);
    await databases.ensurePackage(DatabaseGame.wordle, DatabaseLanguage.es);
    final ready = Completer<void>();
    final releaseRead = Completer<void>();
    final reading = databases
        .withDatabase(DatabaseGame.wordle, DatabaseLanguage.tr, (db) async {
      ready.complete();
      await releaseRead.future;
      return await db.query('answer_pool', limit: 1);
    });
    await Future.any([ready.future, reading]);
    var removed = false;
    final removal = databases
        .removePackage(DatabaseGame.wordle, DatabaseLanguage.tr)
        .then((value) => removed = value);
    expect(removed, isFalse);
    releaseRead.complete();
    expect(await reading, isNotEmpty);
    expect(await removal, isTrue);
    expect(
        await databases.findInstalled(DatabaseGame.wordle, DatabaseLanguage.tr),
        isNull);
    expect(
        await databases.findInstalled(DatabaseGame.wordle, DatabaseLanguage.es),
        isNotNull);
  });
}

class _TestSource implements DatabasePackageSource {
  _TestSource(this._open);

  final Stream<List<int>> Function(DatabasePackage) _open;
  final opened = <String>[];

  @override
  Stream<List<int>> open(DatabasePackage package) {
    opened.add(package.id);
    return _open(package);
  }
}
