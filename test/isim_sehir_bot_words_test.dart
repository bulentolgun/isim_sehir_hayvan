import 'dart:convert';
import 'dart:math';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart' show rootBundle;
import 'package:flutter_test/flutter_test.dart';
import 'package:isim_sehir_hayvan/database_helper.dart';
import 'package:isim_sehir_hayvan/database/database_manifest.dart';
import 'package:isim_sehir_hayvan/main.dart' show appLocale;
import 'package:isim_sehir_hayvan/services/isim_sehir_words.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  final botKelime = DatabaseHelper.instance.getBotKelime;

  setUp(() {
    final oncekiDil = appLocale.value;
    addTearDown(() => appLocale.value = oncekiDil);
  });

  Future<List<List<String>>> aHarfiKategorileri(String dil) async {
    final liste =
        await rootBundle.loadString('assets/data/isim_sehir_bot_words.txt');
    final satir = const LineSplitter()
        .convert(liste)
        .firstWhere((satir) => satir.startsWith('$dil|a|'));
    return satir
        .split('|')
        .skip(2)
        .map((kategori) => kategori.split(','))
        .toList();
  }

  test('bot kelimeleri dil, harf ve kategori başına en çok 20 adettir',
      () async {
    final liste =
        await rootBundle.loadString('assets/data/isim_sehir_bot_words.txt');
    for (final satir in const LineSplitter().convert(liste).skip(1)) {
      if (satir.isEmpty) continue;
      final sutunlar = satir.split('|');
      expect(sutunlar, hasLength(8));
      for (final kategori in sutunlar.skip(2)) {
        expect(kategori.split(',').length, lessThanOrEqualTo(20),
            reason: satir);
      }
    }

    final kategoriler = await aHarfiKategorileri('tr');
    expect(kategoriler.map((kelimeler) => kelimeler.length),
        [20, 11, 14, 17, 19, 9]);
  });

  test('botlar kategoriye ve dile uygun tanıdık cevaplar seçer', () async {
    appLocale.value = const Locale('tr');
    final turkce = await aHarfiKategorileri('tr');
    for (var deneme = 0; deneme < 20; deneme++) {
      for (var kategori = 0; kategori < turkce.length; kategori++) {
        expect(
            await botKelime(kategori + 1, 'A'), isIn(turkce[kategori].take(5)));
      }
    }

    appLocale.value = const Locale('en');
    expect(await botKelime(3, 'A'),
        isIn(['Ant', 'Alligator', 'Ape', 'Anaconda', 'Albatross']));
    appLocale.value = const Locale('de');
    expect(await botKelime(3, 'A'),
        isIn(['Affe', 'Aal', 'Ameise', 'Adler', 'Alligator']));
    appLocale.value = const Locale('es');
    expect(
        await botKelime(3, 'A'), isIn(['Araña', 'Abeja', 'Ardilla', 'Alce']));
  });

  test('Türkçe I ve İ ayrılır, tanıdık cevap yoksa kategori boş kalır',
      () async {
    appLocale.value = const Locale('tr');
    expect(await botKelime(2, 'I'), isIn(['Iğdır', 'Isparta']));
    expect(await botKelime(2, 'İ'), isIn(['İstanbul', 'İzmir']));
    expect(await botKelime(2, 'J'), isNull);
    expect(await botKelime(3, 'N'), isNull);
  });

  test('Onaylar kategoriye özeldir ve botlar en sık kullanılan beşini seçer',
      () {
    final catalog = IsimSehirWordCatalog(DatabaseLanguage.tr, [
      for (var index = 0; index < 6; index++)
        {'category': 2, 'word': 'İzmir${'a' * index}', 'count': index + 1},
      {'category': 2, 'word': 'Iğdır', 'count': 2},
      {'category': 2, 'word': 'İstanbul', 'count': 0},
    ]);
    expect(catalog.accepts(2, '  İZMİR '), isTrue);
    expect(catalog.accepts(2, 'IZMİR'), isFalse);
    expect(catalog.accepts(3, 'İzmir'), isFalse);
    expect(catalog.accepts(2, 'İSTANBUL'), isTrue);

    final random = Random(12);
    final choices = {
      for (var attempt = 0; attempt < 40; attempt++)
        catalog.botWord(2, 'İ', ['İstanbul'], random),
    };
    expect(choices,
        {for (var index = 1; index < 6; index++) 'İzmir${'a' * index}'});
    expect(catalog.botWord(2, 'I', ['Iğdır', 'Isparta'], random),
        isIn(['Iğdır', 'Isparta']));
  });
}
