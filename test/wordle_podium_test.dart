import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:isim_sehir_hayvan/wordle/wordle_podium_view.dart';
import 'package:isim_sehir_hayvan/wordle/wordle_text.dart';

void main() {
  test('WordlePlayerStanding sorts by score, then wins, then name', () {
    final rankings = WordlePlayerStanding.buildRankings(
      players: const ['Can', 'Ayse', 'Burak', 'Deniz'],
      totalScores: const {'Can': 160, 'Ayse': 240, 'Burak': 160, 'Deniz': 80},
      winsCount: const {'Can': 1, 'Ayse': 3, 'Burak': 2, 'Deniz': 1},
    );

    expect(
      rankings.map((s) => (s.name, s.score, s.wins)).toList(),
      [
        ('Ayse', 240, 3),
        ('Burak', 160, 2),
        ('Can', 160, 1),
        ('Deniz', 80, 1),
      ],
    );
  });

  test('WordleRoundSummary parses and orders 5 rounds', () {
    final history = WordleRoundSummary.parseList([
      {'round': 5, 'word': 'KİTAP', 'winner': 'Ayse', 'score': 90},
      {'round': 1, 'word': 'KALEM', 'winner': 'Ali', 'score': 100},
      {'round': 3, 'word': 'BAHÇE', 'winner': '', 'score': 0},
    ]);

    expect(history.map((r) => (r.round, r.word, r.winner)), [
      (1, 'KALEM', 'Ali'),
      (3, 'BAHÇE', ''),
      (5, 'KİTAP', 'Ayse'),
    ]);
  });

  testWidgets('WordleFinalPodiumView renders champion, podium, standings and 5-round recap',
      (tester) async {
    var exited = false;
    final standings = WordlePlayerStanding.buildRankings(
      players: const ['Ayse', 'Burak', 'Can', 'Deniz'],
      totalScores: const {'Ayse': 280, 'Burak': 190, 'Can': 120, 'Deniz': 60},
      winsCount: const {'Ayse': 3, 'Burak': 1, 'Can': 1, 'Deniz': 0},
    );
    const history = [
      WordleRoundSummary(round: 1, word: 'KALEM', winner: 'Ayse', score: 100),
      WordleRoundSummary(round: 2, word: 'BAHÇE', winner: 'Burak', score: 190),
      WordleRoundSummary(round: 3, word: 'KİTAP', winner: 'Ayse', score: 90),
      WordleRoundSummary(round: 4, word: 'DENİZ', winner: 'Can', score: 120),
      WordleRoundSummary(round: 5, word: 'ÇİÇEK', winner: 'Ayse', score: 90),
    ];

    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: WordleFinalPodiumView(
            standings: standings,
            roundHistory: history,
            currentPlayer: 'Burak',
            totalRounds: 5,
            lastSecretWord: 'ÇİÇEK',
            text: const WordleText('tr'),
            onExit: () => exited = true,
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();

    expect(find.text('5 TUR TAMAMLANDI'), findsOneWidget);
    expect(find.text('Şampiyon: Ayse'), findsOneWidget);
    expect(find.text('Final Sıralaması'), findsOneWidget);
    expect(find.text('SEN'), findsOneWidget);
    expect(find.text('🥇'), findsWidgets);
    expect(find.text('🥈'), findsWidgets);
    expect(find.text('🥉'), findsWidgets);

    await tester.scrollUntilVisible(
      find.text('Menüye Dön'),
      200,
      scrollable: find.byType(Scrollable).first,
    );
    await tester.ensureVisible(find.text('Menüye Dön'));
    await tester.pumpAndSettle();
    expect(find.text('Tur Özeti'), findsOneWidget);
    expect(find.text('KALEM'), findsOneWidget);

    await tester.tap(find.text('Menüye Dön'));
    expect(exited, isTrue);
  });
}
