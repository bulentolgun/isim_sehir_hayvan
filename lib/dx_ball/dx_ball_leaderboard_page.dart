import 'dart:async';

import 'package:flutter/material.dart';
import 'package:intl/intl.dart';

import '../database/database_manifest.dart';
import '../widgets/leaderboard_player_rank_banner.dart';
import 'dx_ball_scores.dart';
import 'dx_ball_strings.dart';

class DxBallLeaderboardPage extends StatefulWidget {
  const DxBallLeaderboardPage({
    super.key,
    required this.scores,
  });

  final DxBallScores scores;

  @override
  State<DxBallLeaderboardPage> createState() => _DxBallLeaderboardPageState();
}

class _DxBallLeaderboardPageState extends State<DxBallLeaderboardPage> {
  static const Color _bgDark = Color(0xFF070B1E);
  static const Color _cardDark = Color(0xFF111A3A);
  static const Color _accentCyan = Color(0xFF0284C7);
  static const Color _brightCyan = Color(0xFF38BDF8);
  static const Color _darkInk = Color(0xFF0F172A);

  late Stream<List<DxBallScoreEntry>> _ranking = widget.scores.watch();
  late Future<({int? rank, int score})> _playerStanding =
      widget.scores.lookupPlayerStanding();

  @override
  void initState() {
    super.initState();
    unawaited(_syncScores());
  }

  Future<void> _syncScores() async {
    try {
      await widget.scores.syncPendingScores();
      if (mounted) {
        setState(() {
          _playerStanding = widget.scores.lookupPlayerStanding();
        });
      }
    } catch (_) {}
  }

  void _retry() {
    setState(() {
      _ranking = widget.scores.watch();
      _playerStanding = widget.scores.lookupPlayerStanding();
    });
    unawaited(_syncScores());
  }

  @override
  Widget build(BuildContext context) {
    final locale = Localizations.localeOf(context);
    final language = DatabaseLanguage.fromCode(locale.languageCode);
    final strings = DxBallStrings(language);
    final format = NumberFormat.decimalPattern(locale.toString());
    final myPlayerId = widget.scores.playerId;

    return Scaffold(
      backgroundColor: _bgDark,
      appBar: AppBar(
        backgroundColor: const Color(0xFF0B122C),
        foregroundColor: Colors.white,
        elevation: 0,
        title: Text(
          '${strings.leaderboard} · ${language.label}',
          style: const TextStyle(fontWeight: FontWeight.w800, fontSize: 17),
        ),
      ),
      body: SafeArea(
        child: Center(
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 620),
            child: StreamBuilder<List<DxBallScoreEntry>>(
              key: ObjectKey(_ranking),
              stream: _ranking,
              builder: (context, snapshot) {
                final entries = snapshot.data;
                DxBallScoreEntry? myEntry;
                if (entries != null && myPlayerId != null) {
                  for (final item in entries) {
                    if (item.playerId == myPlayerId) {
                      myEntry = item;
                      break;
                    }
                  }
                }

                return Column(
                  children: [
                    // Pinned player rank banner at the top
                    if (myEntry != null)
                      PlayerRankBannerCard(
                        playerName: widget.scores.playerName,
                        language: language,
                        accentColor: _accentCyan,
                        darkColor: _darkInk,
                        lightColor: const Color(0xFFE0F2FE),
                        rank: myEntry.rank,
                        score: myEntry.points,
                        scoreText:
                            '${format.format(myEntry.points)} ${strings.pointsSuffix}',
                      )
                    else
                      FutureBuilder<({int? rank, int score})>(
                        future: _playerStanding,
                        builder: (context, standingSnap) {
                          final data = standingSnap.data;
                          return PlayerRankBannerCard(
                            playerName: widget.scores.playerName,
                            language: language,
                            accentColor: _accentCyan,
                            darkColor: _darkInk,
                            lightColor: const Color(0xFFE0F2FE),
                            rank: data?.rank,
                            score: data?.score ?? 0,
                            scoreText: data != null && data.score > 0
                                ? '${format.format(data.score)} ${strings.pointsSuffix}'
                                : '0 ${strings.pointsSuffix}',
                            loading: standingSnap.connectionState ==
                                ConnectionState.waiting,
                          );
                        },
                      ),
                    Expanded(
                      child: _buildBody(
                        snapshot: snapshot,
                        entries: entries,
                        myPlayerId: myPlayerId,
                        strings: strings,
                        format: format,
                      ),
                    ),
                  ],
                );
              },
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildBody({
    required AsyncSnapshot<List<DxBallScoreEntry>> snapshot,
    required List<DxBallScoreEntry>? entries,
    required String? myPlayerId,
    required DxBallStrings strings,
    required NumberFormat format,
  }) {
    if (snapshot.hasError) {
      return Center(
        child: Padding(
          padding: const EdgeInsets.all(24),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              const Icon(Icons.cloud_off_rounded,
                  size: 48, color: Color(0xFF94A3B8)),
              const SizedBox(height: 12),
              Text(
                strings.leaderboardError,
                style: const TextStyle(color: Colors.white70, fontSize: 15),
                textAlign: TextAlign.center,
              ),
              const SizedBox(height: 12),
              FilledButton.icon(
                onPressed: _retry,
                icon: const Icon(Icons.refresh_rounded),
                label: Text(strings.retry),
              ),
            ],
          ),
        ),
      );
    }

    if (entries == null) {
      return const Center(
        child: CircularProgressIndicator(color: _brightCyan),
      );
    }

    if (entries.isEmpty) {
      return Center(
        child: Padding(
          padding: const EdgeInsets.all(28),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              const Icon(Icons.emoji_events_outlined,
                  size: 54, color: _brightCyan),
              const SizedBox(height: 12),
              Text(
                strings.noScores,
                style: const TextStyle(color: Colors.white70, fontSize: 15),
                textAlign: TextAlign.center,
              ),
            ],
          ),
        ),
      );
    }

    return ListView.builder(
      padding: const EdgeInsets.fromLTRB(12, 8, 12, 24),
      itemCount: entries.length,
      itemBuilder: (context, index) {
        final item = entries[index];
        final isMe = myPlayerId != null && item.playerId == myPlayerId;
        final badge = switch (item.rank) {
          1 => '🥇',
          2 => '🥈',
          3 => '🥉',
          _ => '#${item.rank}',
        };

        return Container(
          margin: const EdgeInsets.only(bottom: 8),
          decoration: BoxDecoration(
            color: isMe ? const Color(0xFF172554) : _cardDark,
            borderRadius: BorderRadius.circular(14),
            border: Border.all(
              color: isMe
                  ? _brightCyan
                  : Colors.white.withValues(alpha: 0.08),
              width: isMe ? 1.6 : 1,
            ),
          ),
          child: ListTile(
            leading: Container(
              width: 38,
              height: 38,
              alignment: Alignment.center,
              decoration: BoxDecoration(
                color: item.rank <= 3
                    ? _brightCyan.withValues(alpha: 0.2)
                    : Colors.white.withValues(alpha: 0.07),
                borderRadius: BorderRadius.circular(11),
              ),
              child: Text(
                badge,
                style: TextStyle(
                  color: Colors.white,
                  fontSize: item.rank <= 3 ? 20 : 13,
                  fontWeight: FontWeight.w900,
                ),
              ),
            ),
            title: Text(
              item.name,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: const TextStyle(
                color: Colors.white,
                fontWeight: FontWeight.w800,
                fontSize: 15,
              ),
            ),
            subtitle: Text(
              '${strings.levelLabel(item.maxLevel)} · ${item.totalStars} ★',
              style: const TextStyle(
                color: Color(0xFF94A3B8),
                fontSize: 12,
                fontWeight: FontWeight.w600,
              ),
            ),
            trailing: Text(
              '${format.format(item.points)} ${strings.pointsSuffix}',
              style: const TextStyle(
                color: _brightCyan,
                fontSize: 16,
                fontWeight: FontWeight.w900,
              ),
            ),
          ),
        );
      },
    );
  }
}
