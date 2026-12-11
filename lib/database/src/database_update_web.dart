import 'dart:convert';
import 'dart:js_interop';
import 'dart:typed_data';

import 'package:sqflite/sqflite.dart';
import 'package:sqflite_common_ffi_web/sqflite_ffi_web.dart';
import 'package:web/web.dart' as browser;

import '../database_downloader.dart';
import '../database_manifest.dart';
import '../database_validator.dart';
import 'database_installation.dart';

/// Installs immutable SQLite images into the sqflite worker's IndexedDB VFS.
/// A separate catalog publishes a revision only after all checks succeed.
class DatabaseUpdateService {
  DatabaseUpdateService({
    required String rootPath,
    required DatabaseFactory factory,
    required DatabasePackageSource source,
  })  : _rootPath = rootPath,
        _factory = factory,
        _source = source;

  static DatabaseUpdateService web({required DatabasePackageSource source}) =>
      DatabaseUpdateService(
        rootPath: '/game_data_packages_v1',
        factory: databaseFactoryFfiWeb,
        source: source,
      );

  static Future<DatabaseUpdateService> mobile(
          {required DatabasePackageSource source}) async =>
      throw UnsupportedError('The mobile SQLite package store requires native');

  static const _validator = DatabaseValidator();
  final String _rootPath;
  final DatabaseFactory _factory;
  final DatabasePackageSource _source;
  final _checked = <String>{};

  String _path(DatabasePackage package) => '$_rootPath/${package.id}-'
      '${package.version}-${package.schemaVersion}-${package.databaseSha256}.db';

  Future<T> _withCatalog<T>(Future<T> Function(Database) action) async {
    late T result;
    Object? error;
    StackTrace? stack;
    // Keep independent tabs from installing/removing a revision while it is
    // in use, including browsers that run SQLite in a dedicated worker.
    await browser.window.navigator.locks
        .request(
          'sqlite:$_rootPath',
          ((browser.Lock? _) => (() async {
                try {
                  final catalog = await _factory.openDatabase(
                    '$_rootPath/catalog.db',
                    options: OpenDatabaseOptions(
                      version: 1,
                      singleInstance: false,
                      onCreate: (db, _) async {
                        await db.execute(
                            'CREATE TABLE manifest (id INTEGER PRIMARY KEY, json TEXT NOT NULL)');
                        await db.execute('CREATE TABLE packages ('
                            'path TEXT PRIMARY KEY, package_id TEXT NOT NULL, receipt TEXT NOT NULL)');
                      },
                    ),
                  );
                  try {
                    result = await action(catalog);
                  } finally {
                    await catalog.close();
                  }
                } catch (failure, trace) {
                  error = failure;
                  stack = trace;
                }
                return null as JSAny?;
              })()
                  .toJS).toJS,
        )
        .toDart;
    final failure = error;
    if (failure != null) Error.throwWithStackTrace(failure, stack!);
    return result;
  }

  Future<DatabaseManifest> resolveManifest(DatabaseManifest? supplied) =>
      _withCatalog((catalog) async {
        if (supplied != null) {
          _validator.checkSchemaVersion(supplied.schemaVersion);
          await catalog.insert('manifest', {'id': 1, 'json': supplied.jsonText},
              conflictAlgorithm: ConflictAlgorithm.replace);
          return supplied;
        }
        final rows = await catalog.query('manifest', where: 'id = 1');
        if (rows.isEmpty)
          throw const FormatException('No cached game manifest');
        final manifest = DatabaseManifest.parse(rows.single['json']! as String);
        _validator.checkSchemaVersion(manifest.schemaVersion);
        return manifest;
      });

  Future<InstalledGameDatabase?> findInstalled(DatabasePackage target,
          {DatabaseRevision? requiredRevision}) =>
      _withCatalog((catalog) => _find(catalog, target, requiredRevision));

  Future<InstalledGameDatabase> ensurePackage(DatabasePackage target,
          {DatabaseRevision? requiredRevision,
          DatabaseProgressCallback? onProgress}) =>
      _withCatalog(
          (catalog) => _ensure(catalog, target, requiredRevision, onProgress));

  Future<InstalledGameDatabase> updatePackage(DatabasePackage target,
          {DatabaseProgressCallback? onProgress}) =>
      _withCatalog((catalog) async {
        final current = await _find(catalog, target, null);
        if (current != null &&
            compareDatabaseVersions(current.package.version, target.version) >=
                0) {
          return current;
        }
        return _install(catalog, target, onProgress);
      });

  Future<T> withDatabase<T>(
          DatabasePackage target, Future<T> Function(Database) query,
          {DatabaseRevision? requiredRevision,
          DatabaseProgressCallback? onProgress}) =>
      _withCatalog((catalog) async {
        final installed =
            await _ensure(catalog, target, requiredRevision, onProgress);
        final db = await _factory.openDatabase(installed.path,
            options:
                OpenDatabaseOptions(readOnly: true, singleInstance: false));
        try {
          return await query(db);
        } finally {
          await db.close();
        }
      });

  Future<bool> removePackage(DatabasePackage target) =>
      _withCatalog((catalog) async {
        final rows = await _receipts(catalog, target);
        for (final row in rows) {
          final path = row['path']! as String;
          await _factory.deleteDatabase(path);
          _checked.remove(path);
          await catalog
              .delete('packages', where: 'path = ?', whereArgs: [path]);
        }
        return rows.isNotEmpty;
      });

  Future<List<Map<String, Object?>>> _receipts(
          Database catalog, DatabasePackage target) =>
      catalog
          .query('packages', where: 'package_id = ?', whereArgs: [target.id]);

  Future<InstalledGameDatabase?> _find(Database catalog, DatabasePackage target,
      DatabaseRevision? revision) async {
    if (revision != null && revision.packageId != target.id) {
      throw ArgumentError.value(
          revision, 'requiredRevision', 'Wrong game or language');
    }
    final candidates = <InstalledGameDatabase>[];
    for (final row in await _receipts(catalog, target)) {
      try {
        final info = DatabasePackage.fromJson(
            jsonDecode(row['receipt']! as String) as Map<String, dynamic>);
        final path = _path(info);
        if (info.id != target.id ||
            row['path'] != path ||
            (revision != null && info.revision != revision) ||
            (revision == null &&
                info.version == target.version &&
                info.revision != target.revision)) {
          continue;
        }
        _validator.checkSchemaVersion(info.schemaVersion);
        candidates.add(InstalledGameDatabase(info, path));
      } on FormatException {
        continue;
      }
    }
    candidates.sort((a, b) =>
        compareDatabaseVersions(b.package.version, a.package.version));
    for (final candidate in candidates) {
      try {
        if (!await _factory.databaseExists(candidate.path)) continue;
        if (_checked.contains(candidate.path)) return candidate;
        final bytes = await _factory.readDatabaseBytes(candidate.path);
        await _verifyBytes(bytes, candidate.package);
        await _validator.verifySqlite(
            _factory, candidate.path, candidate.package);
        _checked.add(candidate.path);
        return candidate;
      } on FormatException {
        continue;
      } on DatabaseException {
        continue;
      }
    }
    return null;
  }

  Future<InstalledGameDatabase> _ensure(
      Database catalog,
      DatabasePackage target,
      DatabaseRevision? revision,
      DatabaseProgressCallback? progress) async {
    final existing = await _find(catalog, target, revision);
    if (existing != null) return existing;
    if (revision != null && revision != target.revision) {
      throw StateError('The requested match database revision is unavailable');
    }
    return _install(catalog, target, progress);
  }

  Future<InstalledGameDatabase> _install(Database catalog,
      DatabasePackage package, DatabaseProgressCallback? progress) async {
    _validator.checkSchemaVersion(package.schemaVersion);
    void report(int received) => progress?.call(
        DatabaseDownloadProgress(package.id, received, package.downloadBytes));
    report(0);
    final archive =
        await _readSized(_source.open(package), package.downloadBytes, report);
    await _validator.verifySha256(Stream.value(archive), package.downloadSha256,
        label: '${package.id} GZIP');
    final bytes = await _readSized(_gunzip(archive), package.storageBytes);
    await _verifyBytes(bytes, package);

    final path = _path(package);
    await catalog.delete('packages', where: 'path = ?', whereArgs: [path]);
    _checked.remove(path);
    try {
      await _factory.writeDatabaseBytes(path, bytes);
      await _validator.verifySqlite(_factory, path, package);
      await catalog.insert('packages', {
        'path': path,
        'package_id': package.id,
        'receipt': jsonEncode(package.toJson()),
      });
    } catch (_) {
      await _factory.deleteDatabase(path);
      rethrow;
    }
    _checked.add(path);
    return InstalledGameDatabase(package, path);
  }

  static Future<void> _verifyBytes(Uint8List bytes, DatabasePackage package) {
    if (bytes.length != package.storageBytes) {
      throw FormatException('SQLite file length mismatch: ${package.id}');
    }
    return _validator.verifySha256(Stream.value(bytes), package.databaseSha256,
        label: '${package.id} SQLite');
  }

  static Future<Uint8List> _readSized(Stream<List<int>> input, int expected,
      [void Function(int)? onProgress]) async {
    final bytes = BytesBuilder(copy: false);
    await for (final chunk in input) {
      if (bytes.length + chunk.length > expected) {
        throw const FormatException('Package exceeds declared size');
      }
      bytes.add(chunk);
      onProgress?.call(bytes.length);
    }
    if (bytes.length != expected)
      throw const FormatException('Incomplete package');
    return bytes.takeBytes();
  }

  static Stream<Uint8List> _gunzip(Uint8List archive) async* {
    final gzip = browser.DecompressionStream('gzip');
    final stream = browser.Blob([archive.toJS].toJS).stream().pipeThrough(
        browser.ReadableWritablePair(
            readable: gzip.readable, writable: gzip.writable));
    final reader = stream.getReader() as browser.ReadableStreamDefaultReader;
    var done = false;
    try {
      while (!done) {
        final result = await reader.read().toDart;
        done = result.done;
        if (!done) yield (result.value as JSUint8Array).toDart;
      }
    } finally {
      if (!done) await reader.cancel().toDart;
      reader.releaseLock();
    }
  }
}
