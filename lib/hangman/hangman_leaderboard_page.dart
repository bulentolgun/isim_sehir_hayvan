import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/material.dart';

import '../services/game_leaderboard.dart';
import '../widgets/game_ui_text.dart';
import '../widgets/leaderboard_player_rank_banner.dart';

// ============================================================================
// BÖLÜM 1: ADAM ASMACA LİDERLİK TABLOSU
// ============================================================================
class HangmanLeaderboardPage extends StatefulWidget {
  final String oyuncuAdi;
  const HangmanLeaderboardPage({super.key, required this.oyuncuAdi});

  @override
  State<HangmanLeaderboardPage> createState() => _HangmanLeaderboardPageState();
}
// =========================== BÖLÜM 1 SONU ================================

// ============================================================================
// BÖLÜM 2: SIRALAMA VE GÖRÜNÜM
// ============================================================================
class _HangmanLeaderboardPageState extends State<HangmanLeaderboardPage> {
  String _field = 'toplamPuan';
  static const Color orange = Color(0xFFEF6C00);
  static const Color darkOrange = Color(0xFF4E2307);
  static const Color lightOrange = Color(0xFFFFE0B2);
  static const Color bgOrange = Color(0xFFFFFBF5);

  @override
  Widget build(BuildContext context) {
    final copy = GameUiText.of(context);
    final language = copy.language;
    final collection = GameLeaderboard.hangman.scores(language);

    return Scaffold(
      backgroundColor: bgOrange,
      appBar: AppBar(
        title: Text(
          '${language.text('Adam Asmaca Sıralaması', 'Hangman leaderboard', 'Galgenmännchen-Bestenliste', 'Clasificación del ahorcado')} · ${language.label}',
        ),
        backgroundColor: orange,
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
                        label: Text(copy.total),
                        selected: _field == 'toplamPuan',
                        selectedColor: lightOrange,
                        onSelected: (_) =>
                            setState(() => _field = 'toplamPuan'),
                      ),
                      ChoiceChip(
                        label: Text(copy.solo),
                        selected: _field == 'soloPuan',
                        selectedColor: lightOrange,
                        onSelected: (_) => setState(() => _field = 'soloPuan'),
                      ),
                      ChoiceChip(
                        label: Text(copy.multiplayer),
                        selected: _field == 'pvpPuan',
                        selectedColor: lightOrange,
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
                            accentColor: orange,
                            darkColor: darkOrange,
                            lightColor: const Color(0xFFFFF3E0),
                            pointsSuffix: copy.points,
                            topDocs: docs,
                          ),
                          Expanded(
                            child: Builder(
                              builder: (context) {
                                if (snapshot.hasError) {
                                  return Center(
                                    child: Padding(
                                      padding: const EdgeInsets.all(20),
                                      child: Text(copy.leaderboardFailed,
                                          textAlign: TextAlign.center),
                                    ),
                                  );
                                }
                                if (docs == null) {
                                  return const Center(
                                    child: CircularProgressIndicator(
                                        color: orange),
                                  );
                                }
                                if (docs.isEmpty) {
                                  return Center(child: Text(copy.noScores));
                                }
                                return ListView.builder(
                                  padding: const EdgeInsets.all(12),
                                  itemCount: docs.length,
                                  itemBuilder: (context, index) {
                                    final d = docs[index].data()
                                        as Map<String, dynamic>;
                                    final name =
                                        (d['kullanici_adi'] ?? docs[index].id)
                                            .toString();
                                    final score =
                                        (d[_field] as num?)?.toInt() ?? 0;
                                    final mine = name.toLowerCase() ==
                                        widget.oyuncuAdi.trim().toLowerCase();
                                    return Card(
                                      color: mine
                                          ? const Color(0xFFFFF3E0)
                                          : Colors.white,
                                      shape: RoundedRectangleBorder(
                                        borderRadius: BorderRadius.circular(14),
                                        side: BorderSide(
                                          color: mine
                                              ? orange
                                              : const Color(0xFFFFE0B2),
                                        ),
                                      ),
                                      child: ListTile(
                                        leading: CircleAvatar(
                                          backgroundColor: orange,
                                          foregroundColor: Colors.white,
                                          child: Text('${index + 1}'),
                                        ),
                                        title: Text(
                                          name,
                                          maxLines: 1,
                                          overflow: TextOverflow.ellipsis,
                                          style: TextStyle(
                                            fontWeight: mine
                                                ? FontWeight.w900
                                                : FontWeight.w600,
                                            color: darkOrange,
                                          ),
                                        ),
                                        trailing: Text(
                                          '$score',
                                          style: const TextStyle(
                                            fontSize: 18,
                                            fontWeight: FontWeight.w900,
                                            color: orange,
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
// =========================== BÖLÜM 2 SONU ================================
