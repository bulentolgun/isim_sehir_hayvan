import 'package:crypto/crypto.dart';
import 'package:sqflite/sqflite.dart';

import 'database_manifest.dart';

class DatabaseValidator {
  const DatabaseValidator();

  static const supportedSchemaVersion = '8.7.5';

  void checkSchemaVersion(String version) {
    if (version != supportedSchemaVersion) {
      throw FormatException('Unsupported SQLite schema $version');
    }
  }

  Future<void> verifySha256(
    Stream<List<int>> bytes,
    String expected, {
    required String label,
  }) async {
    final actual = await sha256.bind(bytes).single;
    if (actual.toString() != expected) {
      throw FormatException('SHA-256 mismatch: $label');
    }
  }

  Future<void> verifySqlite(
    DatabaseFactory factory,
    String path,
    DatabasePackage package,
  ) async {
    checkSchemaVersion(package.schemaVersion);
    final db = await factory.openDatabase(path,
        options: OpenDatabaseOptions(readOnly: true, singleInstance: false));
    try {
      final integrity = await db.rawQuery('PRAGMA integrity_check');
      if (integrity.length != 1 || integrity.single.values.single != 'ok') {
        throw FormatException('SQLite integrity check failed: ${package.id}');
      }
      await _verifySchema(db, package.kind);
      final metadata = {
        for (final row in await db.query('metadata', columns: ['key', 'value']))
          row['key']: row['value'],
      };
      // This release stores its schema version in metadata, not user_version.
      if (metadata['version'] != package.schemaVersion ||
          metadata['language'] != package.language.sqliteCode ||
          metadata['game'] != package.kind.code ||
          DatabaseDifficulty.values.any(
              (item) => metadata['difficulty_${item.code}'] != item.name)) {
        throw FormatException('SQLite metadata does not match ${package.id}');
      }
    } finally {
      await db.close();
    }
  }

  Future<void> _verifySchema(Database db, DatabasePackageKind kind) async {
    final types = {
      for (final row in await db.rawQuery(
          "SELECT name, type FROM sqlite_master WHERE type IN ('table', 'view')"))
        row['name']: row['type'],
    };
    final commonWords = [
      'word',
      'length',
      'difficulty',
      'is_question',
      if (kind == DatabasePackageKind.sonHarf) ...[
        'first_letter',
        'last_letter'
      ],
      if (kind == DatabasePackageKind.kelimeIslem) 'letter_signature',
    ];
    final schema = <String, (String, List<String>)>{
      'metadata': ('table', ['key', 'value']),
      if (kind == DatabasePackageKind.isimSehir)
        ..._isimSehirSchema
      else ...{
        'words': ('table', commonWords),
        'question_pool': ('view', commonWords),
        'answer_pool': ('view', commonWords),
        if (kind == DatabasePackageKind.puzzle)
          'definitions': (
            'table',
            ['id', 'word', 'display_word', 'pos', 'definition']
          ),
      },
    };
    for (final entry in schema.entries) {
      final (type, expectedColumns) = entry.value;
      if (types[entry.key] != type) {
        throw FormatException('Missing SQLite $type ${entry.key}');
      }
      final columns = await db.rawQuery('PRAGMA table_info(${entry.key})');
      final names = columns.map((row) => row['name']).toSet();
      if (!names.containsAll(expectedColumns)) {
        throw FormatException('SQLite columns do not match ${entry.key}');
      }
    }
  }

  static const _isimSehirSchema = <String, (String, List<String>)>{
    'player_answers': (
      'table',
      ['language', 'category', 'name', 'normalized_name', 'letter']
    ),
    'bot_answers': (
      'table',
      [
        'language',
        'category',
        'normalized_name',
        'difficulty',
        'weight',
        'source'
      ]
    ),
    'bot_selection': (
      'view',
      [
        'language',
        'category',
        'name',
        'normalized_name',
        'letter',
        'difficulty',
        'weight',
        'source'
      ]
    ),
    'answer_aliases': (
      'table',
      [
        'language',
        'category',
        'alias',
        'normalized_alias',
        'canonical_key',
        'letter'
      ]
    ),
    'letter_rules': (
      'table',
      ['language', 'categories', 'profile', 'minimum_answers', 'letters_json']
    ),
    'bot_profiles': (
      'table',
      [
        'profile',
        'easy_weight',
        'medium_weight',
        'hard_weight',
        'answer_probability',
        'min_delay',
        'max_delay'
      ]
    ),
    'languages': ('table', ['code', 'alphabet']),
    'categories': ('table', ['code', 'sort_order']),
  };
}
