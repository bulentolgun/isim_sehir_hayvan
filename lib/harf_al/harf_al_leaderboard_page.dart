import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/material.dart';

import '../services/game_leaderboard.dart';
import '../widgets/game_ui_text.dart';
import '../widgets/leaderboard_player_rank_banner.dart';

class HarfAlLeaderboardPage extends StatefulWidget {
  final String oyuncuAdi;

  const HarfAlLeaderboardPage({super.key, required this.oyuncuAdi});

  @override
  State<HarfAlLeaderboardPage> createState() => _HarfAlLeaderboardPageState();
}

class _HarfAlLeaderboardPageState extends State<HarfAlLeaderboardPage> {
  GameUiText get _ui => GameUiText.of(context);

  String _field = 'toplamPuan';

  static const Color anaMavi = Color(0xFF1E88E5);
  static const Color koyuMavi = Color(0xFF0D47A1);
  static const Color acikMavi = Color(0xFFE3F2FD);
  static const Color zeminMavi = Color(0xFFF3F8FE);
  static const Color kenarMavi = Color(0xFFBBDEFB);

  @override
  Widget build(BuildContext context) {
    final language = _ui.language;
    final collection = GameLeaderboard.harfAl.scores(language);

    return Scaffold(
      backgroundColor: zeminMavi,
      appBar: AppBar(
        title: Text(
          '${language.text('Harf Al Sıralaması', 'Letter Quiz leaderboard', 'Buchstabenquiz-Bestenliste', 'Clasificación del concurso de letras')} · ${language.label}',
        ),
        backgroundColor: anaMavi,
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
                        selectedColor: acikMavi,
                        onSelected: (_) =>
                            setState(() => _field = 'toplamPuan'),
                      ),
                      ChoiceChip(
                        label: Text(_ui.solo),
                        selected: _field == 'soloPuan',
                        selectedColor: acikMavi,
                        onSelected: (_) => setState(() => _field = 'soloPuan'),
                      ),
                      ChoiceChip(
                        label: Text(_ui.multiplayer),
                        selected: _field == 'pvpPuan',
                        selectedColor: acikMavi,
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
                            accentColor: anaMavi,
                            darkColor: koyuMavi,
                            lightColor: acikMavi,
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
                                        color: anaMavi),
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
                                      color: mine ? acikMavi : Colors.white,
                                      shape: RoundedRectangleBorder(
                                        borderRadius: BorderRadius.circular(14),
                                        side: BorderSide(
                                          color: mine ? anaMavi : kenarMavi,
                                        ),
                                      ),
                                      child: ListTile(
                                        leading: CircleAvatar(
                                          backgroundColor: anaMavi,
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
                                            color: koyuMavi,
                                          ),
                                        ),
                                        trailing: Text(
                                          '$score ${_ui.points}',
                                          style: const TextStyle(
                                            fontSize: 18,
                                            fontWeight: FontWeight.w900,
                                            color: anaMavi,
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
