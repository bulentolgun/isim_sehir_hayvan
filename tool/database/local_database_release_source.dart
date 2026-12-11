import 'dart:io';

import 'package:isim_sehir_hayvan/database/database_downloader.dart';
import 'package:isim_sehir_hayvan/database/database_manifest.dart';
import 'package:path/path.dart' as p;

/// Reads an unpacked development release outside the Flutter asset bundle.
class LocalDatabaseReleaseSource implements DatabasePackageSource {
  LocalDatabaseReleaseSource(String directory)
      : _directory = p.absolute(directory);

  final String _directory;

  Future<DatabaseManifest> loadManifest() async => DatabaseManifest.parse(
      await File(p.join(_directory, 'manifest.json')).readAsString());

  @override
  Stream<List<int>> open(DatabasePackage package) => File(p.join(
          _directory, package.language.name, '${package.kind.code}.db.gz'))
      .openRead();
}
