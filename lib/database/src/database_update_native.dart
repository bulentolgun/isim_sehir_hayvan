import 'dart:async';
import 'dart:convert';
import 'dart:io';

import 'package:flutter/services.dart' show ServicesBinding;
import 'package:path/path.dart' as p;
import 'package:sqflite/sqflite.dart';

import '../database_downloader.dart';
import '../database_manifest.dart';
import '../database_validator.dart';
import 'database_installation.dart';

class DatabaseUpdateService {
  DatabaseUpdateService({
    required String rootPath,
    required DatabaseFactory factory,
    required DatabasePackageSource source,
  })  : _rootPath = p.canonicalize(rootPath),
        _factory = factory,
        _source = source;

  static Future<DatabaseUpdateService> mobile(
      {required DatabasePackageSource source}) async {
    if (!Platform.isAndroid && !Platform.isIOS) {
      throw UnsupportedError(
          'The mobile database store requires Android or iOS');
    }
    // Dart file locks are process-wide on mobile, so all app callers share
    // the same isolate's queue as well as the filesystem lock.
    if (ServicesBinding.rootIsolateToken == null) {
      throw StateError('Create the mobile database store on the app isolate');
    }
    final factory = databaseFactory;
    return DatabaseUpdateService(
      rootPath: p.join(await factory.getDatabasesPath(), 'game_data'),
      factory: factory,
      source: source,
    );
  }

  static DatabaseUpdateService web({required DatabasePackageSource source}) =>
      throw UnsupportedError('The browser SQLite package store requires web');

  static const _validator = DatabaseValidator();
  static const _receiptName = 'package.json';
  static const _databaseName = 'data.sqlite';
  static final _operations = <String, Future<void>>{};

  final String _rootPath;
  final DatabaseFactory _factory;
  final DatabasePackageSource _source;
  final _checked = <String, (DatabaseRevision, int, DateTime, DateTime)>{};

  Future<DatabaseManifest> resolveManifest(DatabaseManifest? supplied) =>
      _exclusive('manifest', () async {
        final cache = File(p.join(_rootPath, 'manifest.json'));
        if (supplied == null) {
          final cached = DatabaseManifest.parse(await cache.readAsString());
          _validator.checkSchemaVersion(cached.schemaVersion);
          return cached;
        }
        _validator.checkSchemaVersion(supplied.schemaVersion);
        final staging = await Directory(_rootPath).createTemp('.manifest-');
        try {
          final file = File(p.join(staging.path, 'manifest.json'));
          await file.writeAsString(supplied.jsonText, flush: true);
          await file.rename(cache.path);
        } finally {
          await staging.delete(recursive: true);
        }
        return supplied;
      });

  Future<InstalledGameDatabase?> findInstalled(DatabasePackage target,
          {DatabaseRevision? requiredRevision}) =>
      _exclusive(target.id, () => _findInstalled(target, requiredRevision));

  Future<InstalledGameDatabase> ensurePackage(DatabasePackage target,
          {DatabaseRevision? requiredRevision,
          DatabaseProgressCallback? onProgress}) =>
      _exclusive(
          target.id, () => _ensure(target, requiredRevision, onProgress));

  Future<InstalledGameDatabase> updatePackage(DatabasePackage target,
          {DatabaseProgressCallback? onProgress}) =>
      _exclusive(target.id, () async {
        _validator.checkSchemaVersion(target.schemaVersion);
        final current = await _findInstalled(target, null);
        if (current != null &&
            compareDatabaseVersions(current.package.version, target.version) >=
                0) {
          return current;
        }
        return _install(target, onProgress);
      });

  Future<T> withDatabase<T>(
          DatabasePackage target, Future<T> Function(Database) query,
          {DatabaseRevision? requiredRevision,
          DatabaseProgressCallback? onProgress}) =>
      _exclusive(target.id, () async {
        final installed = await _ensure(target, requiredRevision, onProgress);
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
      _exclusive(target.id, () async {
        final folder = Directory(p.join(_rootPath, target.id));
        if (!await folder.exists()) return false;
        await folder.delete(recursive: true);
        _checked.removeWhere((path, _) => p.isWithin(folder.path, path));
        return true;
      });

  Future<T> _exclusive<T>(String id, Future<T> Function() action) async {
    final key = p.join(_rootPath, id);
    final previous = _operations[key] ?? Future<void>.value();
    final completion = Completer<void>();
    _operations[key] = completion.future;
    await previous;
    try {
      final lockDirectory = Directory(p.join(_rootPath, '.locks'));
      await lockDirectory.create(recursive: true);
      final lock = await File(p.join(lockDirectory.path, '$id.lock'))
          .open(mode: FileMode.append);
      try {
        await lock.lock(FileLock.blockingExclusive);
        return await action();
      } finally {
        await lock.close();
      }
    } finally {
      completion.complete();
      if (identical(_operations[key], completion.future)) {
        _operations.remove(key);
      }
    }
  }

  Future<InstalledGameDatabase> _ensure(
      DatabasePackage target,
      DatabaseRevision? requiredRevision,
      DatabaseProgressCallback? onProgress) async {
    final installed = await _findInstalled(target, requiredRevision);
    if (installed != null) return installed;
    if (requiredRevision != null && requiredRevision != target.revision) {
      throw StateError('The requested match database revision is unavailable');
    }
    return _install(target, onProgress);
  }

  Future<InstalledGameDatabase?> _findInstalled(
      DatabasePackage target, DatabaseRevision? requiredRevision) async {
    if (requiredRevision != null && requiredRevision.packageId != target.id) {
      throw ArgumentError.value(
          requiredRevision, 'requiredRevision', 'Wrong game or language');
    }
    final directory = Directory(p.join(_rootPath, target.id));
    if (!await directory.exists()) return null;

    final candidates = <InstalledGameDatabase>[];
    await for (final entity in directory.list(followLinks: false)) {
      if (entity is! Directory ||
          !p.basename(entity.path).startsWith('installed-')) {
        continue;
      }
      try {
        final json = jsonDecode(
            await File(p.join(entity.path, _receiptName)).readAsString());
        if (json is! Map<String, dynamic>) continue;
        final info = DatabasePackage.fromJson(json);
        if (info.id != target.id ||
            !p.basename(entity.path).startsWith(_directoryPrefix(info)) ||
            (requiredRevision != null && info.revision != requiredRevision) ||
            (requiredRevision == null &&
                info.version == target.version &&
                info.revision != target.revision)) {
          continue;
        }
        _validator.checkSchemaVersion(info.schemaVersion);
        candidates.add(
            InstalledGameDatabase(info, p.join(entity.path, _databaseName)));
      } on FormatException {
        continue;
      } on FileSystemException {
        continue;
      }
    }
    candidates.sort((a, b) =>
        compareDatabaseVersions(b.package.version, a.package.version));
    for (final candidate in candidates) {
      try {
        await _verifyInstalled(candidate);
        return candidate;
      } on FormatException {
        continue;
      } on FileSystemException {
        continue;
      } on DatabaseException {
        continue;
      }
    }
    return null;
  }

  Future<void> _verifyInstalled(InstalledGameDatabase installed) async {
    final file = File(installed.path);
    final stat = await file.stat();
    final package = installed.package;
    if (stat.type != FileSystemEntityType.file ||
        stat.size != package.storageBytes) {
      throw FormatException('SQLite file length mismatch: ${package.id}');
    }
    final state = (package.revision, stat.size, stat.modified, stat.changed);
    if (_checked[installed.path] == state) return;
    await _validator.verifySha256(file.openRead(), package.databaseSha256,
        label: '${package.id} SQLite');
    await _validator.verifySqlite(_factory, file.path, package);
    _checked[installed.path] = state;
  }

  Future<InstalledGameDatabase> _install(
      DatabasePackage package, DatabaseProgressCallback? onProgress) async {
    _validator.checkSchemaVersion(package.schemaVersion);
    final folder = Directory(p.join(_rootPath, package.id));
    await folder.create(recursive: true);
    final staging = await folder.createTemp('.install-');
    try {
      final archive = File(p.join(staging.path, 'package.gz'));
      final db = File(p.join(staging.path, _databaseName));
      void report(int bytes) => onProgress?.call(
          DatabaseDownloadProgress(package.id, bytes, package.downloadBytes));

      report(0);
      await _writeSized(
          _source.open(package), archive, package.downloadBytes, report);
      await _validator.verifySha256(archive.openRead(), package.downloadSha256,
          label: '${package.id} GZIP');
      await _writeSized(
          gzip.decoder.bind(archive.openRead()), db, package.storageBytes);
      await _validator.verifySha256(db.openRead(), package.databaseSha256,
          label: '${package.id} SQLite');
      await _validator.verifySqlite(_factory, db.path, package);

      await archive.delete();
      await File(p.join(staging.path, _receiptName))
          .writeAsString(jsonEncode(package.toJson()), flush: true);
      final suffix = p.basename(staging.path).substring('.install-'.length);
      final installed = await staging
          .rename(p.join(folder.path, '${_directoryPrefix(package)}$suffix'));
      return InstalledGameDatabase(
          package, p.join(installed.path, _databaseName));
    } finally {
      if (await staging.exists()) await staging.delete(recursive: true);
    }
  }

  static String _directoryPrefix(DatabasePackage package) =>
      'installed-${package.version}-${package.schemaVersion}-${package.databaseSha256}-';

  static Future<void> _writeSized(
      Stream<List<int>> input, File file, int expectedBytes,
      [void Function(int)? onProgress]) async {
    final writer = await file.open(mode: FileMode.write);
    try {
      var received = 0;
      await for (final bytes in input) {
        received += bytes.length;
        if (received > expectedBytes) {
          throw const FormatException('Package exceeds declared size');
        }
        await writer.writeFrom(bytes);
        onProgress?.call(received);
      }
      if (received != expectedBytes) {
        throw const FormatException('Incomplete package');
      }
      await writer.flush();
    } finally {
      await writer.close();
    }
  }
}
