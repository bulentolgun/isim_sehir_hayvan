import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/material.dart';

import '../database/database_manifest.dart';
import '../services/game_leaderboard.dart';
import '../widgets/game_ui_text.dart';
import '../widgets/leaderboard_player_rank_banner.dart';
import 'kelime_avi_strings.dart';

class KelimeAviLeaderboardPage extends StatefulWidget {
  const KelimeAviLeaderboardPage({super.key, required this.oyuncuAdi});

  final String oyuncuAdi;

  @override
  State<KelimeAviLeaderboardPage> createState() =>
      _KelimeAviLeaderboardPageState();
}

class _KelimeAviLeaderboardPageState extends State<KelimeAviLeaderboardPage> {
  GameUiText get _ui => GameUiText.of(context);
  DatabaseLanguage get _language =>
      DatabaseLanguage.fromCode(Localizations.localeOf(context).languageCode);
  KelimeAviStrings get _s => KelimeAviStrings(_language);

  String _field = 'toplamPuan';

  static const Color _anaTeal = Color(0xFF009688);
  static const Color _koyuTeal = Color(0xFF005B52);
  static const Color _acikTeal = Color(0xFFE0F7F4);
  static const Color _zeminTeal = Color(0xFFF3FAF9);
  static const Color _kenarTeal = Color(0xFFB2DFDB);

  @override
  Widget build(BuildContext context) {
    final language = _language;
    final collection = GameLeaderboard.kelimeAvi.scores(language);

    return Scaffold(
      backgroundColor: _zeminTeal,
      appBar: AppBar(
        title: Text('${_s.leaderboardTitle} · ${language.label}'),
        backgroundColor: _anaTeal,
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
                        selectedColor: _acikTeal,
                        onSelected: (_) =>
                            setState(() => _field = 'toplamPuan'),
                      ),
                      ChoiceChip(
                        label: Text(_ui.solo),
                        selected: _field == 'soloPuan',
                        selectedColor: _acikTeal,
                        onSelected: (_) => setState(() => _field = 'soloPuan'),
                      ),
                      ChoiceChip(
                        label: Text(_ui.multiplayer),
                        selected: _field == 'pvpPuan',
                        selectedColor: _acikTeal,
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
                            accentColor: _anaTeal,
                            darkColor: _koyuTeal,
                            lightColor: _acikTeal,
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
                                        color: _anaTeal),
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
                                      color: mine ? _acikTeal : Colors.white,
                                      shape: RoundedRectangleBorder(
                                        borderRadius: BorderRadius.circular(14),
                                        side: BorderSide(
                                          color: mine ? _anaTeal : _kenarTeal,
                                        ),
                                      ),
                                      child: ListTile(
                                        leading: CircleAvatar(
                                          backgroundColor: _anaTeal,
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
                                            color: _koyuTeal,
                                          ),
                                        ),
                                        trailing: Text(
                                          '$score ${_ui.points}',
                                          style: const TextStyle(
                                            fontSize: 18,
                                            fontWeight: FontWeight.w900,
                                            color: _anaTeal,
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
