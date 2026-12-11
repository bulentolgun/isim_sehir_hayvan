import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:isim_sehir_hayvan/crystal_flow/crystal_flow_scores.dart';
import 'package:isim_sehir_hayvan/database/database_manifest.dart';
import 'package:isim_sehir_hayvan/services/game_leaderboard.dart';
import 'package:isim_sehir_hayvan/widgets/leaderboard_player_rank_banner.dart';

void main() {
  test('every non-İsim-Şehir game uses a distinct leaderboard collection per language',
      () {
    final collections = <String>{};
    for (final game in GameLeaderboard.values) {
      for (final lang in DatabaseLanguage.values) {
        final name = game.collectionName(lang);
        expect(name, endsWith('_${lang.name}'));
        expect(collections.add(name), isTrue,
            reason: 'Duplicate collection $name');
      }
    }
    expect(collections,
        hasLength(GameLeaderboard.values.length * DatabaseLanguage.values.length));
  });

  test('CrystalFlowScores produces a single deterministic ID per player name',
      () {
    expect(CrystalFlowScores.normalizedPlayerId('Deniz'), 'deniz');
    expect(CrystalFlowScores.normalizedPlayerId('  deniz  '), 'deniz');
    expect(CrystalFlowScores.normalizedPlayerId('DENIZ'), 'deniz');
    expect(CrystalFlowScores.normalizedPlayerId('Misafir'), isNull);
    expect(CrystalFlowScores.normalizedPlayerId('   '), isNull);
  });

  test('CrystalFlowScores merges duplicate player entries by summing their points',
      () {
    final ranked = CrystalFlowScores.deduplicateAndRank(const [
      (docId: 'uid1_deniz', name: 'Deniz', points: 400),
      (docId: 'uid2_deniz', name: 'deniz', points: 650),
      (docId: 'uid3_ece', name: 'Ece', points: 900),
      (docId: 'uid4_ali', name: 'Ali', points: 1050),
    ]);

    expect(ranked, hasLength(3));
    expect(
      ranked.map((e) => (e.playerId, e.points, e.rank)).toList(),
      [
        ('ali', 1050, 1),
        ('deniz', 1050, 1),
        ('ece', 900, 3),
      ],
    );
  });

  testWidgets('PlayerRankBannerCard pins player name, rank and score at top',
      (tester) async {
    await tester.pumpWidget(
      const MaterialApp(
        home: Scaffold(
          body: PlayerRankBannerCard(
            playerName: 'Burak',
            language: DatabaseLanguage.tr,
            accentColor: Color(0xFF009688),
            darkColor: Color(0xFF005B52),
            lightColor: Color(0xFFE0F7F4),
            rank: 14,
            score: 840,
            pointsSuffix: 'P',
          ),
        ),
      ),
    );

    expect(find.text('Burak'), findsOneWidget);
    expect(find.text('SEN'), findsOneWidget);
    expect(find.text('#14'), findsOneWidget);
    expect(find.text('Senin sıran: 14. · Türkçe'), findsOneWidget);
    expect(find.text('840 P'), findsOneWidget);
  });
}
