import 'package:sqflite/sqflite.dart';

import 'database_downloader.dart';
import 'database_manifest.dart';
import 'database_update_service.dart';

export 'database_downloader.dart'
    show DatabaseProgressCallback, DatabaseDownloadProgress;
export 'database_manifest.dart';
export 'database_update_service.dart' show InstalledGameDatabase;

class DatabaseManager {
  DatabaseManager(
      {required this.manifest, required DatabaseUpdateService updates})
      : _updates = updates;

  static Future<DatabaseManager> mobile(
          {DatabaseManifest? manifest,
          required DatabasePackageSource source}) async =>
      open(
          manifest: manifest,
          updates: await DatabaseUpdateService.mobile(source: source));

  static Future<DatabaseManager> web(
          {DatabaseManifest? manifest,
          required DatabasePackageSource source}) =>
      open(
          manifest: manifest,
          updates: DatabaseUpdateService.web(source: source));

  /// Passing a manifest caches it for subsequent offline launches.
  static Future<DatabaseManager> open(
          {DatabaseManifest? manifest,
          required DatabaseUpdateService updates}) async =>
      DatabaseManager(
        manifest: await updates.resolveManifest(manifest),
        updates: updates,
      );

  final DatabaseManifest manifest;
  final DatabaseUpdateService _updates;

  DatabasePackage packageFor(DatabaseGame game, DatabaseLanguage language) =>
      manifest.packageFor(game, language);

  Future<InstalledGameDatabase?> findInstalled(
          DatabaseGame game, DatabaseLanguage language,
          {DatabaseRevision? requiredRevision}) =>
      _updates.findInstalled(packageFor(game, language),
          requiredRevision: requiredRevision);

  /// Uses a compatible installed release offline, or installs the selected one.
  Future<InstalledGameDatabase> ensurePackage(
          DatabaseGame game, DatabaseLanguage language,
          {DatabaseRevision? requiredRevision,
          DatabaseProgressCallback? onProgress}) =>
      _updates.ensurePackage(packageFor(game, language),
          requiredRevision: requiredRevision, onProgress: onProgress);

  /// Checks for the manifest's release explicitly so gameplay can start offline.
  Future<InstalledGameDatabase> updatePackage(
          DatabaseGame game, DatabaseLanguage language,
          {DatabaseProgressCallback? onProgress}) =>
      _updates.updatePackage(packageFor(game, language),
          onProgress: onProgress);

  /// Keeps the package installed and open read-only until the query completes.
  Future<T> withDatabase<T>(DatabaseGame game, DatabaseLanguage language,
          Future<T> Function(Database) query,
          {DatabaseRevision? requiredRevision,
          DatabaseProgressCallback? onProgress}) =>
      _updates.withDatabase(packageFor(game, language), query,
          requiredRevision: requiredRevision, onProgress: onProgress);

  Future<bool> removePackage(DatabaseGame game, DatabaseLanguage language) =>
      _updates.removePackage(packageFor(game, language));
}
