import 'dart:io';
import 'dart:math';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:isim_sehir_hayvan/database/database_manager.dart';
import 'package:isim_sehir_hayvan/database/database_update_service.dart';
import 'package:isim_sehir_hayvan/kelime_avi/kelime_avi_board_widget.dart';
import 'package:isim_sehir_hayvan/kelime_avi/kelime_avi_dictionary.dart';
import 'package:isim_sehir_hayvan/kelime_avi/kelime_avi_engine.dart';
import 'package:isim_sehir_hayvan/kelime_avi/kelime_avi_solo_page.dart';
import 'package:isim_sehir_hayvan/kelime_avi/kelime_avi_strings.dart';
import 'package:sqflite_common_ffi/sqflite_ffi.dart';

import '../tool/database/local_database_release_source.dart';

void main() {
  final release = LocalDatabaseReleaseSource('database_release/v8.8.0');
  late Directory temporary;
  late DatabaseManager manager;

  setUpAll(() async {
    sqfliteFfiInit();
    temporary = await Directory.systemTemp.createTemp('kelime-avi-test-');
    final manifest = await release.loadManifest();
    manager = DatabaseManager(
      manifest: manifest,
      updates: DatabaseUpdateService(
        rootPath: temporary.path,
        factory: databaseFactoryFfi,
        source: release,
      ),
    );
  });

  tearDownAll(() async {
    if (await temporary.exists()) {
      await temporary.delete(recursive: true);
    }
  });

  test('Trie solver finds adjacent words, enforces no tile reuse, and scores multipliers',
      () {
    // Reproduces the 4x4 screenshot grid:
    // İ(1) F(6,x3) İ(1) R(1)
    // İ(1) L(1)    A(1) F(6)
    // L(1) D(2)    İ(1) B(2)
    // E(1) K(1)    E(1,x3) İ(1)
    const tiles = [
      KelimeAviTile(letter: 'İ', keyLetter: 'i', points: 1),
      KelimeAviTile(letter: 'F', keyLetter: 'f', points: 6, multiplier: 3),
      KelimeAviTile(letter: 'İ', keyLetter: 'i', points: 1),
      KelimeAviTile(letter: 'R', keyLetter: 'r', points: 1),
      KelimeAviTile(letter: 'İ', keyLetter: 'i', points: 1),
      KelimeAviTile(letter: 'L', keyLetter: 'l', points: 1),
      KelimeAviTile(letter: 'A', keyLetter: 'a', points: 1),
      KelimeAviTile(letter: 'F', keyLetter: 'f', points: 6),
      KelimeAviTile(letter: 'L', keyLetter: 'l', points: 1),
      KelimeAviTile(letter: 'D', keyLetter: 'd', points: 2),
      KelimeAviTile(letter: 'İ', keyLetter: 'i', points: 1),
      KelimeAviTile(letter: 'B', keyLetter: 'b', points: 2),
      KelimeAviTile(letter: 'E', keyLetter: 'e', points: 1),
      KelimeAviTile(letter: 'K', keyLetter: 'k', points: 1),
      KelimeAviTile(letter: 'E', keyLetter: 'e', points: 1, multiplier: 3),
      KelimeAviTile(letter: 'İ', keyLetter: 'i', points: 1),
    ];

    final trie = KelimeAviTrie()
      ..insert('fal')
      ..insert('laf')
      ..insert('kale')
      ..insert('dilek')
      ..insert('aaa'); // cannot be formed without reusing 'a'

    final board = KelimeAviEngine.buildFromTiles(
      language: DatabaseLanguage.tr,
      tiles: tiles,
      trie: trie,
    );

    expect(board.validWords, containsAll(['fal', 'laf', 'dilek']));
    expect(board.validWords, isNot(contains('aaa')));
    expect(board.validWords, isNot(contains('kale'))); // K(13) not adjacent to A(6)

    // Path F(7) -> A(6) -> L(5) without x3 multiplier = 6 + 1 + 1 = 8
    expect(board.wordKeyForPath([7, 6, 5]), 'fal');
    expect(board.scorePath([7, 6, 5]), 8);

    // Path F(1, x3) -> A(6) -> L(5) with x3 multiplier = 6*3 + 1 + 1 = 20
    expect(board.wordKeyForPath([1, 6, 5]), 'fal');
    expect(board.scorePath([1, 6, 5]), 20);

    // 5-letter word gets +3 length bonus: D(2)+İ(1)+L(1)+E(1)+K(1) + 3 = 9
    expect(board.wordKeyForPath([9, 10, 5, 12, 13]), isNull); // L(5) not adj to E(12)
    expect(board.wordKeyForPath([9, 4, 8, 12, 13]), 'dilek');
    expect(board.scorePath([9, 4, 8, 12, 13]), 9);

    // 4 quarter turns return every tile to its original visual slot
    for (var i = 0; i < 16; i++) {
      expect(KelimeAviBoard.visualToBase(i, 4), i);
      expect(KelimeAviBoard.visualToBase(i, 0), i);
    }
  });

  for (final language in DatabaseLanguage.values) {
    test('${language.name} dictionary generates and round-trips rich 4x4 boards',
        () async {
      final dictionary = await KelimeAviDictionary.open(
        manager,
        KelimeAviOptions(language: language, durationSeconds: 90),
      );
      expect(dictionary.wordCount, greaterThan(40000));

      final board = dictionary.generateBoard(random: Random(42));
      expect(board.tiles, hasLength(16));
      expect(board.totalWords, greaterThanOrEqualTo(25));
      expect(board.countsByLength, isNotEmpty);

      // Shared multiplayer board round-trip yields identical valid words
      final decoded = dictionary.decodeBoard(board.toJson());
      expect(decoded, isNotNull);
      expect(decoded!.validWords, board.validWords);
      expect(decoded.countsByLength, board.countsByLength);

      // Room config serialization and validation
      final room = {
        'oyunTuru': KelimeAviRoomConfig.gameType,
        'odaDili': language.name,
        KelimeAviRoomConfig.field: dictionary.config.toJson(),
        KelimeAviRoomConfig.verifiedField: {
          'Ali': dictionary.config.identity,
          'Ayse': dictionary.config.identity,
        },
      };
      expect(KelimeAviRoomConfig.read(room).identity, dictionary.config.identity);
      expect(dictionary.config.allowsPlay(room, ['Ali', 'Ayse']), isTrue);
      expect(dictionary.config.allowsPlay(room, ['Ali', 'Veli']), isFalse);
    });
  }

  test('KelimeAviStrings provides non-empty localized text in all 4 languages',
      () {
    for (final lang in DatabaseLanguage.values) {
      final s = KelimeAviStrings(lang);
      expect(s.title, isNotEmpty);
      expect(s.cardDescription, isNotEmpty);
      expect(s.soloButton, isNotEmpty);
      expect(s.friendsButton, isNotEmpty);
      expect(s.howToPlayBody, isNotEmpty);
    }
  });

  testWidgets('KelimeAviSoloPage renders 4x4 board, multipliers and length bar',
      (tester) async {
    final dictionary = (await tester.runAsync(
      () => KelimeAviDictionary.open(
        manager,
        const KelimeAviOptions(
          language: DatabaseLanguage.tr,
          durationSeconds: 60,
        ),
      ),
    ))!;

    await tester.pumpWidget(
      MaterialApp(
        locale: const Locale('tr'),
        home: KelimeAviSoloPage(
          oyuncuAdi: 'Misafir',
          dictionary: dictionary,
        ),
      ),
    );
    await tester.pump();

    expect(find.byType(KelimeAviBoardWidget), findsOneWidget);
    expect(find.byType(KelimeAviTopBar), findsOneWidget);
    expect(find.byType(KelimeAviLengthCountsBar), findsOneWidget);
    expect(find.text('60'), findsOneWidget);
    expect(find.text('x3'), findsWidgets);

    // Tap rotate button
    await tester.tap(find.byIcon(Icons.refresh_rounded));
    await tester.pump();

    // Dispose page so periodic countdown timer cancels cleanly.
    await tester.pumpWidget(const SizedBox.shrink());
  });

  testWidgets('KelimeAviBoardWidget does not clip 4th row under Android status bar padding',
      (tester) async {
    final dictionary = (await tester.runAsync(
      () => KelimeAviDictionary.open(
        manager,
        const KelimeAviOptions(
          language: DatabaseLanguage.tr,
          durationSeconds: 60,
        ),
      ),
    ))!;

    await tester.pumpWidget(
      MaterialApp(
        locale: const Locale('tr'),
        home: MediaQuery(
          data: const MediaQueryData(
            size: Size(360, 780),
            padding: EdgeInsets.only(top: 48, bottom: 24),
          ),
          child: KelimeAviSoloPage(
            oyuncuAdi: 'Test',
            dictionary: dictionary,
          ),
        ),
      ),
    );
    await tester.pump();

    final grid = tester.widget<GridView>(find.byType(GridView));
    expect(grid.padding, EdgeInsets.zero);

    final boardRect = tester.getRect(find.byType(KelimeAviBoardWidget));
    final gridRect = tester.getRect(find.byType(GridView));
    expect(gridRect.top, greaterThanOrEqualTo(boardRect.top));
    expect(gridRect.bottom, lessThanOrEqualTo(boardRect.bottom));

    // Verify all 16 tile cards fit completely inside the GridView bounds.
    final tiles = find.descendant(
      of: find.byType(GridView),
      matching: find.byType(AnimatedScale),
    );
    expect(tiles, findsNWidgets(16));
    for (var i = 0; i < 16; i++) {
      final tileRect = tester.getRect(tiles.at(i));
      expect(tileRect.bottom, lessThanOrEqualTo(gridRect.bottom + 0.5),
          reason: 'Tile $i must not be clipped at the bottom');
    }

    await tester.pumpWidget(const SizedBox.shrink());
  });
}
