import 'dart:math';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:isim_sehir_hayvan/database/database_manifest.dart';
import 'package:isim_sehir_hayvan/dx_ball/dx_ball_engine.dart';
import 'package:isim_sehir_hayvan/dx_ball/dx_ball_leaderboard_page.dart';
import 'package:isim_sehir_hayvan/dx_ball/dx_ball_levels.dart';
import 'package:isim_sehir_hayvan/dx_ball/dx_ball_page.dart';
import 'package:isim_sehir_hayvan/dx_ball/dx_ball_scores.dart';
import 'package:isim_sehir_hayvan/dx_ball/dx_ball_strings.dart';
import 'package:isim_sehir_hayvan/l10n/app_localizations.dart';
import 'package:isim_sehir_hayvan/services/game_leaderboard.dart';
import 'package:isim_sehir_hayvan/widgets/leaderboard_player_rank_banner.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  setUp(() {
    SharedPreferences.setMockInitialValues({});
  });

  group('DxBallLevels & Localization', () {
    test('provides 24 valid 10-column geometric levels with destructible bricks',
        () {
      expect(DxBallLevels.all.length, 24);
      for (var i = 0; i < DxBallLevels.all.length; i++) {
        final level = DxBallLevels.all[i];
        expect(level.number, i + 1);
        expect(level.grid, isNotEmpty);
        var destructible = 0;
        for (final row in level.grid) {
          expect(row.length, DxBallLevels.columns,
              reason: 'Level ${level.number} row must have 10 columns');
          for (final cell in row) {
            expect(cell, inInclusiveRange(0, 5));
            if (cell >= 1 && cell <= 4) destructible++;
          }
        }
        expect(destructible, greaterThan(0),
            reason: 'Level ${level.number} must contain destructible bricks');
      }
      expect(DxBallLevels.all.last.baseSpeed,
          greaterThan(DxBallLevels.all.first.baseSpeed));
    });

    test('localizes Tuğla Kırıcı title across TR, EN, DE, ES', () {
      expect(DxBallStrings.fromCode('tr').title, 'Tuğla Kırıcı');
      expect(DxBallStrings.fromCode('en').title, 'Brick Breaker');
      expect(DxBallStrings.fromCode('de').title, 'Steinbrecher');
      expect(DxBallStrings.fromCode('es').title, 'Rompeladrillos');
    });
  });

  group('DxBallEngine physics & mechanics', () {
    test('bounces ball dynamically based on paddle hit offset', () {
      final engine = DxBallEngine(levelIndex: 0, random: Random(7));
      engine.paddleX = 0.5;

      // Left edge -> bounces left and up
      final leftBall = DxBall(x: 0.40, y: 1.25, vx: 0, vy: 0.8);
      engine.bounceOffPaddle(leftBall);
      expect(leftBall.vx, lessThan(-0.3));
      expect(leftBall.vy, lessThan(0));

      // Center -> bounces straight up
      final centerBall = DxBall(x: 0.50, y: 1.25, vx: 0.4, vy: 0.8);
      engine.bounceOffPaddle(centerBall);
      expect(centerBall.vx.abs(), lessThan(0.001));
      expect(centerBall.vy, lessThan(0));

      // Right edge -> bounces right and up
      final rightBall = DxBall(x: 0.60, y: 1.25, vx: 0, vy: 0.8);
      engine.bounceOffPaddle(rightBall);
      expect(rightBall.vx, greaterThan(0.3));
      expect(rightBall.vy, lessThan(0));
    });

    test('armored brick absorbs hit and explosive brick triggers 3x3 blast + shake',
        () {
      final engine = DxBallEngine(levelIndex: 1, random: Random(11));
      engine.status = DxGameStatus.playing;

      final armored = engine.bricks.lastWhere((b) => b.type == 2);
      // Clear any brick directly beneath so the ball bounces cleanly into open space
      engine.bricks.removeWhere(
        (b) => b != armored && b.col == armored.col && b.row > armored.row,
      );
      expect(armored.hp, 2);

      // Position ball right below armored brick moving upward
      engine.balls
        ..clear()
        ..add(DxBall(
          x: armored.centerX,
          y: armored.bottom + DxBallEngine.ballRadius - 0.001,
          vx: 0,
          vy: -0.8,
        ));
      engine.step(0.016);
      expect(armored.hp, 1);
      expect(armored.alive, isTrue);
      expect(engine.pendingSounds, contains(DxSoundEvent.armor));

      // Now test explosive brick (type 4) on Level 3 (index 2)
      final bombEngine = DxBallEngine(levelIndex: 2, random: Random(12));
      bombEngine.status = DxGameStatus.playing;
      final bomb = bombEngine.bricks.firstWhere((b) => b.explosive);
      final beforeCount = bombEngine.remainingBricks;

      bombEngine.balls
        ..clear()
        ..add(DxBall(
          x: bomb.centerX,
          y: bomb.bottom + DxBallEngine.ballRadius - 0.001,
          vx: 0,
          vy: -0.8,
        ));
      bombEngine.step(0.016);

      expect(bomb.alive, isFalse);
      expect(bombEngine.shakeTimer, greaterThan(0));
      expect(bombEngine.particles, isNotEmpty);
      expect(bombEngine.pendingSounds, contains(DxSoundEvent.explode));
      expect(bombEngine.remainingBricks, lessThan(beforeCount - 1));
    });

    test('all 5 power-ups apply their expected effects', () {
      final engine = DxBallEngine(levelIndex: 0, random: Random(1));
      engine.launchBall();

      // 1. Wide paddle
      engine.applyPowerUp(DxPowerUpType.widePaddle);
      expect(engine.isWide, isTrue);
      expect(engine.paddleWidth, DxBallEngine.widePaddleWidth);

      // 2. Narrow paddle (+50 bonus)
      final scoreBefore = engine.score;
      engine.applyPowerUp(DxPowerUpType.narrowPaddle);
      expect(engine.isNarrow, isTrue);
      expect(engine.paddleWidth, DxBallEngine.narrowPaddleWidth);
      expect(engine.score, scoreBefore + 50);

      // 3. Multi-Ball (triples ball count)
      expect(engine.balls.length, 1);
      engine.applyPowerUp(DxPowerUpType.multiBall);
      expect(engine.balls.length, 3);

      // 4. Fireball passes straight through destructible brick without bouncing
      engine.applyPowerUp(DxPowerUpType.fireball);
      expect(engine.hasFireball, isTrue);
      final target = engine.bricks.firstWhere((b) => !b.indestructible && b.alive);
      engine.balls
        ..clear()
        ..add(DxBall(
          x: target.centerX,
          y: target.bottom + DxBallEngine.ballRadius - 0.001,
          vx: 0,
          vy: -0.85,
        ));
      engine.step(0.016);
      expect(target.alive, isFalse);
      expect(engine.balls.first.vy, lessThan(0),
          reason: 'Fireball must not bounce back off destructible brick');

      // 5. Laser fires twin bolts and destroys overhead bricks
      engine.applyPowerUp(DxPowerUpType.laser);
      expect(engine.hasLaser, isTrue);
      engine.step(0.03);
      engine.step(0.03);
      expect(engine.lasers.length, greaterThanOrEqualTo(2));
    });
  });

  group('DxBallScores & Per-Language Leaderboard', () {
    test('uses distinct Firestore collection per language', () {
      final names = DatabaseLanguage.values
          .map((l) => GameLeaderboard.dxBall.collectionName(l))
          .toSet();
      expect(names, {
        'dx_ball_skorlari_tr',
        'dx_ball_skorlari_en',
        'dx_ball_skorlari_de',
        'dx_ball_skorlari_es',
      });
    });

    test('normalizes player IDs and merges duplicate player names by summing score',
        () {
      expect(DxBallScores.normalizedPlayerId(''), isNull);
      expect(DxBallScores.normalizedPlayerId('Misafir'), isNull);
      expect(DxBallScores.normalizedPlayerId('  Ayşe  '), 'ayşe');

      final ranked = DxBallScores.deduplicateAndRank([
        (docId: 'a', name: 'Ali', points: 400, maxLevel: 2, totalStars: 5),
        (docId: 'b', name: 'ali', points: 600, maxLevel: 4, totalStars: 10),
        (docId: 'c', name: 'Zeynep', points: 900, maxLevel: 3, totalStars: 8),
      ]);

      expect(ranked.length, 2);
      expect(ranked[0].name, 'Ali');
      expect(ranked[0].points, 1000);
      expect(ranked[0].maxLevel, 4);
      expect(ranked[0].totalStars, 10);
      expect(ranked[0].rank, 1);
      expect(ranked[1].name, 'Zeynep');
      expect(ranked[1].rank, 2);
    });

    test('persists level unlock and best stars in SharedPreferences', () async {
      final p0 = await DxBallScores.loadProgress();
      expect(p0.unlockedLevel, 1);
      expect(p0.totalStars, 0);

      final p1 = await DxBallScores.recordLevelClear(1, 2);
      expect(p1.unlockedLevel, 2);
      expect(p1.starsFor(1), 2);

      // Replaying with fewer stars should keep higher star rating
      final p2 = await DxBallScores.recordLevelClear(1, 1);
      expect(p2.starsFor(1), 2);
      expect(p2.unlockedLevel, 2);

      // Replaying with 3 stars upgrades it
      final p3 = await DxBallScores.recordLevelClear(1, 3);
      expect(p3.starsFor(1), 3);
      expect(p3.totalStars, 3);
    });
  });

  group('DxBallPage & DxBallLeaderboardPage widgets', () {
    testWidgets('renders 24-level selector, enters level 1, pauses, and opens leaderboard',
        (tester) async {
      await tester.pumpWidget(
        const MaterialApp(
          locale: Locale('tr'),
          supportedLocales: AppLocalizations.supportedLocales,
          localizationsDelegates: AppLocalizations.localizationsDelegates,
          home: DxBallPage(oyuncuAdi: 'Mehmet'),
        ),
      );
      await tester.pumpAndSettle();

      expect(find.text('Tuğla Kırıcı'), findsWidgets);
      expect(find.text('24 Bölüm'), findsOneWidget);

      // Open leaderboard and verify pinned player rank banner
      await tester.tap(find.byIcon(Icons.emoji_events_rounded).first);
      await tester.pumpAndSettle();

      expect(find.byType(DxBallLeaderboardPage), findsOneWidget);
      expect(find.byType(PlayerRankBannerCard), findsOneWidget);
      expect(find.text('Mehmet'), findsOneWidget);

      // Navigate back to level selector
      await tester.tap(find.byType(BackButton));
      await tester.pumpAndSettle();

      // Start level 1
      await tester.tap(find.byIcon(Icons.play_arrow_rounded).first);
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 50));

      expect(find.text('Bölüm 1'), findsOneWidget);
      expect(find.text('Topu fırlatmak için dokun veya kaydır'), findsOneWidget);

      // Tap canvas to launch ball
      await tester.tap(find.byType(GestureDetector).last);
      await tester.pump(const Duration(milliseconds: 50));

      // Pause game
      await tester.tap(find.byIcon(Icons.pause_rounded));
      await tester.pump();
      expect(find.text('Oyun Duraklatıldı'), findsOneWidget);

      // Clean dispose so active Ticker cancels cleanly
      await tester.pumpWidget(const SizedBox.shrink());
      await tester.pump();
    });
  });
}
