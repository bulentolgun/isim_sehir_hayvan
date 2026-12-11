import 'dart:async';
import 'dart:convert';

import 'package:flutter/foundation.dart';
import 'package:http/http.dart' as http;

import 'database_manifest.dart';

abstract interface class DatabasePackageSource {
  Stream<List<int>> open(DatabasePackage package);
}

class DatabaseDownloadProgress {
  const DatabaseDownloadProgress(
      this.packageId, this.receivedBytes, this.totalBytes);

  final String packageId;
  final int receivedBytes;
  final int totalBytes;

  double get percentage => receivedBytes * 100 / totalBytes;
}

typedef DatabaseProgressCallback = void Function(DatabaseDownloadProgress);

class DatabaseDownloader implements DatabasePackageSource {
  DatabaseDownloader({
    required http.Client client,
    required this.trustedOrigin,
    this.mirrorOrigin,
  }) : _client = client {
    if (trustedOrigin.scheme != 'https' ||
        trustedOrigin.host.isEmpty ||
        trustedOrigin.userInfo.isNotEmpty) {
      throw ArgumentError.value(
          trustedOrigin, 'trustedOrigin', 'HTTPS required');
    }
    final mirror = mirrorOrigin;
    if (mirror != null &&
        (mirror.host.isEmpty ||
            mirror.userInfo.isNotEmpty ||
            (mirror.scheme != 'https' &&
                !(mirror.scheme == 'http' &&
                    const {'localhost', '127.0.0.1', '::1'}
                        .contains(mirror.host))))) {
      throw ArgumentError.value(
          mirror, 'mirrorOrigin', 'HTTPS or loopback required');
    }
  }

  static const _timeout = Duration(seconds: 30);
  static const _maxManifestBytes = 1024 * 1024;

  final http.Client _client;
  final Uri trustedOrigin;
  final Uri? mirrorOrigin;

  @override
  Stream<List<int>> open(DatabasePackage package) {
    _checkOrigin(package.url, trustedOrigin);
    return _read(mirrorOrigin?.replace(path: package.url.path) ?? package.url);
  }

  Future<DatabaseManifest> fetchManifest(Uri uri) async {
    var received = 0;
    final text = _read(uri).map((chunk) {
      received += chunk.length;
      if (received > _maxManifestBytes) {
        throw const FormatException('Database manifest is too large');
      }
      return chunk;
    });
    final manifest =
        DatabaseManifest.parse(await utf8.decoder.bind(text).join());
    _checkOrigin(manifest.baseUrl, trustedOrigin);
    return manifest;
  }

  static void _checkOrigin(Uri uri, Uri origin) {
    if (uri.origin != origin.origin || uri.userInfo.isNotEmpty) {
      throw ArgumentError.value(uri, 'uri', 'Untrusted database origin');
    }
  }

  Stream<List<int>> _read(Uri uri) async* {
    _checkOrigin(uri, mirrorOrigin ?? trustedOrigin);
    final request = http.Request('GET', uri)..followRedirects = false;
    // Browsers control Accept-Encoding. Hosting serves .gz as an archive.
    if (!kIsWeb) request.headers['Accept-Encoding'] = 'identity';
    final response = await _client.send(request).timeout(_timeout);
    if (response.statusCode != 200) {
      await response.stream.listen(null).cancel();
      throw http.ClientException(
          'Database download returned HTTP ${response.statusCode}', uri);
    }
    yield* response.stream.timeout(_timeout);
  }
}
