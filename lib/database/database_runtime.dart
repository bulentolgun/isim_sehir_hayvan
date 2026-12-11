import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart' show rootBundle;
import 'package:http/http.dart' as http;

import 'database_downloader.dart';
import 'database_manager.dart';

/// Opens the package manager shared by the word games.
class GameDatabaseRuntime {
  static const productionManifestUrl =
      'https://isimsehiroyunu.com/game_data/v8.8.0/manifest.json';
  static const _manifestUrl = String.fromEnvironment(
    'GAME_DATABASE_MANIFEST_URL',
    defaultValue: String.fromEnvironment('WORDLE_MANIFEST_URL'),
  );
  static final _client = http.Client();
  static Future<DatabaseManager>? _manager;
  static Future<DatabaseManager>? _refresh;
  static Future<DatabaseManager> Function()? _developmentManager;

  static bool get usesPackages =>
      kIsWeb ||
      _developmentManager != null ||
      defaultTargetPlatform == TargetPlatform.android ||
      defaultTargetPlatform == TargetPlatform.iOS;

  static void useDevelopmentManager(Future<DatabaseManager> Function() open) {
    if (!kDebugMode || kIsWeb) {
      throw UnsupportedError(
          'The local file release requires native debug mode');
    }
    _developmentManager = open;
    _manager = null;
    _refresh = null;
  }

  static Future<DatabaseManager> open() => _manager ??= _openCached();

  static Future<DatabaseManager> refresh() => _refresh ??= _reload();

  static Future<DatabaseManager> _openCached() async {
    try {
      return await _load();
    } catch (_) {
      _manager = null;
      rethrow;
    }
  }

  static Future<DatabaseManager> _reload() async {
    try {
      final manager = await _load(refresh: true);
      _manager = Future.value(manager);
      return manager;
    } finally {
      _refresh = null;
    }
  }

  static Future<DatabaseManager> _load({bool refresh = false}) async {
    final development = _developmentManager;
    if (development != null) return development();

    Future<DatabaseManager> openStore(DatabasePackageSource source,
        [DatabaseManifest? manifest]) {
      return kIsWeb
          ? DatabaseManager.web(source: source, manifest: manifest)
          : DatabaseManager.mobile(source: source, manifest: manifest);
    }

    if (_manifestUrl.isEmpty) {
      final manifest = DatabaseManifest.parse(
        await rootBundle
            .loadString('${_BundledPackages.directory}/manifest.json'),
      );
      return openStore(const _BundledPackages(), manifest);
    }

    final canonical = Uri.parse(productionManifestUrl);
    final configured = Uri.parse(_manifestUrl);
    final sameOrigin =
        kIsWeb && !configured.hasScheme && !configured.hasAuthority;
    final uri = sameOrigin
        ? Uri.base.resolve(_manifestUrl.isEmpty ? canonical.path : _manifestUrl)
        : configured;
    final downloader = DatabaseDownloader(
      client: _client,
      trustedOrigin: Uri.parse(sameOrigin ? canonical.origin : uri.origin),
      mirrorOrigin: sameOrigin ? Uri.parse(Uri.base.origin) : null,
    );
    if (!refresh) {
      try {
        final cached = await openStore(downloader);
        // A new versioned endpoint must not silently select an older manifest.
        final versioned =
            RegExp(r'/v\d+\.\d+\.\d+/manifest\.json$').hasMatch(uri.path);
        final cachedPath =
            cached.manifest.baseUrl.path.replaceFirst(RegExp(r'/$'), '');
        if (cached.manifest.baseUrl.origin == downloader.trustedOrigin.origin &&
            (!versioned || '$cachedPath/manifest.json' == uri.path)) {
          return cached;
        }
      } on Exception {
        // A clean install has no cached manifest.
      }
    }
    return openStore(downloader, await downloader.fetchManifest(uri));
  }
}

class _BundledPackages implements DatabasePackageSource {
  const _BundledPackages();

  static const directory = 'database_release/v8.8.0';

  @override
  Stream<List<int>> open(DatabasePackage package) async* {
    final data = await rootBundle.load(
      '$directory/${package.language.name}/${package.kind.code}.db.gz',
    );
    yield data.buffer.asUint8List(data.offsetInBytes, data.lengthInBytes);
  }
}
