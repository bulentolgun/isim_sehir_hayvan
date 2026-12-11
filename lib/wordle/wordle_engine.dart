// ============================================================================
// BÖLÜM 1: KÜTÜPHANELER VE DURUM SABİTLERİ
// ============================================================================
import '../database/database_manifest.dart';
import 'wordle_options.dart';

enum HarfDurumu {
  bos,
  dogruYer,   // 🟩 Yeşil (2)
  yanlisYer,  // 🟨 Sarı  (1)
  yok,        // ⬛ Gri   (0)
}

// ============================================================================
// BÖLÜM 2: KELİME BUL (WORDLE) OYUN MOTORU
// ============================================================================
class WordleEngine {
  static const int kelimeUzunlugu = 5;
  static const int maksimumHak = 6;

  // Türkçe sanal klavye dizilimi (otomatik tamamlama/ipucu olmadan manuel giriş)
  static const List<List<String>> turkceKlavyeSatirlari = [
    ['E', 'R', 'T', 'Y', 'U', 'I', 'O', 'P', 'Ğ', 'Ü'],
    ['A', 'S', 'D', 'F', 'G', 'H', 'J', 'K', 'L', 'Ş', 'İ'],
    ['ENTER', 'Z', 'C', 'V', 'B', 'N', 'M', 'Ö', 'Ç', 'SİL'],
  ];

  static List<List<String>> keyboard(DatabaseLanguage language, {required bool legacy}) => switch (language) {
        DatabaseLanguage.tr => legacy ? turkceKlavyeSatirlari : [
          turkceKlavyeSatirlari[0], turkceKlavyeSatirlari[1],
          ['Z', 'C', 'V', 'B', 'N', 'M', 'Ö', 'Ç', 'Â', 'Î', 'Û', 'SİL'],
        ],
        DatabaseLanguage.en => ['QWERTYUIOP'.split(''), 'ASDFGHJKL'.split(''), [...'ZXCVBNM'.split(''), 'SİL']],
        DatabaseLanguage.de => ['QWERTZUIOPÜ'.split(''), 'ASDFGHJKLÖÄ'.split(''), [...'YXCVBNMẞ'.split(''), 'SİL']],
        DatabaseLanguage.es => ['QWERTYUIOPÚÜ'.split(''), 'ASDFGHJKLÑÓ'.split(''), [...'ZXCVBNMÁÉÍ'.split(''), 'SİL']],
      };

  /// Tekrarlayan harf kuralına %100 uygun Wordle renk değerlendirmesi
  static List<HarfDurumu> tahminiDegerlendir(String tahmin, String hedef,
      {DatabaseLanguage language = DatabaseLanguage.tr}) {
    final t = WordleSpelling.key(tahmin, language).split('');
    final h = WordleSpelling.key(hedef, language).split('');
    if (t.length != h.length || !WordleOptions.lengths.contains(h.length)) {
      throw ArgumentError('Wordle guess and target must have the same supported length');
    }
    final sonuc = List<HarfDurumu>.filled(h.length, HarfDurumu.yok);
    final kalanHarfler = <String, int>{};

    // 1. Geçiş: Tam doğru yerdeki (Yeşil) harfleri bul, kalanları say
    for (int i = 0; i < h.length; i++) {
      if (t[i] == h[i]) {
        sonuc[i] = HarfDurumu.dogruYer;
      } else {
        kalanHarfler[h[i]] = (kalanHarfler[h[i]] ?? 0) + 1;
      }
    }

    // 2. Geçiş: Yanlış yerdeki (Sarı) harfleri kalan sayıya göre işaretle
    for (int i = 0; i < h.length; i++) {
      if (sonuc[i] == HarfDurumu.dogruYer) continue;
      final harf = t[i];
      final adet = kalanHarfler[harf] ?? 0;
      if (adet > 0) {
        sonuc[i] = HarfDurumu.yanlisYer;
        kalanHarfler[harf] = adet - 1;
      }
    }

    return sonuc;
  }

  /// Firestore üzerinden rakibe harfleri göstermeden sadece renk desenini göndermek için (2: Yeşil, 1: Sarı, 0: Gri)
  static String durumlariDeseneCevir(List<HarfDurumu> durumlar) {
    return durumlar.map((d) {
      switch (d) {
        case HarfDurumu.dogruYer:
          return '2';
        case HarfDurumu.yanlisYer:
          return '1';
        default:
          return '0';
      }
    }).join();
  }

  static List<HarfDurumu> deseniDurumlaraCevir(String desen) {
    return desen.split('').map((ch) {
      if (ch == '2') return HarfDurumu.dogruYer;
      if (ch == '1') return HarfDurumu.yanlisYer;
      return HarfDurumu.yok;
    }).toList();
  }

  /// Deneme sırasına göre puan hesaplar (1. hak: 100 ... 6. hak: 25)
  static int puanHesapla({required bool bildi, required int denemeSayisi}) {
    if (!bildi) return 0;
    switch (denemeSayisi) {
      case 1:
        return 100;
      case 2:
        return 85;
      case 3:
        return 70;
      case 4:
        return 55;
      case 5:
        return 40;
      case 6:
        return 25;
      default:
        return 0;
    }
  }
}
