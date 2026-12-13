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

  test('botlar kategoriye ve dile uygun tanıdık ve çeşitli cevaplar seçer',
      () async {
    appLocale.value = const Locale('tr');
    final turkce = await aHarfiKategorileri('tr');
    for (var deneme = 0; deneme < 30; deneme++) {
      for (var kategori = 0; kategori < turkce.length; kategori++) {
        final chosen = await botKelime(kategori + 1, 'A');
        expect(chosen, isIn(turkce[kategori].take(12)));
      }
    }

    appLocale.value = const Locale('en');
    expect(await botKelime(3, 'A'), isIn((await aHarfiKategorileri('en'))[2]));
    appLocale.value = const Locale('de');
    expect(await botKelime(3, 'A'), isIn((await aHarfiKategorileri('de'))[2]));
    appLocale.value = const Locale('es');
    expect(await botKelime(3, 'A'), isIn((await aHarfiKategorileri('es'))[2]));
  });

  test('Türkçe I ve İ ayrılır, tanıdık cevap yoksa kategori boş kalır',
      () async {
    appLocale.value = const Locale('tr');
    expect(await botKelime(2, 'I'), isIn(['Iğdır', 'Isparta']));
    expect(await botKelime(2, 'İ'), isIn(['İstanbul', 'İzmir']));
    expect(await botKelime(2, 'J'), isNull);
    expect(await botKelime(3, 'N'), isNull);
  });

  test('manuel eklenen (count:0) kelimeler oyuncular için geçerlidir ama botlar seçmez',
      () {
    final catalog = IsimSehirWordCatalog(DatabaseLanguage.tr, [
      {'category': 4, 'word': 'Acı ot', 'count': 0},
      {'category': 4, 'word': 'Ağı otu', 'count': 0},
      {'category': 4, 'word': 'Aslanpençesi otu', 'count': 2},
      {'category': 4, 'word': 'Ahududu', 'count': 12},
      {'category': 2, 'word': 'İstanbul', 'count': 0},
      {'category': 2, 'word': 'İzmir', 'count': 8},
    ]);

    // Oyuncular yazdığında count:0 olanlar da dahil hepsi kabul edilir
    expect(catalog.accepts(4, 'acı ot'), isTrue);
    expect(catalog.accepts(4, 'AĞI OTU'), isTrue);
    expect(catalog.accepts(2, 'İSTANBUL'), isTrue);
    expect(catalog.accepts(2, 'IZMİR'), isFalse);
    expect(catalog.accepts(3, 'İzmir'), isFalse);

    // Botlar count < 5 olan nadir kelimeleri ve çok uzun ifadeleri seçmez
    final random = Random(12);
    final plantChoices = {
      for (var attempt = 0; attempt < 60; attempt++)
        catalog.botWord(
          4,
          'A',
          ['armut', 'ayva', 'ananas', 'çok uzun ansiklopedik bitki'],
          random,
        ),
    };
    expect(plantChoices, containsAll(['armut', 'ayva', 'ananas', 'Ahududu']));
    expect(plantChoices, isNot(contains('Acı ot')));
    expect(plantChoices, isNot(contains('Ağı otu')));
    expect(plantChoices, isNot(contains('Aslanpençesi otu')));
    expect(plantChoices, isNot(contains('çok uzun ansiklopedik bitki')));
  });
}
