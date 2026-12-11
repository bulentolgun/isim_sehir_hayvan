import 'dart:async';

import 'package:flutter/material.dart';
import 'package:intl/intl.dart';

import '../database/database_manifest.dart';
import '../widgets/leaderboard_player_rank_banner.dart';
import 'crystal_flow_art.dart';
import 'crystal_flow_game.dart';
import 'crystal_flow_scores.dart';
import 'crystal_flow_strings.dart';

class CrystalFlowLeaderboardPage extends StatefulWidget {
  const CrystalFlowLeaderboardPage({
    super.key,
    required this.scores,
    required this.initialDifficulty,
    required this.deviceRecords,
  });

  final CrystalFlowScores scores;
  final CrystalDifficulty initialDifficulty;
  final Map<CrystalDifficulty, int> deviceRecords;

  @override
  State<CrystalFlowLeaderboardPage> createState() =>
      _CrystalFlowLeaderboardPageState();
}

class _CrystalFlowLeaderboardPageState
    extends State<CrystalFlowLeaderboardPage> {
  late CrystalDifficulty _difficulty = widget.initialDifficulty;
  late Stream<List<CrystalScore>> _ranking = widget.scores.watch(_difficulty);
  late Future<({int? rank, int score})> _playerStanding =
      widget.scores.lookupPlayerStanding(_difficulty);
  bool _syncFailed = false;

  @override
  void initState() {
    super.initState();
    unawaited(_syncScores());
  }

  Future<void> _syncScores() async {
    if (_syncFailed) setState(() => _syncFailed = false);
    try {
      await widget.scores.syncPendingScores();
      if (mounted) {
        setState(() {
          _playerStanding = widget.scores.lookupPlayerStanding(_difficulty);
        });
      }
    } catch (error) {
      debugPrint('Kristal Akışı skorları eşitlenemedi: $error');
      if (mounted) setState(() => _syncFailed = true);
    }
  }

  void _selectDifficulty(CrystalDifficulty difficulty) {
    setState(() {
      _difficulty = difficulty;
      _ranking = widget.scores.watch(difficulty);
      _playerStanding = widget.scores.lookupPlayerStanding(difficulty);
    });
  }

  void _retry() {
    setState(() {
      _ranking = widget.scores.watch(_difficulty);
      _playerStanding = widget.scores.lookupPlayerStanding(_difficulty);
    });
    unawaited(_syncScores());
  }

  @override
  Widget build(BuildContext context) {
    final locale = Localizations.localeOf(context);
    final language = DatabaseLanguage.fromCode(locale.languageCode);
    final copy = CrystalStrings(locale.languageCode);
    final format = NumberFormat.decimalPattern(locale.toString());
    final record = widget.deviceRecords[_difficulty] ?? 0;
    final playerId = widget.scores.playerId;

    return Theme(
      data:
          ThemeData(colorScheme: ColorScheme.fromSeed(seedColor: crystalMint)),
      child: Scaffold(
        backgroundColor: crystalBackground,
        appBar: AppBar(
          backgroundColor: crystalBackground,
          foregroundColor: crystalText,
          title: Text('${copy.leaderboard} · ${language.label}'),
        ),
        body: Stack(
          fit: StackFit.expand,
          children: [
            const CustomPaint(painter: CrystalBackdrop()),
            SafeArea(
              child: Center(
                child: ConstrainedBox(
                  constraints: const BoxConstraints(maxWidth: 620),
                  child: StreamBuilder<List<CrystalScore>>(
                    key: ObjectKey(_ranking),
                    stream: _ranking,
                    builder: (context, snapshot) {
                      final scores = snapshot.data;
                      CrystalScore? myEntry;
                      if (scores != null && playerId != null) {
                        for (final item in scores) {
                          if (item.playerId == playerId) {
                            myEntry = item;
                            break;
                          }
                        }
                      }

                      return Column(
                        children: [
                          // Pinned player rank banner at the very top
                          if (myEntry != null)
                            PlayerRankBannerCard(
                              playerName: widget.scores.playerName,
                              language: language,
                              accentColor: crystalMint,
                              darkColor: crystalText,
                              lightColor: const Color(0xFFE5F7F2),
                              rank: myEntry.rank,
                              score: myEntry.points,
                              scoreText: format.format(myEntry.points),
                            )
                          else
                            FutureBuilder<({int? rank, int score})>(
                              future: _playerStanding,
                              builder: (context, standingSnap) {
                                final data = standingSnap.data;
                                return PlayerRankBannerCard(
                                  playerName: widget.scores.playerName,
                                  language: language,
                                  accentColor: crystalMint,
                                  darkColor: crystalText,
                                  lightColor: const Color(0xFFE5F7F2),
                                  rank: data?.rank,
                                  score: data?.score ?? 0,
                                  scoreText: data != null && data.score > 0
                                      ? format.format(data.score)
                                      : '0',
                                  loading: standingSnap.connectionState ==
                                      ConnectionState.waiting,
                                );
                              },
                            ),
                          Expanded(
                            child: ListView(
                              key: ValueKey(_difficulty),
                              padding:
                                  const EdgeInsets.fromLTRB(16, 6, 16, 24),
                              children: [
                                Text(copy.title,
                                    style: const TextStyle(
                                      color: crystalText,
                                      fontSize: 28,
                                      fontWeight: FontWeight.w900,
                                    )),
                                const SizedBox(height: 10),
                                Wrap(
                                  spacing: 8,
                                  runSpacing: 4,
                                  children: [
                                    for (final difficulty
                                        in CrystalDifficulty.values)
                                      ChoiceChip(
                                        label: Text(
                                            copy.difficultyName(difficulty)),
                                        selected: _difficulty == difficulty,
                                        onSelected: (selected) {
                                          if (!selected) return;
                                          _selectDifficulty(difficulty);
                                        },
                                      ),
                                  ],
                                ),
                                const SizedBox(height: 14),
                                _ScoreRow(
                                  leading: const Icon(Icons.diamond_outlined,
                                      color: crystalMint),
                                  name: copy.deviceBest,
                                  points:
                                      record > 0 ? format.format(record) : '—',
                                  scoreLabel: copy.score,
                                  highlighted: true,
                                ),
                                const SizedBox(height: 12),
                                if (_syncFailed)
                                  _message(copy.scoreSyncError,
                                      action: TextButton(
                                          onPressed: _syncScores,
                                          child: Text(copy.retry))),
                                if (snapshot.hasError)
                                  _message(copy.leaderboardError,
                                      action: TextButton(
                                          onPressed: _retry,
                                          child: Text(copy.retry)))
                                else if (scores == null)
                                  const Padding(
                                    padding: EdgeInsets.all(24),
                                    child: Center(
                                        child: CircularProgressIndicator()),
                                  )
                                else if (scores.isEmpty)
                                  _message(copy.noScores)
                                else
                                  Column(
                                    children: [
                                      for (final score in scores)
                                        _ScoreRow(
                                          leading: CircleAvatar(
                                            radius: 17,
                                            backgroundColor: score.rank <= 3
                                                ? crystalMint
                                                : crystalBackground,
                                            foregroundColor: score.rank <= 3
                                                ? Colors.white
                                                : crystalText,
                                            child: Text('${score.rank}',
                                                style: const TextStyle(
                                                    fontSize: 13)),
                                          ),
                                          name: score.name,
                                          subtitle: score.playerId == playerId
                                              ? copy.you
                                              : null,
                                          points: format.format(score.points),
                                          scoreLabel: copy.score,
                                          highlighted:
                                              score.playerId == playerId,
                                        ),
                                    ],
                                  ),
                              ],
                            ),
                          ),
                        ],
                      );
                    },
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _message(String text, {Widget? action}) => Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          children: [
            Text(text,
                textAlign: TextAlign.center,
                style: const TextStyle(color: crystalMuted)),
            if (action != null) action,
          ],
        ),
      );
}

class _ScoreRow extends StatelessWidget {
  const _ScoreRow({
    required this.leading,
    required this.name,
    required this.points,
    required this.scoreLabel,
    required this.highlighted,
    this.subtitle,
  });

  final Widget leading;
  final String name;
  final String points;
  final String scoreLabel;
  final bool highlighted;
  final String? subtitle;

  @override
  Widget build(BuildContext context) => Card(
        margin: const EdgeInsets.only(bottom: 8),
        elevation: 0,
        color: highlighted ? const Color(0xFFE5F7F2) : crystalPanel,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(13),
          side: BorderSide(color: highlighted ? crystalMint : crystalBorder),
        ),
        child: ListTile(
          leading: leading,
          title: Text(name,
              style: const TextStyle(
                  color: crystalText, fontWeight: FontWeight.w700)),
          subtitle: subtitle == null ? null : Text(subtitle!),
          trailing: Semantics(
            label: scoreLabel,
            child: Text(points,
                style: const TextStyle(
                  color: crystalMint,
                  fontSize: 18,
                  fontWeight: FontWeight.w900,
                )),
          ),
        ),
      );
}
