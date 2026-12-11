import 'dart:io';
import 'dart:math';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:isim_sehir_hayvan/database_helper.dart';
import 'package:isim_sehir_hayvan/database/database_manager.dart';
import 'package:isim_sehir_hayvan/database/database_runtime.dart';
import 'package:isim_sehir_hayvan/database/database_update_service.dart';
import 'package:isim_sehir_hayvan/hangman/hangman_keyboard.dart';
import 'package:isim_sehir_hayvan/hangman/hangman_solo_page.dart';
import 'package:isim_sehir_hayvan/kelime_islem/kelime_islem_solo_page.dart';
import 'package:isim_sehir_hayvan/l10n/app_localizations.dart';
import 'package:path/path.dart' as p;
import 'package:sqflite_common_ffi/sqflite_ffi.dart';

import '../tool/database/local_database_release_source.dart';

void main() {
  DatabaseManager? wordManager;
  Directory? wordCache;
  tearDownAll(() async {
    final cache = wordCache;
    if (cache == null) return;
    final path = await cache.resolveSymbolicLinks();
    if (p.dirname(path) == await Directory.systemTemp.resolveSymbolicLinks() &&
        p.basename(path).startsWith('compact-word-v96-')) {
      await Directory(path).delete(recursive: true);
    }
  });

  Future<void> openWordRound(WidgetTester tester,
      {String language = 'tr'}) async {
    await tester.runAsync(() async {
      if (wordManager == null) {
        sqfliteFfiInit();
        final release = LocalDatabaseReleaseSource('database_release/v8.8.0');
        final cache = wordCache =
            await Directory.systemTemp.createTemp('compact-word-v96-');
        wordManager = await DatabaseManager.open(
          manifest: await release.loadManifest(),
          updates: DatabaseUpdateService(
              rootPath: cache.path,
              factory: databaseFactoryFfi,
              source: release),
        );
        GameDatabaseRuntime.useDevelopmentManager(() async => wordManager!);
      }
      await tester.pumpWidget(MaterialApp(
        locale: Locale(language),
        localizationsDelegates: AppLocalizations.localizationsDelegates,
        supportedLocales: AppLocalizations.supportedLocales,
        home: KelimeIslemSoloPage(language: language, oyuncuAdi: 'Misafir'),
      ));
      final loading = find.byType(CircularProgressIndicator);
      for (var i = 0; i < 500 && loading.evaluate().isNotEmpty; i++) {
        await Future<void>.delayed(const Duration(milliseconds: 10));
        await tester.pump();
      }
    });
  }

  const labels = {
    'tr': (
      title: 'BİR KELİME BİR İŞLEM',
      word: 'BİR KELİME TURU',
      numbers: 'BİR İŞLEM TURU',
      submitWord: 'Kelimeyi Onayla',
      submitResult: 'Sonucu Onayla',
      next: 'SONRAKİ TUR',
      undo: 'Geri Al',
      noWord: 'Geçerli bir kelime kurulmadı (0 Puan). Örnek kelime: ',
      longest: 'Oluşturulabilecek En Uzun Kelimeler',
      closest: 'En yakın sonuç',
      difference: 'Fark',
      points: 'Puan',
      solution: 'Örnek Çözüm'
    ),
    'en': (
      title: 'LETTERS & NUMBERS',
      word: 'LETTERS ROUND',
      numbers: 'NUMBERS ROUND',
      submitWord: 'Confirm word',
      submitResult: 'Confirm result',
      next: 'NEXT ROUND',
      undo: 'Undo',
      noWord: 'No valid word was formed (0 points). Example word: ',
      longest: 'Longest possible words',
      closest: 'Closest result',
      difference: 'Difference',
      points: 'points',
      solution: 'Example solution'
    ),
    'de': (
      title: 'WORT UND ZAHL',
      word: 'WORTRUNDE',
      numbers: 'ZAHLENRUNDE',
      submitWord: 'Wort bestätigen',
      submitResult: 'Ergebnis bestätigen',
      next: 'NÄCHSTE RUNDE',
      undo: 'Rückgängig',
      noWord: 'Es wurde kein gültiges Wort gebildet (0 Punkte). Beispielwort: ',
      longest: 'Längste mögliche Wörter',
      closest: 'Nächstes Ergebnis',
      difference: 'Differenz',
      points: 'Punkte',
      solution: 'Beispiellösung'
    ),
    'es': (
      title: 'LETRAS Y NÚMEROS',
      word: 'RONDA DE LETRAS',
      numbers: 'RONDA DE NÚMEROS',
      submitWord: 'Confirmar palabra',
      submitResult: 'Confirmar resultado',
      next: 'SIGUIENTE RONDA',
      undo: 'Deshacer',
      noWord:
          'No se formó ninguna palabra válida (0 puntos). Palabra de ejemplo: ',
      longest: 'Palabras más largas posibles',
      closest: 'Resultado más cercano',
      difference: 'Diferencia',
      points: 'puntos',
      solution: 'Ejemplo de solución'
    ),
  };

  for (final MapEntry(key: language, value: copy) in labels.entries) {
    testWidgets('$language localizes word and number play and results',
        (tester) async {
      tester.view.devicePixelRatio = 1;
      tester.view.physicalSize = const Size(320, 568);
      addTearDown(tester.view.reset);

      await openWordRound(tester, language: language);
      expect(find.text(copy.title), findsOneWidget);
      expect(find.text(copy.word), findsOneWidget);
      expect(find.text(copy.undo), findsOneWidget);
      expect(find.text(copy.submitWord), findsOneWidget);

      if (language == 'de') {
        expect(find.text('RUNDE'), findsOneWidget);
        expect(find.text('PUNKTE'), findsOneWidget);
        expect(find.text('ZEIT'), findsOneWidget);
        expect(find.text('Bilde das längste Wort'), findsOneWidget);
        expect(find.text('Tippe auf die Buchstaben, um ein Wort zu bilden ...'),
            findsOneWidget);
        expect(find.byTooltip('Joker'), findsOneWidget);
        await tester.ensureVisible(find.text('★'));
        await tester.tap(find.text('★'));
        await tester.pumpAndSettle();
        expect(find.text('★ Jokerbuchstaben wählen'), findsOneWidget);
        for (final letter in ['Ä', 'Ö', 'Ü', 'ẞ']) {
          expect(find.text(letter), findsWidgets);
        }
        Navigator.of(tester.element(find.text('★ Jokerbuchstaben wählen')))
            .pop();
        await tester.pumpAndSettle();
      }

      await tester.ensureVisible(find.text(copy.submitWord));
      await tester.runAsync(() async {
        await tester.tap(find.text(copy.submitWord));
        await tester.pump();
        for (var i = 0;
            i < 500 && find.text(copy.longest).evaluate().isEmpty;
            i++) {
          await Future<void>.delayed(const Duration(milliseconds: 10));
          await tester.pump();
        }
      });
      final wordResult = tester.widget<Text>(find.textContaining(copy.noWord));
      expect(wordResult.data!.substring(copy.noWord.length), isNotEmpty);
      expect(find.text(copy.longest), findsOneWidget);
      expect(tester.takeException(), isNull);

      final next = find.text(copy.next);
      await tester.ensureVisible(next);
      await tester.tap(next);
      await tester.pumpAndSettle();
      expect(find.text(copy.numbers), findsOneWidget);
      expect(find.text(copy.undo), findsOneWidget);
      if (language == 'de') {
        expect(find.text('Erreiche die Zielzahl'), findsOneWidget);
        expect(find.text('ZIELZAHL'), findsOneWidget);
      }

      final numbers = tester
          .widgetList<Text>(find.descendant(
            of: find.byType(AnimatedContainer),
            matching: find.byType(Text),
          ))
          .map((text) => int.parse(text.data!));
      final closest = numbers.reduce(max);
      final target = tester
          .widgetList<Text>(find.byType(Text))
          .map((text) => int.tryParse(text.data ?? ''))
          .whereType<int>()
          .singleWhere((number) => number >= 140);
      await tester.tap(find.text(copy.submitResult));
      await tester.pumpAndSettle();
      expect(
          find.text(
              '${copy.closest}: $closest (${copy.difference}: ${target - closest} → +0 ${copy.points})'),
          findsOneWidget);
      final solution = find.textContaining('${copy.solution}: ');
      expect(tester.widget<Text>(solution).data, contains(' = '));
      for (final viewport in const [Size(320, 480), Size(1440, 900)]) {
        tester.view.physicalSize = viewport;
        await tester.pumpAndSettle();
        expect(tester.takeException(), isNull);
      }
      await tester.pumpWidget(const SizedBox.shrink());
    });
  }

  testWidgets('Hangman shows the word and every key without scrolling',
      (tester) async {
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);

    final keyboard = find.byType(HangmanKeyboard);
    await tester.runAsync(() async {
      sqfliteFfiInit();
      databaseFactory = databaseFactoryFfi;
      final data =
          await Directory.systemTemp.createTemp('hangman-classic-test-');
      final root = await Directory.systemTemp.resolveSymbolicLinks();
      final path = await data.resolveSymbolicLinks();
      await databaseFactory.setDatabasesPath(path);
      final db = await DatabaseHelper.instance.database;
      addTearDown(() async {
        await db.close();
        if (p.dirname(path) == root &&
            p.basename(path).startsWith('hangman-classic-test-')) {
          await Directory(path).delete(recursive: true);
        }
      });

      expect(await DatabaseHelper.instance.getHangmanWords(), isNotEmpty);
      await tester.pumpWidget(const MaterialApp(
        home: HangmanSoloPage(language: 'tr', oyuncuAdi: 'Misafir'),
      ));
      for (var i = 0; i < 200 && keyboard.evaluate().isEmpty; i++) {
        await Future<void>.delayed(const Duration(milliseconds: 10));
        await tester.pump();
      }
    });
    expect(find.textContaining('KATEGORİ:'), findsOneWidget);
    final keys = find.descendant(of: keyboard, matching: find.byType(InkWell));
    final wordTiles = find.descendant(
      of: find.byType(SingleChildScrollView),
      matching: find.byType(AnimatedContainer),
    );
    for (final viewport in const [
      Size(320, 480),
      Size(360, 640),
      Size(360, 900),
      Size(740, 360)
    ]) {
      tester.view.physicalSize = viewport;
      await tester.pumpAndSettle();
      expect(keys, findsNWidgets(29));
      expect(find.ancestor(of: keyboard, matching: find.byType(Scrollable)),
          findsNothing);
      final keyboardBounds = tester.getRect(keyboard);
      expect(keyboardBounds.bottom, lessThanOrEqualTo(viewport.height));
      final puzzleBounds = tester.getRect(find.byType(SingleChildScrollView));
      final wordBottom = tester.getRect(wordTiles.last).bottom;
      expect(wordBottom, lessThanOrEqualTo(puzzleBounds.bottom));
      expect(keyboardBounds.top - wordBottom, inInclusiveRange(0, 20));
      final keyRows = <double>{};
      for (var index = 0; index < 29; index++) {
        final keyBounds = tester.getRect(keys.at(index));
        expect(keyBounds.bottom, lessThan(keyboardBounds.bottom));
        keyRows.add(keyBounds.top);
      }
      expect(keyRows, hasLength(3));
      expect(tester.takeException(), isNull);
    }

    final lastKey = keys.last;
    expect(tester.widget<InkWell>(lastKey).onTap, isNotNull);
    await tester.tap(lastKey);
    await tester.pumpAndSettle();
    expect(tester.widget<InkWell>(lastKey).onTap, isNull);
    await tester.pumpWidget(const SizedBox.shrink());
  });

  testWidgets('word confirmation is sized like the letter controls',
      (tester) async {
    tester.view.devicePixelRatio = 1;
    tester.view.physicalSize = const Size(320, 568);
    addTearDown(tester.view.reset);

    await openWordRound(tester);
    await tester.pumpAndSettle();

    final submit = find.ancestor(
      of: find.text('Kelimeyi Onayla'),
      matching: find.byWidgetPredicate((widget) => widget is FilledButton),
    );
    final tile = find.ancestor(
      of: find.text('★'),
      matching: find.byType(AnimatedContainer),
    );
    expect(tester.getSize(submit).height, greaterThanOrEqualTo(44));
    expect(tester.getSize(submit).height,
        lessThanOrEqualTo(tester.getSize(tile).height));
    expect(tester.getRect(submit).top, lessThan(tester.getRect(tile).top));
    expect(tester.takeException(), isNull);
    await tester.pumpWidget(const SizedBox.shrink());
  });

  testWidgets('math confirmation fits the controls on mobile and desktop',
      (tester) async {
    tester.view.devicePixelRatio = 1;
    tester.view.physicalSize = const Size(320, 568);
    addTearDown(tester.view.reset);

    await openWordRound(tester);
    await tester.pumpAndSettle();
    await tester.runAsync(() async {
      await tester.tap(find.text('Kelimeyi Onayla'));
      await tester.pumpAndSettle();
      // Allow the real package lookup used by the results panel to finish.
      await Future<void>.delayed(const Duration(milliseconds: 80));
      await tester.pump();
    });
    final nextRound = find.text('SONRAKİ TUR');
    await tester.ensureVisible(nextRound);
    await tester.tap(nextRound);
    await tester.pumpAndSettle();

    final label = find.text('Sonucu Onayla');
    final submit = find.ancestor(
      of: label,
      matching: find.byWidgetPredicate((widget) => widget is FilledButton),
    );
    final plus = find.ancestor(
      of: find.text('+'),
      matching: find.byType(InkWell),
    );

    for (final viewport in const [Size(320, 480), Size(1440, 900)]) {
      tester.view.physicalSize = viewport;
      await tester.pumpAndSettle();

      final buttonBounds = tester.getRect(submit);
      expect(buttonBounds.height, inInclusiveRange(48, 56));
      expect(buttonBounds.bottom, lessThan(tester.getRect(plus).top));
      expect(tester.takeException(), isNull);
    }

    await tester.tap(label);
    await tester.pumpAndSettle();
    expect(label, findsNothing);
    expect(nextRound, findsOneWidget);
  });
}
