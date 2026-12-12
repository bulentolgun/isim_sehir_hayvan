import 'package:flutter_test/flutter_test.dart';
import 'package:isim_sehir_hayvan/database/database_manifest.dart';
import 'package:isim_sehir_hayvan/services/isim_sehir_words.dart';

void main() {
  group('IsimSehirWords rejected word sanitization & doc IDs', () {
    test('filters out empty, 1-char, numeric, and symbol garbage', () {
      expect(IsimSehirWords.sanitizeRejectedWord(''), isNull);
      expect(IsimSehirWords.sanitizeRejectedWord('A'), isNull);
      expect(IsimSehirWords.sanitizeRejectedWord('12345'), isNull);
      expect(IsimSehirWords.sanitizeRejectedWord('elma!@#'), isNull);
      expect(IsimSehirWords.sanitizeRejectedWord('a' * 41), isNull);

      expect(IsimSehirWords.sanitizeRejectedWord('  Karpuz  '), 'Karpuz');
      expect(
        IsimSehirWords.sanitizeRejectedWord('  Yeni   Zelanda '),
        'Yeni Zelanda',
      );
      expect(
        IsimSehirWords.sanitizeRejectedWord('İstanbul’da'),
        "İstanbul'da",
      );
    });

    test('produces deterministic doc IDs per language, category, and Turkish case',
        () {
      final id1 = IsimSehirWords.rejectedWordDocId(
        DatabaseLanguage.tr,
        1,
        'İbrahim',
      );
      final id2 = IsimSehirWords.rejectedWordDocId(
        DatabaseLanguage.tr,
        1,
        'ibrahim',
      );
      expect(id1, isNotNull);
      expect(id1, equals(id2));
      expect(id1, startsWith('tr_1_'));

      // Invalid categories rejected
      expect(
        IsimSehirWords.rejectedWordDocId(DatabaseLanguage.tr, 0, 'Ali'),
        isNull,
      );
      expect(
        IsimSehirWords.rejectedWordDocId(DatabaseLanguage.tr, 7, 'Ali'),
        isNull,
      );
    });

    test('catalog immediately accepts approved words case-insensitively', () {
      final catalog = IsimSehirWordCatalog(DatabaseLanguage.tr, [
        {'category': 4, 'word': 'İğde', 'count': 3},
        {'category': 1, 'word': 'Alparslan', 'count': 5},
      ]);

      expect(catalog.accepts(4, 'iğde'), isTrue);
      expect(catalog.accepts(4, 'İĞDE'), isTrue);
      expect(catalog.accepts(1, 'alparslan'), isTrue);
      expect(catalog.accepts(2, 'alparslan'), isFalse);
    });

    test('recordRejectedWords is a safe no-op without Firebase', () async {
      await IsimSehirWords.recordRejectedWords(
        language: DatabaseLanguage.tr,
        letter: 'K',
        rejected: const [(categoryId: 4, word: 'Karpuz')],
      );
    });
  });
}
