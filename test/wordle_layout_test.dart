import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:isim_sehir_hayvan/services/sozluk_service.dart';
import 'package:isim_sehir_hayvan/widgets/game_letter_keyboard.dart';
import 'package:isim_sehir_hayvan/wordle/wordle_board.dart';
import 'package:isim_sehir_hayvan/wordle/wordle_engine.dart';
import 'package:isim_sehir_hayvan/wordle/wordle_solo_page.dart';

void main() {
  testWidgets('all six solo rows stay above the compact keyboard',
      (tester) async {
    await tester.runAsync(() => SozlukService().database);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);

    await tester.pumpWidget(const MaterialApp(
      home: WordleSoloPage(oyuncuAdi: 'Misafir'),
    ));

    for (final viewport in const [
      Size(320, 568),
      Size(360, 640),
      Size(740, 360)
    ]) {
      tester.view.physicalSize = viewport;
      await tester.pumpAndSettle();
      _expectVisibleBoard(tester, viewport.height);
      expect(tester.getSize(find.widgetWithText(FilledButton, 'GÖNDER')).height,
          lessThanOrEqualTo(40));
    }

    tester.view.physicalSize = const Size(320, 568);
    await tester.pumpAndSettle();
    await tester.tap(find.widgetWithText(FilledButton, 'GÖNDER'));
    await tester.pumpAndSettle();
    expect(find.text('Lütfen 5 harfli bir kelime girin.'), findsOneWidget);
    _expectVisibleBoard(tester, 568);

    await tester.tap(find.text('Ş'));
    await tester.pumpAndSettle();
    expect(
        find.descendant(of: find.byType(WordleBoard), matching: find.text('Ş')),
        findsOneWidget);
  });

  testWidgets('a sixth guess and feedback fit below an arena header',
      (tester) async {
    const viewport = Size(320, 480);
    tester.view.devicePixelRatio = 1;
    tester.view.physicalSize = viewport;
    addTearDown(tester.view.reset);

    await tester.pumpWidget(MaterialApp(
      home: Scaffold(
        appBar: AppBar(title: const Text('Wordle Arena')),
        body: Column(children: [
          const SizedBox(height: 56),
          Expanded(
            child: WordleBoard(
              guesses: const ['ELMAS', 'KİRAZ', 'KALEM', 'SİLAH', 'ÇİLEK'],
              evaluations: List.generate(
                  5, (_) => WordleEngine.deseniDurumlaraCevir('01120')),
              draft: 'BİBER',
              feedback: const Text('Sözlükte bulunamadı.'),
            ),
          ),
          GameLetterKeyboard(
            compact: true,
            rows: WordleEngine.turkceKlavyeSatirlari,
            onKey: (_) {},
            keyColors: (_) =>
                (background: Colors.white, foreground: Colors.black),
            accent: Colors.green,
            dividerColor: Colors.grey,
          ),
        ]),
      ),
    ));

    _expectVisibleBoard(tester, viewport.height);
    expect(find.text('Sözlükte bulunamadı.'), findsOneWidget);
    expect(find.descendant(of: _tiles().at(25), matching: find.text('B')),
        findsOneWidget);
  });
}

Finder _tiles() => find.descendant(
      of: find.byType(WordleBoard),
      matching: find.byType(AnimatedContainer),
    );

void _expectVisibleBoard(WidgetTester tester, double screenHeight) {
  final keyboard = tester.getRect(find.byType(GameLetterKeyboard));
  final board = tester.getRect(find.byType(WordleBoard));
  expect(_tiles(), findsNWidgets(30));
  for (var row = 0; row < 6; row++) {
    final tile = tester.getRect(_tiles().at(row * 5));
    expect(tile.top, greaterThanOrEqualTo(board.top));
    expect(tile.bottom, lessThan(keyboard.top));
    expect(tile.height, greaterThan(16));
  }
  expect(keyboard.bottom, lessThanOrEqualTo(screenHeight));
  expect(tester.takeException(), isNull);
}
