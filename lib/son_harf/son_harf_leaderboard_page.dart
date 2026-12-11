// ============================================================================
// SON HARF LİDERLİK TABLOSU - TAM DOSYA
// ============================================================================
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/material.dart';

import '../services/game_leaderboard.dart';
import '../widgets/game_ui_text.dart';
import '../widgets/leaderboard_player_rank_banner.dart';

class SonHarfLeaderboardPage extends StatefulWidget {
  final String oyuncuAdi;

  const SonHarfLeaderboardPage({super.key, required this.oyuncuAdi});

  @override
  State<SonHarfLeaderboardPage> createState() => _SonHarfLeaderboardPageState();
}

class _SonHarfLeaderboardPageState extends State<SonHarfLeaderboardPage> {
  GameUiText get _ui => GameUiText.of(context);

  String _field = 'toplamPuan';

  static const Color anaMercan = Color(0xFFE53935);
  static const Color koyuMercan = Color(0xFFB71C1C);
  static const Color acikMercan = Color(0xFFFFEBEE);
  static const Color zeminMercan = Color(0xFFFFF8F8);
  static const Color kenarMercan = Color(0xFFFFCDD2);

  @override
  Widget build(BuildContext context) {
    final language = _ui.language;
    final collection = GameLeaderboard.sonHarf.scores(language);

    return Scaffold(
      backgroundColor: zeminMercan,
      appBar: AppBar(
        title: Text(
          '${language.text('Son Harf Sıralaması', 'Last Letter leaderboard', 'Bestenliste: Letzter Buchstabe', 'Clasificación de Última letra')} · ${language.label}',
        ),
        backgroundColor: anaMercan,
        foregroundColor: Colors.white,
      ),
      body: SafeArea(
        child: Center(
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 650),
            child: Column(
              children: [
                const SizedBox(height: 12),
                Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 12),
                  child: Wrap(
                    spacing: 8,
                    runSpacing: 6,
                    alignment: WrapAlignment.center,
                    children: [
                      ChoiceChip(
                        label: Text(_ui.total),
                        selected: _field == 'toplamPuan',
                        selectedColor: acikMercan,
                        onSelected: (_) =>
                            setState(() => _field = 'toplamPuan'),
                      ),
                      ChoiceChip(
                        label: Text(_ui.solo),
                        selected: _field == 'soloPuan',
                        selectedColor: acikMercan,
                        onSelected: (_) => setState(() => _field = 'soloPuan'),
                      ),
                      ChoiceChip(
                        label: Text(_ui.multiplayer),
                        selected: _field == 'pvpPuan',
                        selectedColor: acikMercan,
                        onSelected: (_) => setState(() => _field = 'pvpPuan'),
                      ),
                    ],
                  ),
                ),
                Expanded(
                  child: StreamBuilder<QuerySnapshot>(
                    key: ValueKey('${language.name}_$_field'),
                    stream: collection
                        .orderBy(_field, descending: true)
                        .limit(100)
                        .snapshots(),
                    builder: (context, snapshot) {
                      final docs = snapshot.data?.docs;
                      return Column(
                        children: [
                          LeaderboardPlayerRankBanner(
                            collection: collection,
                            playerName: widget.oyuncuAdi,
                            scoreField: _field,
                            language: language,
                            accentColor: anaMercan,
                            darkColor: koyuMercan,
                            lightColor: acikMercan,
                            pointsSuffix: _ui.points,
                            topDocs: docs,
                          ),
                          Expanded(
                            child: Builder(
                              builder: (context) {
                                if (snapshot.hasError) {
                                  return Center(
                                    child: Padding(
                                      padding: const EdgeInsets.all(20),
                                      child: Text(
                                        _ui.leaderboardFailed,
                                        textAlign: TextAlign.center,
                                      ),
                                    ),
                                  );
                                }
                                if (docs == null) {
                                  return const Center(
                                    child: CircularProgressIndicator(
                                        color: anaMercan),
                                  );
                                }
                                if (docs.isEmpty) {
                                  return Center(child: Text(_ui.noScores));
                                }
                                return ListView.builder(
                                  padding: const EdgeInsets.all(12),
                                  itemCount: docs.length,
                                  itemBuilder: (context, index) {
                                    final d = docs[index].data()
                                        as Map<String, dynamic>;
                                    final name =
                                        (d['oyuncuAdi'] ?? docs[index].id)
                                            .toString();
                                    final score =
                                        (d[_field] as num?)?.toInt() ?? 0;
                                    final mine = name.toLowerCase() ==
                                        widget.oyuncuAdi.trim().toLowerCase();
                                    final madalya = index == 0
                                        ? '🥇'
                                        : (index == 1
                                            ? '🥈'
                                            : (index == 2
                                                ? '🥉'
                                                : '${index + 1}'));

                                    return Card(
                                      color: mine ? acikMercan : Colors.white,
                                      shape: RoundedRectangleBorder(
                                        borderRadius: BorderRadius.circular(14),
                                        side: BorderSide(
                                          color:
                                              mine ? anaMercan : kenarMercan,
                                        ),
                                      ),
                                      child: ListTile(
                                        leading: CircleAvatar(
                                          backgroundColor: anaMercan,
                                          foregroundColor: Colors.white,
                                          child: Text(madalya),
                                        ),
                                        title: Text(
                                          name,
                                          maxLines: 1,
                                          overflow: TextOverflow.ellipsis,
                                          style: TextStyle(
                                            fontWeight: mine
                                                ? FontWeight.w900
                                                : FontWeight.w600,
                                            color: koyuMercan,
                                          ),
                                        ),
                                        trailing: Text(
                                          '$score ${_ui.points}',
                                          style: const TextStyle(
                                            fontSize: 18,
                                            fontWeight: FontWeight.w900,
                                            color: anaMercan,
                                          ),
                                        ),
                                      ),
                                    );
                                  },
                                );
                              },
                            ),
                          ),
                        ],
                      );
                    },
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
