import 'package:flutter/foundation.dart' show debugPrint;

import '../database/database_manager.dart';
import '../database/database_runtime.dart';
import '../wordle/wordle_options.dart' show WordleSpelling;

/// Expands İsim Şehir validation with the bundled `isim_sehir.db.gz` packages
/// for the non-geographic categories (İsim, Hayvan, Bitki, Eşya) while leaving
/// Şehir (2) and Ülke (6) counts untouched.
class IsimSehirPackageDictionary {
  static const expandedCategories = <int>{1, 3, 4, 5};
  static final _spaces = RegExp(r'\s+');

  static bool supportsCategory(int categoryId) =>
      expandedCategories.contains(categoryId);

  static String normalize(String word, DatabaseLanguage language) =>
      WordleSpelling.key(word, language).replaceAll(_spaces, ' ');

  static Future<bool> accepts({
    required int categoryId,
    required String word,
    required DatabaseLanguage language,
    DatabaseManager? manager,
  }) async {
    if (!supportsCategory(categoryId)) return false;
    final key = normalize(word, language);
    if (key.isEmpty) return false;
    final matched = await acceptsBatch(
      queries: [(categoryId: categoryId, word: word)],
      language: language,
      manager: manager,
    );
    return matched.contains((categoryId, key));
  }

  static Future<Set<(int, String)>> acceptsBatch({
    required Iterable<({int categoryId, String word})> queries,
    required DatabaseLanguage language,
    DatabaseManager? manager,
  }) async {
    final pending = <(int, String)>{};
    for (final query in queries) {
      if (!supportsCategory(query.categoryId)) continue;
      final key = normalize(query.word, language);
      if (key.isNotEmpty) {
        pending.add((query.categoryId, key));
      }
    }
    if (pending.isEmpty) return const {};

    final DatabaseManager resolvedManager;
    if (manager != null) {
      resolvedManager = manager;
    } else {
      if (!GameDatabaseRuntime.usesPackages) return const {};
      try {
        resolvedManager = await GameDatabaseRuntime.open();
      } catch (error) {
        debugPrint('İsim Şehir paket yöneticisi açılamadı: $error');
        return const {};
      }
    }

    try {
      return await resolvedManager.withDatabase(
        DatabaseGame.isimSehir,
        language,
        (db) async {
          final matched = <(int, String)>{};
          final sqlLang = language.sqliteCode;

          for (final entry in pending) {
            final (categoryId, normalized) = entry;
            final categoryCode =
                DatabaseAnswerCategory.fromLegacyId(categoryId).sqliteCode;

            final exact = await db.rawQuery(
              'SELECT 1 FROM player_answers '
              'WHERE language = ? AND category = ? AND normalized_name = ? '
              'LIMIT 1',
              [sqlLang, categoryCode, normalized],
            );
            if (exact.isNotEmpty) {
              matched.add(entry);
              continue;
            }

            final alias = await db.rawQuery(
              'SELECT 1 FROM answer_aliases '
              'WHERE language = ? AND category = ? AND normalized_alias = ? '
              'LIMIT 1',
              [sqlLang, categoryCode, normalized],
            );
            if (alias.isNotEmpty) {
              matched.add(entry);
              continue;
            }

            final compact = normalized.replaceAll(' ', '');
            final letter = _letterBucket(normalized, language);
            final spaceInsensitive = await db.rawQuery(
              "SELECT 1 FROM player_answers "
              "WHERE language = ? AND category = ? AND letter = ? "
              "AND REPLACE(normalized_name, ' ', '') = ? "
              "LIMIT 1",
              [sqlLang, categoryCode, letter, compact],
            );
            if (spaceInsensitive.isNotEmpty) {
              matched.add(entry);
            }
          }

          return matched;
        },
      );
    } catch (error) {
      debugPrint('İsim Şehir paket sorgu hatası: $error');
      return const {};
    }
  }

  static String _letterBucket(String normalized, DatabaseLanguage language) {
    final first = normalized[0];
    return switch (language) {
      DatabaseLanguage.tr => switch (first) {
          'i' || 'î' => 'İ',
          'ı' => 'I',
          'â' => 'A',
          'û' => 'U',
          _ => WordleSpelling.display(first, language),
        },
      DatabaseLanguage.de => switch (first) {
          'ä' => 'A',
          'ö' => 'O',
          'ü' => 'U',
          _ => first.toUpperCase(),
        },
      DatabaseLanguage.es => switch (first) {
          'á' => 'A',
          'é' => 'E',
          'í' => 'I',
          'ó' => 'O',
          'ú' || 'ü' => 'U',
          'ñ' => 'Ñ',
          _ => first.toUpperCase(),
        },
      DatabaseLanguage.en => first.toUpperCase(),
    };
  }
}
