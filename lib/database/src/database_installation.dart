import '../database_manifest.dart';

class InstalledGameDatabase {
  const InstalledGameDatabase(this.package, this.path);

  final DatabasePackage package;
  final String path;
}
