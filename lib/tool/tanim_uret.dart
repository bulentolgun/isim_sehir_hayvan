import 'dart:convert';
import 'dart:io';
import 'dart:async';

typedef TanimHaritasi = Map<String, String>;

// ============================================================================
// HARF AL OYUNU İÇİN TOPLU SÖZLÜK TANIMI ÜRETİCİ (YEDEK MODEL DESTEKLİ)
// ============================================================================
// Kullanım:
//   dart run lib/tool/tanim_uret.dart
// ============================================================================

const String _sqlYolu = 'assets/turkce_sozluk.sql';
const String _ciktiYolu = 'assets/harf_al_sozluk.json';
const String _sabitApiKey = '';
const int _paketBoyutu = 50;
const int _hedefKelimeSayisi = 2500;

Future<void> main() async {
  final apiKey = _apiAnahtariniOku();
  if (apiKey.isEmpty) {
    stderr.writeln('HATA: API anahtarı bulunamadı!');
    exit(1);
  }

  final sqlDosya = File(_sqlYolu);
  if (!sqlDosya.existsSync()) {
    stderr.writeln('HATA: $_sqlYolu dosyası bulunamadı!');
    exit(1);
  }

  stdout.writeln('1. Sözlük dosyası okunuyor...');
  final icerik = await sqlDosya.readAsString();

  final regex = RegExp(r"'([A-ZÇĞİÖŞÜa-zçğıöşü]{4,10})'");
  final Set<String> tumKelimeler = {};
  for (final m in regex.allMatches(icerik)) {
    final k = _turkceBuyuk(m.group(1)!);
    if (RegExp(r'^[A-ZÇĞİÖŞÜ]{4,10}$').hasMatch(k)) {
      tumKelimeler.add(k);
    }
  }

  final TanimHaritasi uretilenler = {};
  final ciktiDosya = File(_ciktiYolu);
  if (ciktiDosya.existsSync()) {
    try {
      final mevcut = jsonDecode(await ciktiDosya.readAsString()) as Map<String, dynamic>;
      mevcut.forEach((k, v) => uretilenler[k] = v.toString());
      stdout.writeln('Mevcut dosyadan ${uretilenler.length} tanım yüklendi, kaldığı yerden devam ediliyor...');
    } catch (_) {}
  }

  final List<String> islenecekler = [];
  for (int uzunluk = 4; uzunluk <= 10; uzunluk++) {
    final adaylar = tumKelimeler
        .where((k) => k.length == uzunluk && !uretilenler.containsKey(k))
        .toList()
      ..shuffle();
    final kota = (_hedefKelimeSayisi / 7).ceil();
    islenecekler.addAll(adaylar.take(kota));
  }

  stdout.writeln('Toplam ${islenecekler.length} yeni kelime için tanım üretilecek...');

  final client = HttpClient()..connectionTimeout = const Duration(seconds: 15);
  int islenen = 0;

  for (int i = 0; i < islenecekler.length; i += _paketBoyutu) {
    final paket = islenecekler.sublist(
      i,
      (i + _paketBoyutu > islenecekler.length) ? islenecekler.length : i + _paketBoyutu,
    );

    stdout.write('Paket gönderiliyor (${i + 1}-${i + paket.length})... ');

    try {
      final sonucMap = await _geminiIleTanimUret(client, apiKey, paket);
      uretilenler.addAll(sonucMap);
      islenen += paket.length;

      await ciktiDosya.writeAsString(
        const JsonEncoder.withIndent('  ').convert(uretilenler),
      );

      stdout.writeln('[$islenen / ${islenecekler.length}] tamamlandı (Toplam kayıtlı: ${uretilenler.length})');

      await Future.delayed(const Duration(milliseconds: 4500));
    } catch (e) {
      stderr.writeln('\nPaket hatası ($i): $e — 8 sn beklenip devam ediliyor...');
      await Future.delayed(const Duration(seconds: 8));
    }
  }

  client.close(force: true);
  stdout.writeln('\nİŞLEM TAMAM! Dosya hazır: $_ciktiYolu (${uretilenler.length} kelime)');
}

Future<TanimHaritasi> _geminiIleTanimUret(
    HttpClient client,
    String apiKey,
    List<String> kelimeler,
    ) async {
  // Yoğunluk (503/429) durumunda sırayla ücretsiz yedek modellere geçer
  const modeller = [
    'gemini-3.8-flash',
    'gemini-3.6-flash',
    'gemini-3.5-flash-lite',
    'gemini-3.1-flash-lite',
  ];

  final prompt = '''
Sen Türkiye'deki klasik "Kelime Oyunu" yarışmasının soru hazırlayıcısısın.
Aşağıdaki Türkçe kelimelerin her biri için yarışmacıya o kelimeyi bulduracak tek cümlelik, net, anlaşılır sözlük tanımı veya ipucu yaz.

KURALLAR:
1. Tanımın içinde kelimenin kendisi veya aynı kökten türemiş hali ASLA geçmemelidir.
2. Özel isim, argo, çok nadir eski kelime veya çekimli fiil varsa bile en bilinen anlamıyla kısa bir tanım yaz.
3. Çıktıyı SADECE geçerli bir JSON nesnesi olarak ver: {"KELİME": "Tanımı."}
4. Başka hiçbir açıklama veya markdown işareti ekleme.

Kelimeler:
${jsonEncode(kelimeler)}
''';

  Exception? sonHata;

  for (final model in modeller) {
    final uri = Uri.parse(
      'https://generativelanguage.googleapis.com/v1beta/models/$model:generateContent?key=$apiKey',
    );

    try {
      final req = await client.postUrl(uri).timeout(const Duration(seconds: 20));
      req.headers.set('Content-Type', 'application/json; charset=utf-8');
      req.add(utf8.encode(jsonEncode({
        'contents': [
          {
            'parts': [
              {'text': prompt}
            ]
          }
        ],
        'generationConfig': {
          'temperature': 0.3,
          'responseMimeType': 'application/json',
        }
      })));

      final res = await req.close().timeout(const Duration(seconds: 35));
      final body = await res.transform(utf8.decoder).join().timeout(const Duration(seconds: 25));

      if (res.statusCode == 503 || res.statusCode == 429) {
        sonHata = HttpException('HTTP ${res.statusCode} ($model yoğun)');
        continue;
      }

      if (res.statusCode != 200) {
        throw HttpException('HTTP ${res.statusCode}: $body');
      }

      final decoded = jsonDecode(body) as Map<String, dynamic>;
      final text = decoded['candidates'][0]['content']['parts'][0]['text'].toString();
      final temizJson = text
          .replaceAll(RegExp(r'^```json\s*', multiLine: true), '')
          .replaceAll(RegExp(r'^```\s*$', multiLine: true), '')
          .trim();
      final map = jsonDecode(temizJson) as Map<String, dynamic>;

      final TanimHaritasi temiz = {};
      for (final k in kelimeler) {
        final val = map[k] ?? map[k.toLowerCase()];
        if (val != null && val.toString().trim().isNotEmpty) {
          temiz[k] = val.toString().trim();
        }
      }
      return temiz;
    } catch (e) {
      sonHata = e is Exception ? e : Exception(e.toString());
    }
  }

  throw sonHata ?? Exception('Tüm modeller yoğun');
}

String _apiAnahtariniOku() {
  const fromDefine = String.fromEnvironment('KEY');
  if (fromDefine.isNotEmpty) return fromDefine;
  return _sabitApiKey;
}

String _turkceBuyuk(String s) {
  return s
      .replaceAll('i', 'İ')
      .replaceAll('ı', 'I')
      .replaceAll('ç', 'Ç')
      .replaceAll('ğ', 'Ğ')
      .replaceAll('ö', 'Ö')
      .replaceAll('ş', 'Ş')
      .replaceAll('ü', 'Ü')
      .toUpperCase();
}