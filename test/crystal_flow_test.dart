import 'dart:math';

import 'package:audioplayers/audioplayers.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:isim_sehir_hayvan/crystal_flow/crystal_flow_art.dart';
import 'package:isim_sehir_hayvan/crystal_flow/crystal_flow_game.dart';
import 'package:isim_sehir_hayvan/crystal_flow/crystal_flow_leaderboard_page.dart';
import 'package:isim_sehir_hayvan/crystal_flow/crystal_flow_scores.dart';
import 'package:isim_sehir_hayvan/database/database_manifest.dart';
import 'package:isim_sehir_hayvan/game_selection_page.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  test('difficulty changes the board and how quickly pieces fall', () {
    final easy = CrystalFlowGame(CrystalDifficulty.easy, random: Random(0));
    final medium = CrystalFlowGame(CrystalDifficulty.medium, random: Random(0));
    final hard = CrystalFlowGame(CrystalDifficulty.hard, random: Random(0));

    expect([easy.columns, medium.columns, hard.columns], [9, 8, 7]);
    expect([easy.rows, medium.rows, hard.rows], [12, 13, 14]);
    expect(easy.tick(400), isFalse);
    expect(medium.tick(400), isFalse);
    expect(hard.tick(400), isTrue);
    expect(medium.tick(200), isTrue);
    expect(easy.tick(500), isTrue);
  });

  test('straight, L and T shapes spawn with at most two rows', () {
    final game = CrystalFlowGame(CrystalDifficulty.easy, random: Random(0));
    final shapes = <CrystalShape>{};

    for (var i = 0; i < CrystalShape.values.length; i++) {
      shapes.add(game.activeShape);
      expect(game.activeCells.map((cell) => cell.y),
          everyElement(inInclusiveRange(0, 1)));
      expect(game.nextShape.cells.map((cell) => cell.y),
          everyElement(inInclusiveRange(0, 1)));

      final column = (i % 3) * 3;
      var left = game.activeCells.map((cell) => cell.x).reduce(min);
      while (left != column) {
        final direction = left < column ? 1 : -1;
        expect(game.move(direction), isTrue);
        left += direction;
      }
      expect(game.hardDrop(), isTrue);
    }

    expect(shapes, {
      CrystalShape.pair,
      CrystalShape.beam,
      CrystalShape.bend,
      CrystalShape.hook,
      CrystalShape.peak,
    });
  });

  test(
      'rotation stays inside the board and hard drop matches the landing guide',
      () {
    final game = CrystalFlowGame(CrystalDifficulty.easy, random: Random(2));
    while (game.move(-1)) {}
    expect(game.activeCells.map((cell) => cell.x).reduce(min), 0);
    while (game.move(1)) {}
    expect(game.rotate(), isTrue);
    expect(
        game.activeCells.every((cell) => cell.x >= 0 && cell.x < game.columns),
        isTrue);

    final landing = game.landingCells.toList();
    final shape = game.activeShape;
    final next = game.nextShape;
    expect(game.hardDrop(), isTrue);
    for (final cell in landing) {
      expect(game.cellAt(cell.x, cell.y), shape);
    }
    expect(game.activeShape, next);
    expect(game.score, greaterThan(0));
  });

  test('a full row disappears and the tiles above it fall', () {
    final seed = Iterable.generate(5000).firstWhere((seed) {
      final game =
          CrystalFlowGame(CrystalDifficulty.easy, random: Random(seed));
      return game.activeShape == CrystalShape.peak &&
          game.nextShape == CrystalShape.hook &&
          game.hardDrop() &&
          game.nextShape == CrystalShape.beam;
    });
    final game = CrystalFlowGame(CrystalDifficulty.easy, random: Random(seed));
    for (final column in [0, 3, 6]) {
      final start = game.activeCells.map((cell) => cell.x).reduce(min);
      for (var offset = start; offset != column;) {
        final move = offset < column ? 1 : -1;
        expect(game.move(move), isTrue);
        offset += move;
      }
      game.hardDrop();
    }

    expect(game.lines, 1);
    expect(game.streak, 1);
    expect(game.clearedRows, [game.rows - 1]);
    expect(game.cellAt(1, game.rows - 1), CrystalShape.peak);
    expect(game.cellAt(6, game.rows - 1), isNull);
    expect(game.score, greaterThanOrEqualTo(120));
  });

  test('gravity gives a piece time to move before it locks', () {
    final game = CrystalFlowGame(CrystalDifficulty.hard, random: Random(3));
    while (game.softDrop()) {}
    expect(game.tick(359), isFalse);
    expect(game.placements, 0);
    expect(game.tick(1), isTrue);
    expect(game.placements, 1);
  });

  testWidgets(
      'the game card opens the selected mode and plays on a narrow screen',
      (tester) async {
    SharedPreferences.setMockInitialValues({});
    final audioCalls = _mockAudio(tester);
    await tester.binding.setSurfaceSize(const Size(360, 640));
    addTearDown(() => tester.binding.setSurfaceSize(null));

    await tester.pumpWidget(const MaterialApp(
      locale: Locale('tr'),
      supportedLocales: [Locale('tr')],
      localizationsDelegates: GlobalMaterialLocalizations.delegates,
      home: GameSelectionPage(
          oyuncuAdi: 'Deniz', yuzIndex: 0, aksesuarIndex: 0, renkIndex: 0),
    ));
    await tester.ensureVisible(find.text('Kristal Akışı'));
    await tester.tap(find.text('Kristal Akışı'));
    await tester.pumpAndSettle();

    expect(find.text('Kolay'), findsOneWidget);
    expect(find.text('Orta'), findsOneWidget);
    expect(find.text('Zor'), findsOneWidget);
    expect(audioCalls, isEmpty);
    await tester.ensureVisible(find.text('Zor'));
    await tester.tap(find.text('Zor'));
    await tester.ensureVisible(find.text('Liderlik Tablosu'));
    await tester.tap(find.text('Liderlik Tablosu'));
    await tester.pumpAndSettle();
    expect(find.text('Sıralama yüklenemedi.'), findsOneWidget);
    expect(
        tester
            .widget<ChoiceChip>(find.widgetWithText(ChoiceChip, 'Zor'))
            .selected,
        isTrue);
    await tester.tap(find.byType(BackButton));
    await tester.pumpAndSettle();

    await tester.ensureVisible(find.text('Oyunu Başlat'));
    await tester.tap(find.text('Oyunu Başlat'));
    await tester.pump();
    expect(audioCalls.map((call) => call.method), contains('resume'));
    expect(
        audioCalls
            .singleWhere((call) => call.method == 'setReleaseMode')
            .arguments['releaseMode'],
        'ReleaseMode.loop');

    final board = find.byWidgetPredicate((widget) =>
        widget is CustomPaint &&
        widget.painter is CrystalMosaic &&
        (widget.painter! as CrystalMosaic).rows == CrystalDifficulty.hard.rows);
    expect(board, findsOneWidget);
    final size = tester.getSize(board);
    final cellSize = size.width / CrystalDifficulty.hard.columns;
    expect(cellSize, closeTo(size.height / CrystalDifficulty.hard.rows, .01));
    expect(cellSize, greaterThan(28));
    List<CrystalTile> tiles() =>
        (tester.widget<CustomPaint>(board).painter! as CrystalMosaic).tiles;
    final left = tiles().map((tile) => tile.x).reduce(min);
    await tester.sendKeyEvent(LogicalKeyboardKey.arrowLeft);
    await tester.pump();
    expect(tiles().map((tile) => tile.x).reduce(min), left - 1);

    await tester.tap(find.byTooltip('Duraklat'));
    await tester.pump();
    expect(find.text('Oyun duraklatıldı'), findsOneWidget);
    expect(
        audioCalls
            .lastWhere((call) => call.method != 'getCurrentPosition')
            .method,
        'pause');
    final frozen = tiles().toList();
    await tester.pump(const Duration(seconds: 2));
    expect(tiles(), frozen);
    await tester.tap(find.text('Devam Et'));
    await tester.pump();
    final preferences = await SharedPreferences.getInstance();
    await tester.tap(find.byTooltip('Müziği kapat'));
    await tester.pump();
    expect(preferences.getBool('crystal_flow_music_enabled'), isFalse);
    await tester.tap(find.byTooltip('Müziği aç'));
    await tester.pump();
    expect(preferences.getBool('crystal_flow_music_enabled'), isTrue);
    final beforeDrop = tiles().length;
    await tester.sendKeyEvent(LogicalKeyboardKey.space);
    await tester.pump();
    expect(tiles().length, greaterThan(beforeDrop));

    for (var i = 0; i < 25 && find.text('Oyun Bitti').evaluate().isEmpty; i++) {
      await tester.tap(find.byTooltip('Hemen düşür'));
      await tester.pump();
    }
    expect(find.text('Oyun Bitti'), findsOneWidget);
    expect(preferences.getInt('crystal_flow_best_hard'), greaterThan(0));
    expect(preferences.getInt('crystal_flow_best_easy'), isNull);
    expect(
        audioCalls
            .map((call) => call.method)
            .where((method) => method == 'resume' || method == 'pause'),
        ['resume', 'pause', 'resume', 'pause', 'resume', 'pause']);

    await tester.tap(find.byTooltip('Liderlik Tablosu'));
    await tester.pumpAndSettle();
    expect(find.text('Cihaz rekorun'), findsOneWidget);
    expect(find.text('${preferences.getInt('crystal_flow_best_hard')}'),
        findsOneWidget);
    await tester.tap(find.byType(BackButton));
    await tester.pumpAndSettle();

    await tester.tap(find.text('Zorluk Değiştir'));
    await tester.pumpAndSettle();
    expect(find.text('Oyunu Başlat'), findsOneWidget);
    await tester.pumpWidget(const SizedBox.shrink());
    await tester.pump();
    expect(audioCalls.map((call) => call.method), contains('release'));
    expect(tester.takeException(), isNull);
  });

  testWidgets('leaderboard filters scores and retries a failed read',
      (tester) async {
    await tester.binding.setSurfaceSize(const Size(320, 600));
    addTearDown(() => tester.binding.setSurfaceSize(null));
    final scores = _TestScores();
    await tester.pumpWidget(MaterialApp(
      locale: const Locale('en'),
      home: CrystalFlowLeaderboardPage(
        scores: scores,
        initialDifficulty: CrystalDifficulty.hard,
        deviceRecords: const {CrystalDifficulty.hard: 1250},
      ),
    ));
    await tester.pumpAndSettle();
    expect(find.text('1,250'), findsOneWidget);
    // Pinned top banner + leaderboard row both show the player's name and rank.
    expect(find.text('Deniz'), findsWidgets);
    expect(find.text('Your rank: #1 · English'), findsOneWidget);
    expect(find.text('You'), findsOneWidget);

    await tester.tap(find.text('Easy'));
    await tester.pumpAndSettle();
    expect(find.text('No scores yet for this difficulty.'), findsOneWidget);
    expect(find.text('No score yet in English'), findsOneWidget);

    await tester.tap(find.text('Medium'));
    await tester.pumpAndSettle();
    expect(find.text('Could not load the leaderboard.'), findsOneWidget);
    scores.failMedium = false;
    await tester.tap(find.text('Try again'));
    await tester.pumpAndSettle();
    expect(find.text('Ece'), findsOneWidget);
    expect(find.text('You'), findsNothing);
    expect(tester.takeException(), isNull);
  });
}

class _TestScores extends CrystalFlowScores {
  _TestScores() : super('Deniz', language: DatabaseLanguage.en);

  bool failMedium = true;

  @override
  String get playerId => 'deniz';

  @override
  Future<void> syncPendingScores() async {}

  @override
  Future<({int? rank, int score})> lookupPlayerStanding(
          CrystalDifficulty difficulty) async =>
      switch (difficulty) {
        CrystalDifficulty.hard => (rank: 1, score: 1200),
        _ => (rank: null, score: 0),
      };

  @override
  Stream<List<CrystalScore>> watch(CrystalDifficulty difficulty) async* {
    if (difficulty == CrystalDifficulty.medium && failMedium) {
      throw StateError('Read failed');
    }
    yield switch (difficulty) {
      CrystalDifficulty.easy => [],
      CrystalDifficulty.medium => [
          (playerId: 'ece', name: 'Ece', points: 200, rank: 1),
        ],
      CrystalDifficulty.hard => [
          (playerId: 'deniz', name: 'Deniz', points: 1200, rank: 1),
        ],
    };
  }
}

List<MethodCall> _mockAudio(WidgetTester tester) {
  final originalCache = AudioCache.instance;
  AudioCache.instance = _TestAudioCache();
  addTearDown(() => AudioCache.instance = originalCache);

  final calls = <MethodCall>[];
  final messenger = tester.binding.defaultBinaryMessenger;
  const channel = 'xyz.luan/audioplayers';
  messenger.setMockMethodCallHandler(
      const MethodChannel('$channel.global'), (_) async => null);
  messenger.setMockStreamHandler(const EventChannel('$channel.global/events'),
      MockStreamHandler.inline(onListen: (_, __) {}));
  late MockStreamHandlerEventSink playerEvents;
  messenger.setMockMethodCallHandler(const MethodChannel(channel),
      (call) async {
    calls.add(call);
    if (call.method == 'create') {
      final playerId = call.arguments['playerId'];
      messenger.setMockStreamHandler(EventChannel('$channel/events/$playerId'),
          MockStreamHandler.inline(onListen: (_, events) {
        playerEvents = events;
      }));
    } else if (call.method == 'setSourceUrl') {
      playerEvents.success({'event': 'audio.onPrepared', 'value': true});
    }
    return null;
  });
  return calls;
}

class _TestAudioCache extends AudioCache {
  @override
  Future<String> loadPath(String fileName) async => fileName;
}
