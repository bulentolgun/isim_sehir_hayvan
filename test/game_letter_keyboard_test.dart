import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:isim_sehir_hayvan/widgets/game_letter_keyboard.dart';
import 'package:isim_sehir_hayvan/wordle/wordle_engine.dart';

void main() {
  testWidgets('large submit button sits above all Turkish letter keys',
      (tester) async {
    final pressed = <String>[];
    await tester.binding.setSurfaceSize(const Size(320, 640));
    addTearDown(() => tester.binding.setSurfaceSize(null));

    await tester.pumpWidget(MaterialApp(
      home: Scaffold(
        body: Align(
          alignment: Alignment.bottomCenter,
          child: GameLetterKeyboard(
            rows: WordleEngine.turkceKlavyeSatirlari,
            onKey: pressed.add,
            keyColors: (_) =>
                (background: Colors.white, foreground: Colors.black),
            accent: Colors.green,
            dividerColor: Colors.grey,
          ),
        ),
      ),
    ));

    final submit = find.widgetWithText(FilledButton, 'GÖNDER');
    final submitBounds = tester.getRect(submit);
    expect(submitBounds.width, greaterThan(120));
    expect(submitBounds.height, greaterThan(50));
    expect(find.text('ENTER'), findsNothing);

    for (final key in WordleEngine.turkceKlavyeSatirlari.expand((row) => row)) {
      if (key == 'ENTER' || key == 'SİL') continue;
      expect(tester.getTopLeft(find.text(key)).dy,
          greaterThan(submitBounds.bottom));
    }

    await tester.tap(find.text('İ'));
    await tester.tap(find.byIcon(Icons.backspace_outlined));
    await tester.tap(submit);
    expect(pressed, ['İ', 'SİL', 'ENTER']);
    expect(tester.takeException(), isNull);
  });
}
