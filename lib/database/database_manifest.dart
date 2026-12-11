import 'dart:convert';

enum DatabaseLanguage {
  tr('turkish'),
  en('english'),
  de('german'),
  es('spanish');

  const DatabaseLanguage(this.sqliteCode);
  final String sqliteCode;

  static DatabaseLanguage fromCode(String code) =>
      values.asNameMap()[code] ?? DatabaseLanguage.tr;

  String get label => switch (this) {
        tr => 'Türkçe',
        en => 'English',
        de => 'Deutsch',
        es => 'Español',
      };

  String text(String turkish, String english, String german, String spanish) =>
      switch (this) {
        tr => turkish,
        en => english,
        de => german,
        es => spanish,
      };
}

enum DatabaseGame {
  isimSehir('isim_sehir'),
  wordle('wordle'),
  adamAsmaca('adam_asmaca'),
  harfAl('harf_ac'),
  sonHarf('kelime_zinciri'),
  kelimeIslem('bir_kelime_bir_islem');

  const DatabaseGame(this.manifestKey);
  final String manifestKey;
}

enum DatabasePackageKind {
  isimSehir('isim_sehir'),
  wordle('wordle'),
  puzzle('puzzle'),
  sonHarf('kelime_zinciri'),
  kelimeIslem('bir_kelime_bir_islem');

  const DatabasePackageKind(this.code);
  final String code;
}

enum DatabaseDifficulty {
  review(0),
  easy(1),
  medium(2),
  hard(3);

  const DatabaseDifficulty(this.code);
  final int code;

  String label(DatabaseLanguage language) => switch (this) {
        review => language.text(
            'İncelemede', 'Under review', 'In Prüfung', 'En revisión'),
        easy => language.text('Kolay', 'Easy', 'Leicht', 'Fácil'),
        medium => language.text('Orta', 'Medium', 'Mittel', 'Media'),
        hard => language.text('Zor', 'Hard', 'Schwer', 'Difícil'),
      };
}

enum DatabaseAnswerCategory {
  person('name'),
  city('city'),
  animal('animal'),
  plant('plant'),
  object('object'),
  country('country');

  const DatabaseAnswerCategory(this.sqliteCode);
  final String sqliteCode;

  static DatabaseAnswerCategory fromLegacyId(int id) => switch (id) {
        1 => person,
        2 => city,
        3 => animal,
        4 => plant,
        5 => object,
        6 => country,
        _ => throw ArgumentError.value(id, 'id', 'Unknown game category'),
      };
}

typedef DatabaseRevision = ({
  String packageId,
  String version,
  String schemaVersion,
  String databaseSha256,
});

class DatabasePackage {
  DatabasePackage._({
    required this.language,
    required this.kind,
    required this.version,
    required this.schemaVersion,
    required this.file,
    required this.url,
    required this.downloadBytes,
    required this.storageBytes,
    required this.downloadSha256,
    required this.databaseSha256,
  });

  final DatabaseLanguage language;
  final DatabasePackageKind kind;
  final String version;
  final String schemaVersion;
  final String file;
  final Uri url;
  final int downloadBytes;
  final int storageBytes;
  final String downloadSha256;
  final String databaseSha256;

  String get id => '${language.name}_${kind.code}';
  DatabaseRevision get revision => (
        packageId: id,
        version: version,
        schemaVersion: schemaVersion,
        databaseSha256: databaseSha256,
      );

  factory DatabasePackage.fromJson(Map<String, dynamic> json) {
    final language = _lookup(DatabaseLanguage.values, (x) => x.name,
        _string(json, 'language'), 'language');
    final kind = _lookup(DatabasePackageKind.values, (x) => x.code,
        _string(json, 'game'), 'game');
    final file = '${language.name}/${kind.code}.db.gz';
    if (json['id'] != '${language.name}_${kind.code}' ||
        json['file'] != file ||
        json['compression'] != 'gzip') {
      throw const FormatException(
          'Invalid database package identity or format');
    }
    return DatabasePackage._(
      language: language,
      kind: kind,
      version: _version(json, 'version'),
      schemaVersion: _version(json, 'schema_version'),
      file: file,
      url: _httpsUri(_string(json, 'url')),
      downloadBytes: _positiveInt(json, 'download_bytes'),
      storageBytes: _positiveInt(json, 'storage_bytes'),
      downloadSha256: _sha256(json, 'download_sha256'),
      databaseSha256: _sha256(json, 'database_sha256'),
    );
  }

  Map<String, Object> toJson() => {
        'id': id,
        'language': language.name,
        'game': kind.code,
        'version': version,
        'schema_version': schemaVersion,
        'file': file,
        'url': url.toString(),
        'compression': 'gzip',
        'download_bytes': downloadBytes,
        'storage_bytes': storageBytes,
        'download_sha256': downloadSha256,
        'database_sha256': databaseSha256,
      };
}

class DatabaseManifest {
  DatabaseManifest._(this.jsonText, this.version, this.schemaVersion,
      this.status, this.baseUrl, this.gamePackageMapping, this.packages);

  final String jsonText;
  final String version;
  final String schemaVersion;
  final String status;
  final Uri baseUrl;
  final Map<DatabaseGame, DatabasePackageKind> gamePackageMapping;
  final Map<String, DatabasePackage> packages;

  factory DatabaseManifest.parse(String content) {
    final json = _object(jsonDecode(content), 'manifest');
    final version = _version(json, 'version');
    final schema = _version(json, 'schema_version');
    final status = _string(json, 'status');
    final base = _httpsUri(_string(json, 'base_url'));
    if (json['database_format'] != 'sqlite' ||
        json['download_format'] != 'gzip' ||
        json['download_policy'] != 'on_demand') {
      throw const FormatException('Unsupported database release format');
    }

    final rawMapping =
        _object(json['game_package_mapping'], 'game_package_mapping');
    final mapping = {
      for (final game in DatabaseGame.values)
        game: _lookup(DatabasePackageKind.values, (kind) => kind.code,
            _string(rawMapping, game.manifestKey), game.manifestKey),
    };
    if (mapping[DatabaseGame.adamAsmaca] != DatabasePackageKind.puzzle ||
        mapping[DatabaseGame.harfAl] != DatabasePackageKind.puzzle) {
      throw const FormatException('Both puzzle games must share their package');
    }

    final rawPackages = _object(json['packages'], 'packages');
    final packageBase =
        base.path.endsWith('/') ? base : base.replace(path: '${base.path}/');
    final packages = <String, DatabasePackage>{};
    for (final entry in rawPackages.entries) {
      final package = DatabasePackage.fromJson(_object(entry.value, entry.key));
      if (package.id != entry.key ||
          package.version != version ||
          package.schemaVersion != schema ||
          package.url != packageBase.resolve(package.file)) {
        throw FormatException(
            'Package ${entry.key} conflicts with its manifest');
      }
      packages[entry.key] = package;
    }

    final declaredLanguages = json['supported_languages'];
    final languages = _object(json['languages'], 'languages');
    if (declaredLanguages is! List ||
        !_sameMembers(declaredLanguages,
            DatabaseLanguage.values.map((x) => x.name).toSet())) {
      throw const FormatException('Invalid supported_languages');
    }
    final kinds = mapping.values.toSet();
    for (final language in DatabaseLanguage.values) {
      final declaration = _object(languages[language.name], language.name);
      final ids = {for (final kind in kinds) '${language.name}_${kind.code}'};
      final listed = declaration['packages'];
      if (declaration['name'] != language.sqliteCode ||
          listed is! List ||
          !_sameMembers(listed, ids) ||
          !ids.every(packages.containsKey)) {
        throw FormatException('Invalid package list for ${language.name}');
      }
    }
    if (packages.length != kinds.length * DatabaseLanguage.values.length) {
      throw const FormatException('Unexpected database packages');
    }
    return DatabaseManifest._(content, version, schema, status, base,
        Map.unmodifiable(mapping), Map.unmodifiable(packages));
  }

  DatabasePackage packageFor(DatabaseGame game, DatabaseLanguage language) =>
      packages['${language.name}_${gamePackageMapping[game]!.code}']!;
}

int compareDatabaseVersions(String left, String right) {
  final a = left.split('.').map(int.parse).toList();
  final b = right.split('.').map(int.parse).toList();
  for (var i = 0; i < 3; i++) {
    final order = a[i].compareTo(b[i]);
    if (order != 0) return order;
  }
  return 0;
}

bool _sameMembers(List<dynamic> values, Set<String> expected) =>
    values.length == expected.length && values.toSet().containsAll(expected);

Map<String, dynamic> _object(Object? value, String key) {
  if (value is Map<String, dynamic>) return value;
  throw FormatException('Invalid object: $key');
}

String _string(Map<String, dynamic> json, String key) {
  final value = json[key];
  if (value is String && value.isNotEmpty) return value;
  throw FormatException('Invalid string: $key');
}

int _positiveInt(Map<String, dynamic> json, String key) {
  final value = json[key];
  if (value is int && value > 0) return value;
  throw FormatException('Invalid byte count: $key');
}

final _versionPattern = RegExp(r'^(0|[1-9]\d{0,8})(\.(0|[1-9]\d{0,8})){2}$');
String _version(Map<String, dynamic> json, String key) {
  final value = _string(json, key);
  if (_versionPattern.hasMatch(value)) return value;
  throw FormatException('Invalid version: $key');
}

final _shaPattern = RegExp(r'^[0-9a-fA-F]{64}$');
String _sha256(Map<String, dynamic> json, String key) {
  final value = _string(json, key);
  if (_shaPattern.hasMatch(value)) return value.toLowerCase();
  throw FormatException('Invalid SHA-256: $key');
}

Uri _httpsUri(String value) {
  final url = Uri.tryParse(value);
  if (url == null ||
      url.scheme != 'https' ||
      url.host.isEmpty ||
      url.userInfo.isNotEmpty ||
      url.hasQuery ||
      url.hasFragment) {
    throw const FormatException('Expected a direct HTTPS package URL');
  }
  return url;
}

T _lookup<T>(
    Iterable<T> values, String Function(T) key, String value, String field) {
  for (final item in values) {
    if (key(item) == value) return item;
  }
  throw FormatException('Unknown $field: $value');
}
