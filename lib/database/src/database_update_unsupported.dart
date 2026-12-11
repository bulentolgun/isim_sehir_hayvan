import 'package:sqflite/sqflite.dart';

import '../database_downloader.dart';
import '../database_manifest.dart';
import 'database_installation.dart';

class DatabaseUpdateService {
  DatabaseUpdateService({
    required String rootPath,
    required DatabaseFactory factory,
    required DatabasePackageSource source,
  }) {
    _unsupported();
  }

  static Never _unsupported() => throw UnsupportedError(
      'The native SQLite package store is unavailable on this platform');

  static Future<DatabaseUpdateService> mobile(
          {required DatabasePackageSource source}) async =>
      _unsupported();

  static DatabaseUpdateService web({required DatabasePackageSource source}) =>
      _unsupported();

  Future<InstalledGameDatabase?> findInstalled(DatabasePackage target,
          {DatabaseRevision? requiredRevision}) async =>
      _unsupported();

  Future<DatabaseManifest> resolveManifest(DatabaseManifest? supplied) async =>
      _unsupported();

  Future<InstalledGameDatabase> ensurePackage(DatabasePackage target,
          {DatabaseRevision? requiredRevision,
          DatabaseProgressCallback? onProgress}) async =>
      _unsupported();

  Future<InstalledGameDatabase> updatePackage(DatabasePackage target,
          {DatabaseProgressCallback? onProgress}) async =>
      _unsupported();

  Future<T> withDatabase<T>(
          DatabasePackage target, Future<T> Function(Database) query,
          {DatabaseRevision? requiredRevision,
          DatabaseProgressCallback? onProgress}) async =>
      _unsupported();

  Future<bool> removePackage(DatabasePackage target) async => _unsupported();
}
