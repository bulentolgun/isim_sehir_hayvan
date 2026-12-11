// ==========================================
// BÖLÜM 1: KÜTÜPHANELER VE VERİ MODELLERİ
// ==========================================
import 'dart:math';
class KelimeTuruVerisi {
  final List<String> harfler;
  final String ornekUzunKelime;
  const KelimeTuruVerisi({
    required this.harfler,
    required this.ornekUzunKelime,
  });
}

class IslemTuruVerisi {
  final List sayilar;
  final int hedefSayi;
  final String cozumYolu;
  const IslemTuruVerisi({
    required this.sayilar,
    required this.hedefSayi,
    required this.cozumYolu,
  });
}
// ============================================================================
// BÖLÜM 1 SONU
// ============================================================================

// ==========================================
// BÖLÜM 2: KELİME VE İŞLEM ÜRETİM / DOĞRULAMA MOTORU
// ==========================================
class KelimeIslemEngine {
  static int arenaIslemPuani(int fark, int kalanSure) {
    if (fark == 0) return 100 + (kalanSure / 2).round();
    if (fark <= 10) return max(20, 75 - (fark * 6));
    return fark <= 25 ? 20 : 0;
  }

  // Garantili Çözümlü İşlem Turu (4 küçük + 2 büyük [25, 50, 75, 100])
  static IslemTuruVerisi yeniIslemTuruUret() {
    final rng = Random();

    for (int deneme = 0; deneme < 40; deneme++) {
      final buyukHavuzu = [25, 50, 75, 100]..shuffle(rng);

      List<int> baslangic = [
        rng.nextInt(9) + 1,
        rng.nextInt(9) + 1,
        rng.nextInt(9) + 1,
        rng.nextInt(9) + 1,
        buyukHavuzu[0],
        buyukHavuzu[1],
      ];

      List<int> calisma = List.from(baslangic)..shuffle(rng);
      List<String> adimlar = [];

      int adimSayisi = 4 + rng.nextInt(2);
      for (int i = 0; i < adimSayisi && calisma.length >= 2; i++) {
        int a = calisma.removeLast();
        int b = calisma.removeLast();
        if (a < b) {
          int tmp = a;
          a = b;
          b = tmp;
        }

        int secim = rng.nextInt(4);
        int sonuc;
        String op;

        if (secim == 0) {
          sonuc = a + b;
          op = '+';
        } else if (secim == 1 && a - b > 0) {
          sonuc = a - b;
          op = '-';
        } else if (secim == 2 && b > 1 && a * b <= 999) {
          sonuc = a * b;
          op = '×';
        } else if (b > 1 && a % b == 0) {
          sonuc = a ~/ b;
          op = '÷';
        } else {
          sonuc = a + b;
          op = '+';
        }

        adimlar.add('$a $op $b = $sonuc');
        calisma.add(sonuc);
        calisma.shuffle(rng);
      }

      int adayHedef = calisma.reduce(max);
      if (adayHedef >= 140 && adayHedef <= 950 && !baslangic.contains(adayHedef)) {
        return IslemTuruVerisi(
          sayilar: baslangic,
          hedefSayi: adayHedef,
          cozumYolu: adimlar.join('  |  '),
        );
      }
    }

    return const IslemTuruVerisi(
      sayilar: [4, 6, 8, 2, 50, 100],
      hedefSayi: 624,
      cozumYolu: '100 × 6 = 600  |  50 ÷ 2 = 25  |  600 + 25 = 625  |  8 ÷ 4 = 2',
    );
  }
}
// ============================================================================
// BÖLÜM 2 SONU
// ============================================================================
// DOSYA SONU
