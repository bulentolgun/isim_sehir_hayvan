
import 'dart:math';
import '../database_helper.dart';
import '../database/database_manifest.dart';
import '../wordle/wordle_options.dart' show WordleSpelling;

// ============================================================
// BÖLÜM 1: MODEL TANIMLAMASI
// ============================================================

class HangmanWord {
  final String word;
  final String? category;
  final String? clue;

  const HangmanWord(this.word, this.category, {this.clue});
}

// ================= BÖLÜM 1 SONU =================


// ============================================================
// BÖLÜM 2: KELİME SERVİSİ
// ============================================================

class HangmanWordService {

  // ----------------------------------------------------------
  // ALT BÖLÜM 2.1: KATEGORİ ADLARI
  // ----------------------------------------------------------

  static const Map<int, String> _turkishCategories = {
    2: 'Şehir',
    3: 'Hayvan',
    4: 'Bitki',
    5: 'Eşya',
    6: 'Ülke',
  };

  static const Map<int, String> _englishCategories = {
    2: 'City',
    3: 'Animal',
    4: 'Plant',
    5: 'Object',
    6: 'Country',
  };

  static const _germanCategories = {
    2: 'Stadt', 3: 'Tier', 4: 'Pflanze', 5: 'Gegenstand', 6: 'Land',
  };

  static const _spanishCategories = {
    2: 'Ciudad', 3: 'Animal', 4: 'Planta', 5: 'Objeto', 6: 'País',
  };

  // ----------------------------------------------------------
  // ALT BÖLÜM 2.2: TÜRKÇE BÜYÜK HARF DÖNÜŞÜMÜ
  // ----------------------------------------------------------

  static String _toTurkishUpper(String text) {
    return text
        .trim()
        .replaceAll('i', 'İ')
        .replaceAll('ı', 'I')
        .replaceAll('ş', 'Ş')
        .replaceAll('ğ', 'Ğ')
        .replaceAll('ü', 'Ü')
        .replaceAll('ö', 'Ö')
        .replaceAll('ç', 'Ç')
        .toUpperCase();
  }

  // ----------------------------------------------------------
  // ALT BÖLÜM 2.3: YEDEK TÜRKÇE KELİMELER
  // ----------------------------------------------------------

  static const List<HangmanWord> _turkishFallback = [
    HangmanWord('ANKARA', 'Şehir'),
    HangmanWord('BURSA', 'Şehir'),
    HangmanWord('KAPLAN', 'Hayvan'),
    HangmanWord('ZÜRAFA', 'Hayvan'),
    HangmanWord('PAPATYA', 'Bitki'),
    HangmanWord('LALE', 'Bitki'),
    HangmanWord('MASA', 'Eşya'),
    HangmanWord('KALEM', 'Eşya'),
    HangmanWord('ALMANYA', 'Ülke'),
    HangmanWord('FRANSA', 'Ülke'),
  ];

  // ----------------------------------------------------------
  // ALT BÖLÜM 2.4: YEDEK İNGİLİZCE KELİMELER
  // ----------------------------------------------------------

  static const List<HangmanWord> _englishFallback = [
    HangmanWord('LONDON', 'City'),
    HangmanWord('BERLIN', 'City'),
    HangmanWord('TIGER', 'Animal'),
    HangmanWord('GIRAFFE', 'Animal'),
    HangmanWord('ORANGE', 'Plant'),
    HangmanWord('PEACH', 'Plant'),
    HangmanWord('COMPUTER', 'Object'),
    HangmanWord('PENCIL', 'Object'),
    HangmanWord('TURKEY', 'Country'),
    HangmanWord('SPAIN', 'Country'),
  ];

  static const _germanFallback = [
    HangmanWord('BERLIN', 'Stadt'), HangmanWord('MÜNCHEN', 'Stadt'),
    HangmanWord('ELEFANT', 'Tier'), HangmanWord('KATZE', 'Tier'),
    HangmanWord('TULPE', 'Pflanze'), HangmanWord('ROSE', 'Pflanze'),
    HangmanWord('BLEISTIFT', 'Gegenstand'), HangmanWord('STUHL', 'Gegenstand'),
    HangmanWord('ITALIEN', 'Land'), HangmanWord('SPANIEN', 'Land'),
  ];

  static const _spanishFallback = [
    HangmanWord('MADRID', 'Ciudad'), HangmanWord('BARCELONA', 'Ciudad'),
    HangmanWord('TIGRE', 'Animal'), HangmanWord('ELEFANTE', 'Animal'),
    HangmanWord('ROSA', 'Planta'), HangmanWord('TULIPÁN', 'Planta'),
    HangmanWord('LÁPIZ', 'Objeto'), HangmanWord('SILLA', 'Objeto'),
    HangmanWord('ESPAÑA', 'País'), HangmanWord('ITALIA', 'País'),
  ];

  // ----------------------------------------------------------
  // ALT BÖLÜM 2.5: VERİTABANINDAN KELİMELERİ AL
  // ----------------------------------------------------------

  static Future<List<HangmanWord>> getWordsForLanguage(
      String language, {
        int count = 10,
      }) async {

    final gameLanguage = DatabaseLanguage.fromCode(language);
    final lang = gameLanguage.name;
    final categoryNames = switch (gameLanguage) {
      DatabaseLanguage.tr => _turkishCategories,
      DatabaseLanguage.en => _englishCategories,
      DatabaseLanguage.de => _germanCategories,
      DatabaseLanguage.es => _spanishCategories,
    };

    final Map<int, List<HangmanWord>> grouped = {
      for (final id in categoryNames.keys) id: [],
    };

    final Set<String> seenWords = {};

    try {
      final rows = await DatabaseHelper.instance.getHangmanWords(
        lang: lang,
        perCategory: 2,
      );

      for (final row in rows) {

        // Kategori ID değerini güvenli dönüştür.
        final Object? rawCategory = row['category_id'];

        final int? catId = rawCategory is int
            ? rawCategory
            : int.tryParse(
          rawCategory?.toString() ?? '',
        );

        if (catId == null || !categoryNames.containsKey(catId)) {
          continue;
        }

        final String rawWord =
        (row['word_value'] ?? '').toString();

        final String word = lang == 'tr'
            ? _toTurkishUpper(rawWord)
            : WordleSpelling.display(rawWord, gameLanguage);

        if (word.length < 4 || word.length > 11) {
          continue;
        }

        if (word.contains(' ')) {
          continue;
        }

        if (!seenWords.add(word)) {
          continue;
        }

        grouped[catId]!.add(
          HangmanWord(
            word,
            categoryNames[catId]!,
          ),
        );
      }
    } catch (error) {
      // Hata gizlenmez; debug konsolunda görünür.
      print('Hangman kelime yükleme hatası: $error');
    }

    // --------------------------------------------------------
    // ALT BÖLÜM 2.6: EKSİK KATEGORİLERİ YEDEKLERLE TAMAMLA
    // --------------------------------------------------------

    final fallback = switch (gameLanguage) {
      DatabaseLanguage.tr => _turkishFallback,
      DatabaseLanguage.en => _englishFallback,
      DatabaseLanguage.de => _germanFallback,
      DatabaseLanguage.es => _spanishFallback,
    };

    for (final entry in categoryNames.entries) {
      final int catId = entry.key;
      final String categoryName = entry.value;

      final words = grouped[catId]!;

      final usedLetters = words
          .map((item) => item.word.substring(0, 1))
          .toSet();

      for (final fallbackWord in fallback) {
        if (words.length >= 2) break;

        if (fallbackWord.category != categoryName) {
          continue;
        }

        final firstLetter =
        fallbackWord.word.substring(0, 1);

        if (usedLetters.contains(firstLetter)) {
          continue;
        }

        if (seenWords.contains(fallbackWord.word)) {
          continue;
        }

        words.add(fallbackWord);
        usedLetters.add(firstLetter);
        seenWords.add(fallbackWord.word);
      }
    }

    // --------------------------------------------------------
    // ALT BÖLÜM 2.7: HER KATEGORİDEN İKİ KELİME
    // --------------------------------------------------------

    final List<HangmanWord> result = [];

    for (final catId in categoryNames.keys) {
      final words = grouped[catId]!;

      final Set<String> selectedLetters = {};

      for (final item in words) {
        final firstLetter = item.word.substring(0, 1);

        if (!selectedLetters.add(firstLetter)) {
          continue;
        }

        result.add(item);

        if (selectedLetters.length >= 2) {
          break;
        }
      }
    }

    // --------------------------------------------------------
    // ALT BÖLÜM 2.8: RASTGELE SIRALAMA
    // --------------------------------------------------------

    result.shuffle(Random());

    return result.take(count).toList();
  }
}

// ================= BÖLÜM 2 SONU =================
