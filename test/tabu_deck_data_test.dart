import 'dart:convert';
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';

void main() {
  test('every Turkish Tabu category has a complete deck in all three languages',
      () async {
    final source = jsonDecode(
        await File('assets/data/tabu_kartlari_genisletilmis.json')
            .readAsString()) as Map<String, dynamic>;
    final decks = jsonDecode(
            await File('assets/data/tabu_kartlari_diller.json').readAsString())
        as Map<String, dynamic>;
    final categories =
        (source['kategoriler'] as List).cast<Map<String, dynamic>>();
    expect(decks.keys, unorderedEquals(['en', 'de', 'es']));
    expect(categories.expand((category) => category['kartlar'] as List),
        hasLength(533));
    for (final MapEntry(key: language, value: deck) in decks.entries) {
      final translated = (deck as List).cast<Map<String, dynamic>>();
      expect(translated.map((category) => category['id']),
          categories.map((category) => category['id']),
          reason: language);
      for (var index = 0; index < categories.length; index++) {
        final cards =
            (translated[index]['kartlar'] as List).cast<Map<String, dynamic>>();
        expect(translated[index]['ad'], isNotEmpty);
        expect(
            cards.length,
            greaterThanOrEqualTo(
                (categories[index]['kartlar'] as List).length));
        final titles = <String>{};
        for (final card in cards) {
          final title = (card['kelime'] as String).trim().toLowerCase();
          final clues = (card['yasaklar'] as List)
              .cast<String>()
              .map((clue) => clue.trim().toLowerCase())
              .toSet();
          expect(title, isNotEmpty);
          expect(titles.add(title), isTrue, reason: '$language / $title');
          expect(clues, hasLength(5), reason: '$language / $title');
          expect(clues, isNot(contains('')), reason: '$language / $title');
          expect(clues, isNot(contains(title)), reason: '$language / $title');
        }
      }
    }
  });
}
