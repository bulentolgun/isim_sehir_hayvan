import 'dart:math';
import 'package:flutter/foundation.dart' show debugPrint;
import 'package:flutter/services.dart' show rootBundle;

class SozlukService {
  static final SozlukService _instance = SozlukService._internal();
  factory SozlukService() => _instance;
  SozlukService._internal();

  bool _yuklendi = false;
  Future<void>? _yuklemeIslemi;

  final Set<String> _tumKelimeler = {};
  final Set<String> _normalizeKelimeler = {};
  final Map<int, List<String>> _uzunlugaGoreKelimeler = {};

  String turkceBuyukHarf(String metin) {
    return metin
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

  String _normalizeEt(String metin) {
    return turkceBuyukHarf(metin).replaceAll('İ', 'I');
  }

  Future<void> get database async {
    if (_yuklendi) return;
    _yuklemeIslemi ??= _sozluguYukle();
    await _yuklemeIslemi;
  }

  Future<void> _sozluguYukle() async {
    if (_yuklendi) return;
    try {
      final sqlContent = await rootBundle.loadString('assets/turkce_sozluk.sql');
      final temizHarfReg = RegExp(r'^[A-ZÇĞİÖŞÜ]{3,15}$');

      const sqlKeywords = {
        'INSERT',
        'INTO',
        'VALUES',
        'KELİMELER',
        'KELIME',
        'CREATE',
        'TABLE',
        'INDEX',
        'INTEGER',
        'PRIMARY',
        'UNIQUE',
        'SELECT',
        'EXISTS',
        'NULL',
        'TEXT',
        'AUTOINCREMENT',
      };

      final parcalar = sqlContent.split(RegExp(r'[^A-Za-zÇĞİÖŞÜçğıöşü]+'));
      for (final parca in parcalar) {
        if (parca.length < 3 || parca.length > 15) continue;
        final aday = turkceBuyukHarf(parca);
        if (!temizHarfReg.hasMatch(aday)) continue;
        if (sqlKeywords.contains(aday)) continue;

        if (_tumKelimeler.add(aday)) {
          _normalizeKelimeler.add(_normalizeEt(aday));
          _uzunlugaGoreKelimeler
              .putIfAbsent(aday.length, () => [])
              .add(aday);
        }
      }

      _yuklendi = _tumKelimeler.isNotEmpty;
      debugPrint(
          "✅ Sadece turkce_sozluk.sql yüklendi! Toplam: ${_tumKelimeler.length} | 8 harfli: ${_uzunlugaGoreKelimeler[8]?.length ?? 0}");
    } catch (e) {
      debugPrint("🚨 turkce_sozluk.sql okuma hatası: $e");
    }
  }

  Future<bool> kelimeGecerliMi(String kelime, {int? beklenenUzunluk}) async {
    await database;
    final aranan = turkceBuyukHarf(kelime);

    if (beklenenUzunluk != null && aranan.length != beklenenUzunluk) {
      return false;
    }

    if (_tumKelimeler.contains(aranan)) return true;
    if (_normalizeKelimeler.contains(_normalizeEt(aranan))) return true;
    return false;
  }

  Future<String> wordleKelimeGetir({int harfSayisi = 5}) async {
    await database;
    final liste = _uzunlugaGoreKelimeler[harfSayisi];
    if (liste == null || liste.isEmpty) return 'KALEM';
    return liste[Random().nextInt(liste.length)];
  }

  Future<List<String>> harfAlTuruOlustur() async {
    await database;
    final rng = Random();
    final List<String> turKelimeleri = [];

    for (int uzunluk = 4; uzunluk <= 10; uzunluk++) {
      final liste = _uzunlugaGoreKelimeler[uzunluk];
      if (liste != null && liste.length >= 2) {
        final kopya = List<String>.from(liste)..shuffle(rng);
        turKelimeleri.add(kopya[0]);
        turKelimeleri.add(kopya[1]);
      }
    }
    return turKelimeleri;
  }

  bool _harflerleYazilabilirMi(String adayKelime, List<String> havuz,
      {bool jokerVar = true}) {
    final Map<String, int> havuzSayaci = {};
    for (var h in havuz) {
      havuzSayaci[h] = (havuzSayaci[h] ?? 0) + 1;
    }

    int eksikHarf = 0;
    for (int i = 0; i < adayKelime.length; i++) {
      final harf = adayKelime[i];
      if ((havuzSayaci[harf] ?? 0) > 0) {
        havuzSayaci[harf] = havuzSayaci[harf]! - 1;
      } else {
        eksikHarf++;
        if (!jokerVar || eksikHarf > 1) return false;
      }
    }
    return true;
  }

  Future<bool> birKelimeDogrula(
      String oyuncuKelimesi, List<String> verilenHarfler,
      {bool jokerVar = true}) async {
    await database;
    final temiz = turkceBuyukHarf(oyuncuKelimesi);
    if (temiz.length < 3) return false;

    final temizHavuz = verilenHarfler.map((e) => turkceBuyukHarf(e)).toList();
    if (!_harflerleYazilabilirMi(temiz, temizHavuz, jokerVar: jokerVar)) {
      return false;
    }

    return await kelimeGecerliMi(temiz);
  }

  Future<List<String>> enUzunKelimeleriBul(List<String> verilenHarfler,
      {bool jokerVar = true, int limit = 6}) async {
    await database;
    final temizHavuz = verilenHarfler.map((e) => turkceBuyukHarf(e)).toList();
    final int maksimumUzunluk = temizHavuz.length + (jokerVar ? 1 : 0);

    final List<String> bulunanlar = [];
    for (int uzunluk = maksimumUzunluk; uzunluk >= 4; uzunluk--) {
      final adayListesi = _uzunlugaGoreKelimeler[uzunluk];
      if (adayListesi == null) continue;

      for (final kelime in adayListesi) {
        if (_harflerleYazilabilirMi(kelime, temizHavuz, jokerVar: jokerVar)) {
          bulunanlar.add(kelime);
          if (bulunanlar.length >= limit) return bulunanlar;
        }
      }
    }
    return bulunanlar;
  }

  Future garantiliHarfHavuzuUret() async {
    await database;
    final rastgele = Random();
    final sekizHarfliler = _uzunlugaGoreKelimeler[8] ?? [];

    if (sekizHarfliler.isNotEmpty) {
      for (int deneme = 0; deneme < 60; deneme++) {
        final String kokKelime =
        sekizHarfliler[rastgele.nextInt(sekizHarfliler.length)];
        final List<String> havuz = kokKelime.split('');

        bool altiVar = false;
        bool besVar = false;
        bool dortVar = false;

        for (final k in (_uzunlugaGoreKelimeler[6] ?? const <String>[])) {
          if (_harflerleYazilabilirMi(k, havuz, jokerVar: false)) {
            altiVar = true;
            break;
          }
        }
        if (!altiVar) continue;

        for (final k in (_uzunlugaGoreKelimeler[5] ?? const <String>[])) {
          if (_harflerleYazilabilirMi(k, havuz, jokerVar: false)) {
            besVar = true;
            break;
          }
        }
        if (!besVar) continue;

        for (final k in (_uzunlugaGoreKelimeler[4] ?? const <String>[])) {
          if (_harflerleYazilabilirMi(k, havuz, jokerVar: false)) {
            dortVar = true;
            break;
          }
        }

        if (altiVar && besVar && dortVar) {
          havuz.shuffle(rastgele);
          return {
            'harfler': havuz,
            'kokKelime': kokKelime,
          };
        }
      }

      final String rastgeleKok =
      sekizHarfliler[rastgele.nextInt(sekizHarfliler.length)];
      final List<String> havuz = rastgeleKok.split('')..shuffle(rastgele);
      return {
        'harfler': havuz,
        'kokKelime': rastgeleKok,
      };
    }

    throw StateError('turkce_sozluk.sql yuklenemedi!');
  }
}