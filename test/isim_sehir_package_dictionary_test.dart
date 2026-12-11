import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:isim_sehir_hayvan/database/database_manager.dart';
import 'package:isim_sehir_hayvan/database/database_update_service.dart';
import 'package:isim_sehir_hayvan/services/isim_sehir_package_dictionary.dart';
import 'package:sqflite_common_ffi/sqflite_ffi.dart';

import '../tool/database/local_database_release_source.dart';

void main() {
  final release = LocalDatabaseReleaseSource('database_release/v8.8.0');
  late Directory temporary;
  late DatabaseManager manager;

  setUpAll(() async {
    sqfliteFfiInit();
    temporary = await Directory.systemTemp.createTemp('isim-sehir-dict-test-');
    final manifest = await release.loadManifest();
    manager = DatabaseManager(
      manifest: manifest,
      updates: DatabaseUpdateService(
        rootPath: temporary.path,
        factory: databaseFactoryFfi,
        source: release,
      ),
    );
  });

  tearDownAll(() async {
    if (await temporary.exists()) {
      await temporary.delete(recursive: true);
    }
  });

  test('expands İsim, Hayvan, Bitki and Eşya from bundled TR package', () async {
    // New words from tr/isim_sehir.db.gz that were not in game_data.sql:
    expect(
      await IsimSehirPackageDictionary.accepts(
        categoryId: 1,
        word: 'Abdülbaki',
        language: DatabaseLanguage.tr,
        manager: manager,
      ),
      isTrue,
    );
    expect(
      await IsimSehirPackageDictionary.accepts(
        categoryId: 3,
        word: 'Abant Alabalığı',
        language: DatabaseLanguage.tr,
        manager: manager,
      ),
      isTrue,
    );
    // Space-insensitive matching against multi-word entries:
    expect(
      await IsimSehirPackageDictionary.accepts(
        categoryId: 3,
        word: 'abantalabalığı',
        language: DatabaseLanguage.tr,
        manager: manager,
      ),
      isTrue,
    );
    expect(
      await IsimSehirPackageDictionary.accepts(
        categoryId: 4,
        word: 'Afrika menekşesi',
        language: DatabaseLanguage.tr,
        manager: manager,
      ),
      isTrue,
    );
    expect(
      await IsimSehirPackageDictionary.accepts(
        categoryId: 5,
        word: 'Ampermetre',
        language: DatabaseLanguage.tr,
        manager: manager,
      ),
      isTrue,
    );
    // Alias table lookup:
    expect(
      await IsimSehirPackageDictionary.accepts(
        categoryId: 5,
        word: 'Web kamerası',
        language: DatabaseLanguage.tr,
        manager: manager,
      ),
      isTrue,
    );
    // Non-existent word is rejected:
    expect(
      await IsimSehirPackageDictionary.accepts(
        categoryId: 5,
        word: 'zzzzolmayanesya',
        language: DatabaseLanguage.tr,
        manager: manager,
      ),
      isFalse,
    );
  });

  test('never expands Şehir (2) or Ülke (6) in any language', () async {
    expect(IsimSehirPackageDictionary.supportsCategory(2), isFalse);
    expect(IsimSehirPackageDictionary.supportsCategory(6), isFalse);

    expect(
      await IsimSehirPackageDictionary.accepts(
        categoryId: 2,
        word: 'Ankara',
        language: DatabaseLanguage.tr,
        manager: manager,
      ),
      isFalse,
    );
    expect(
      await IsimSehirPackageDictionary.accepts(
        categoryId: 6,
        word: 'Türkiye',
        language: DatabaseLanguage.tr,
        manager: manager,
      ),
      isFalse,
    );
    expect(
      await IsimSehirPackageDictionary.accepts(
        categoryId: 2,
        word: 'London',
        language: DatabaseLanguage.en,
        manager: manager,
      ),
      isFalse,
    );
    expect(
      await IsimSehirPackageDictionary.accepts(
        categoryId: 6,
        word: 'Germany',
        language: DatabaseLanguage.en,
        manager: manager,
      ),
      isFalse,
    );
  });

  test('acceptsBatch evaluates mixed categories in one query and skips 2 and 6',
      () async {
    final matched = await IsimSehirPackageDictionary.acceptsBatch(
      queries: const [
        (categoryId: 1, word: 'Abdülbaki'),
        (categoryId: 2, word: 'Ankara'),
        (categoryId: 3, word: 'afgan tazısı'),
        (categoryId: 4, word: 'Acı badem'),
        (categoryId: 5, word: 'Anakart'),
        (categoryId: 6, word: 'Türkiye'),
        (categoryId: 5, word: 'olmayan_esya_xyz'),
      ],
      language: DatabaseLanguage.tr,
      manager: manager,
    );

    expect(matched, {
      (1, 'abdülbaki'),
      (3, 'afgan tazısı'),
      (4, 'acı badem'),
      (5, 'anakart'),
    });
  });

  test('assets/game_data.sql loads with zero SQL errors and keeps TR city/country counts',
      () async {
    final sql = await File('assets/game_data.sql').readAsString();
    final db = await databaseFactoryFfi.openDatabase(inMemoryDatabasePath);
    addTearDown(db.close);

    await db.execute('''
      CREATE TABLE words (
        id INTEGER PRIMARY KEY AUTOINCREMENT,
        category_id INTEGER NOT NULL,
        first_letter TEXT NOT NULL,
        word_value TEXT NOT NULL,
        lang TEXT DEFAULT 'tr'
      )
    ''');

    for (final raw in sql.split(';')) {
      final stmt = raw.trim();
      if (stmt.isNotEmpty) {
        await db.execute(stmt);
      }
    }

    // Previously dropped due to missing semicolon after 'prenses':
    final prenses = await db.query(
      'words',
      where: "category_id = 1 AND lang = 'tr' AND word_value IN ('prenses', 'pullu')",
    );
    expect(prenses, hasLength(2));

    // Newly added TR bot words:
    final denizAnasi = await db.query(
      'words',
      where: "category_id = 3 AND lang = 'tr' AND word_value = 'deniz anası'",
    );
    expect(denizAnasi, isNotEmpty);

    // TR Şehir (81) and TR Ülke (194 unique) stay unchanged:
    final cityRows = await db.query(
      'words',
      columns: ['word_value'],
      where: "lang = 'tr' AND category_id = 2",
    );
    final countryRows = await db.query(
      'words',
      columns: ['word_value'],
      where: "lang = 'tr' AND category_id = 6",
    );
    final uniqueCities = cityRows
        .map((row) => IsimSehirPackageDictionary.normalize(
              row['word_value']! as String,
              DatabaseLanguage.tr,
            ))
        .toSet();
    final uniqueCountries = countryRows
        .map((row) => IsimSehirPackageDictionary.normalize(
              row['word_value']! as String,
              DatabaseLanguage.tr,
            ))
        .toSet();
    expect(uniqueCities, hasLength(81));
    expect(uniqueCountries, hasLength(194));
  });
}
