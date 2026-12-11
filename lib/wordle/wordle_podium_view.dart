import 'package:flutter/material.dart';

import 'wordle_text.dart';

class WordlePlayerStanding {
  const WordlePlayerStanding({
    required this.name,
    required this.score,
    required this.wins,
  });

  final String name;
  final int score;
  final int wins;

  static List<WordlePlayerStanding> buildRankings({
    required Iterable<String> players,
    required Map<String, int> totalScores,
    required Map<String, int> winsCount,
  }) {
    final allNames = <String>{
      ...players,
      ...totalScores.keys,
      ...winsCount.keys,
    }..removeWhere((n) => n.trim().isEmpty);

    final list = [
      for (final name in allNames)
        WordlePlayerStanding(
          name: name,
          score: totalScores[name] ?? 0,
          wins: winsCount[name] ?? 0,
        ),
    ];

    list.sort((a, b) {
      final scoreCmp = b.score.compareTo(a.score);
      if (scoreCmp != 0) return scoreCmp;
      final winsCmp = b.wins.compareTo(a.wins);
      if (winsCmp != 0) return winsCmp;
      return a.name.toLowerCase().compareTo(b.name.toLowerCase());
    });
    return list;
  }
}

class WordleRoundSummary {
  const WordleRoundSummary({
    required this.round,
    required this.word,
    required this.winner,
    required this.score,
  });

  final int round;
  final String word;
  final String winner;
  final int score;

  static List<WordleRoundSummary> parseList(Object? raw) {
    if (raw is! List) return const [];
    final items = <WordleRoundSummary>[];
    for (final entry in raw) {
      if (entry is! Map) continue;
      final round = (entry['round'] as num?)?.toInt() ?? (items.length + 1);
      final word = (entry['word'] ?? '').toString();
      final winner = (entry['winner'] ?? '').toString();
      final score = (entry['score'] as num?)?.toInt() ?? 0;
      if (word.isNotEmpty) {
        items.add(WordleRoundSummary(
          round: round,
          word: word,
          winner: winner,
          score: score,
        ));
      }
    }
    items.sort((a, b) => a.round.compareTo(b.round));
    return items;
  }
}

class WordleFinalPodiumView extends StatelessWidget {
  const WordleFinalPodiumView({
    super.key,
    required this.standings,
    required this.roundHistory,
    required this.currentPlayer,
    required this.totalRounds,
    required this.lastSecretWord,
    required this.text,
    required this.onExit,
  });

  final List<WordlePlayerStanding> standings;
  final List<WordleRoundSummary> roundHistory;
  final String currentPlayer;
  final int totalRounds;
  final String lastSecretWord;
  final WordleText text;
  final VoidCallback onExit;

  static const Color _green = Color(0xFF2E7D32);
  static const Color _darkGreen = Color(0xFF1B5E20);
  static const Color _gold = Color(0xFFF59E0B);
  static const Color _silver = Color(0xFF94A3B8);
  static const Color _bronze = Color(0xFFC26D3A);

  bool get _hasTopTie =>
      standings.length >= 2 &&
      standings[0].score == standings[1].score &&
      standings[0].score > 0;

  bool get _allZero => standings.isEmpty || standings.first.score <= 0;

  @override
  Widget build(BuildContext context) {
    final champion = standings.isNotEmpty ? standings.first : null;
    final myRank = standings.indexWhere((s) => s.name == currentPlayer);

    return SafeArea(
      top: false,
      child: Center(
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 640),
          child: ListView(
            padding: const EdgeInsets.fromLTRB(16, 16, 16, 28),
            children: [
              // Hero Champion Banner
              Container(
                padding: const EdgeInsets.fromLTRB(20, 22, 20, 20),
                decoration: BoxDecoration(
                  gradient: const LinearGradient(
                    begin: Alignment.topLeft,
                    end: Alignment.bottomRight,
                    colors: [
                      Color(0xFF14532D),
                      Color(0xFF1E7E34),
                      Color(0xFF15803D),
                    ],
                  ),
                  borderRadius: BorderRadius.circular(26),
                  boxShadow: [
                    BoxShadow(
                      color: _green.withValues(alpha: 0.28),
                      blurRadius: 18,
                      offset: const Offset(0, 8),
                    ),
                  ],
                ),
                child: Column(
                  children: [
                    Container(
                      padding: const EdgeInsets.symmetric(
                          horizontal: 12, vertical: 5),
                      decoration: BoxDecoration(
                        color: Colors.white.withValues(alpha: 0.16),
                        borderRadius: BorderRadius.circular(20),
                      ),
                      child: Text(
                        text(
                          '$totalRounds TUR TAMAMLANDI',
                          '$totalRounds ROUNDS COMPLETE',
                          '$totalRounds RUNDEN BEENDET',
                          '$totalRounds RONDAS COMPLETADAS',
                        ),
                        style: const TextStyle(
                          color: Colors.white,
                          fontSize: 12,
                          fontWeight: FontWeight.w800,
                          letterSpacing: 1.1,
                        ),
                      ),
                    ),
                    const SizedBox(height: 12),
                    const Text('🏆', style: TextStyle(fontSize: 44)),
                    const SizedBox(height: 6),
                    Text(
                      _allZero
                          ? text(
                              'Berabere Bitti!',
                              'It’s a Tie!',
                              'Unentschieden!',
                              '¡Empate!',
                            )
                          : _hasTopTie
                              ? text(
                                  'Zirvede Ortak Şampiyonluk!',
                                  'Shared Championship!',
                                  'Geteilter Sieg!',
                                  '¡Campeonato compartido!',
                                )
                              : text(
                                  'Şampiyon: ${champion!.name}',
                                  'Champion: ${champion.name}',
                                  'Champion: ${champion.name}',
                                  'Campeón: ${champion.name}',
                                ),
                      textAlign: TextAlign.center,
                      style: const TextStyle(
                        color: Colors.white,
                        fontSize: 24,
                        fontWeight: FontWeight.w900,
                      ),
                    ),
                    if (!_allZero && champion != null) ...[
                      const SizedBox(height: 4),
                      Text(
                        '${champion.score} ${text.points} · '
                        '${text('${champion.wins}/$totalRounds tur', '${champion.wins}/$totalRounds rounds', '${champion.wins}/$totalRounds Runden', '${champion.wins}/$totalRounds rondas')}',
                        style: const TextStyle(
                          color: Color(0xFFFEF08A),
                          fontSize: 15,
                          fontWeight: FontWeight.w800,
                        ),
                      ),
                    ],
                    if (lastSecretWord.isNotEmpty) ...[
                      const SizedBox(height: 12),
                      Container(
                        padding: const EdgeInsets.symmetric(
                            horizontal: 14, vertical: 6),
                        decoration: BoxDecoration(
                          color: Colors.white.withValues(alpha: 0.14),
                          borderRadius: BorderRadius.circular(12),
                          border: Border.all(
                              color: Colors.white.withValues(alpha: 0.28)),
                        ),
                        child: Text(
                          text(
                            'Son Kelime: $lastSecretWord',
                            'Final Word: $lastSecretWord',
                            'Letztes Wort: $lastSecretWord',
                            'Última palabra: $lastSecretWord',
                          ),
                          style: const TextStyle(
                            color: Colors.white,
                            fontSize: 14,
                            fontWeight: FontWeight.w800,
                            letterSpacing: 1.0,
                          ),
                        ),
                      ),
                    ],
                    if (myRank >= 0) ...[
                      const SizedBox(height: 10),
                      Text(
                        text(
                          'Senin Sıran: ${myRank + 1}. (${standings[myRank].score} ${text.points})',
                          'Your Rank: #${myRank + 1} (${standings[myRank].score} ${text.points})',
                          'Dein Platz: #${myRank + 1} (${standings[myRank].score} ${text.points})',
                          'Tu puesto: #${myRank + 1} (${standings[myRank].score} ${text.points})',
                        ),
                        style: const TextStyle(
                          color: Colors.white70,
                          fontSize: 13,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                    ],
                  ],
                ),
              ),

              const SizedBox(height: 18),

              // Visual Podium Stage for Top 2–3 Players
              if (standings.length >= 2) ...[
                _PodiumStage(
                  standings: standings,
                  currentPlayer: currentPlayer,
                  pointsSuffix: text.points,
                ),
                const SizedBox(height: 18),
              ],

              // Full Ranked Standings Card
              Container(
                padding: const EdgeInsets.all(14),
                decoration: BoxDecoration(
                  color: Colors.white,
                  borderRadius: BorderRadius.circular(22),
                  border: Border.all(color: const Color(0xFFBBF7D0), width: 1.5),
                  boxShadow: [
                    BoxShadow(
                      color: Colors.black.withValues(alpha: 0.05),
                      blurRadius: 12,
                      offset: const Offset(0, 4),
                    ),
                  ],
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        const Icon(Icons.leaderboard_rounded,
                            color: _green, size: 22),
                        const SizedBox(width: 8),
                        Text(
                          text(
                            'Final Sıralaması',
                            'Final Standings',
                            'Endstand',
                            'Clasificación final',
                          ),
                          style: const TextStyle(
                            fontSize: 16,
                            fontWeight: FontWeight.w900,
                            color: _darkGreen,
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 10),
                    for (var i = 0; i < standings.length; i++)
                      _StandingRow(
                        rank: i + 1,
                        standing: standings[i],
                        totalRounds: totalRounds,
                        isMe: standings[i].name == currentPlayer,
                        text: text,
                      ),
                  ],
                ),
              ),

              // 5-Round Secret Word Recap
              if (roundHistory.isNotEmpty) ...[
                const SizedBox(height: 14),
                Container(
                  padding: const EdgeInsets.all(14),
                  decoration: BoxDecoration(
                    color: Colors.white,
                    borderRadius: BorderRadius.circular(20),
                    border: Border.all(color: const Color(0xFFD1FAE5)),
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        text(
                          'Tur Özeti',
                          'Round Recap',
                          'Rundenübersicht',
                          'Resumen de rondas',
                        ),
                        style: const TextStyle(
                          fontSize: 15,
                          fontWeight: FontWeight.w900,
                          color: _darkGreen,
                        ),
                      ),
                      const SizedBox(height: 8),
                      for (final item in roundHistory)
                        Padding(
                          padding: const EdgeInsets.symmetric(vertical: 4),
                          child: Row(
                            children: [
                              Container(
                                width: 26,
                                height: 26,
                                alignment: Alignment.center,
                                decoration: BoxDecoration(
                                  color: const Color(0xFFE8F5E9),
                                  borderRadius: BorderRadius.circular(8),
                                ),
                                child: Text(
                                  '${item.round}',
                                  style: const TextStyle(
                                    fontWeight: FontWeight.w900,
                                    color: _darkGreen,
                                    fontSize: 13,
                                  ),
                                ),
                              ),
                              const SizedBox(width: 10),
                              Text(
                                item.word,
                                style: const TextStyle(
                                  fontWeight: FontWeight.w900,
                                  letterSpacing: 1.0,
                                  fontSize: 14,
                                  color: Color(0xFF1F2937),
                                ),
                              ),
                              const Spacer(),
                              Text(
                                item.winner.isNotEmpty
                                    ? '🏆 ${item.winner} (+${item.score})'
                                    : text('Bilen yok', 'No winner',
                                        'Kein Sieger', 'Sin ganador'),
                                style: TextStyle(
                                  fontSize: 12,
                                  fontWeight: FontWeight.w700,
                                  color: item.winner.isNotEmpty
                                      ? _green
                                      : Colors.black45,
                                ),
                              ),
                            ],
                          ),
                        ),
                    ],
                  ),
                ),
              ],

              const SizedBox(height: 18),
              SizedBox(
                height: 52,
                child: FilledButton.icon(
                  style: FilledButton.styleFrom(
                    backgroundColor: _green,
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(16),
                    ),
                  ),
                  onPressed: onExit,
                  icon: const Icon(Icons.home_rounded),
                  label: Text(
                    text(
                      'Menüye Dön',
                      'Back to menu',
                      'Zurück zum Menü',
                      'Volver al menú',
                    ),
                    style: const TextStyle(
                      fontSize: 16,
                      fontWeight: FontWeight.w900,
                    ),
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _PodiumStage extends StatelessWidget {
  const _PodiumStage({
    required this.standings,
    required this.currentPlayer,
    required this.pointsSuffix,
  });

  final List<WordlePlayerStanding> standings;
  final String currentPlayer;
  final String pointsSuffix;

  @override
  Widget build(BuildContext context) {
    final first = standings[0];
    final second = standings[1];
    final third = standings.length >= 3 ? standings[2] : null;

    return Container(
      padding: const EdgeInsets.fromLTRB(12, 16, 12, 12),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(22),
        border: Border.all(color: const Color(0xFFBBF7D0), width: 1.5),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.end,
        children: [
          Expanded(
            child: _PodiumColumn(
              standing: second,
              rank: 2,
              medal: '🥈',
              color: WordleFinalPodiumView._silver,
              pillarHeight: 74,
              isMe: second.name == currentPlayer,
              pointsSuffix: pointsSuffix,
            ),
          ),
          const SizedBox(width: 8),
          Expanded(
            child: _PodiumColumn(
              standing: first,
              rank: 1,
              medal: '🥇',
              color: WordleFinalPodiumView._gold,
              pillarHeight: 102,
              isMe: first.name == currentPlayer,
              pointsSuffix: pointsSuffix,
            ),
          ),
          if (third != null) ...[
            const SizedBox(width: 8),
            Expanded(
              child: _PodiumColumn(
                standing: third,
                rank: 3,
                medal: '🥉',
                color: WordleFinalPodiumView._bronze,
                pillarHeight: 58,
                isMe: third.name == currentPlayer,
                pointsSuffix: pointsSuffix,
              ),
            ),
          ],
        ],
      ),
    );
  }
}

class _PodiumColumn extends StatelessWidget {
  const _PodiumColumn({
    required this.standing,
    required this.rank,
    required this.medal,
    required this.color,
    required this.pillarHeight,
    required this.isMe,
    required this.pointsSuffix,
  });

  final WordlePlayerStanding standing;
  final int rank;
  final String medal;
  final Color color;
  final double pillarHeight;
  final bool isMe;
  final String pointsSuffix;

  @override
  Widget build(BuildContext context) {
    final initial = standing.name.isNotEmpty
        ? standing.name.substring(0, 1).toUpperCase()
        : '?';

    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        Text(medal, style: const TextStyle(fontSize: 26)),
        const SizedBox(height: 4),
        CircleAvatar(
          radius: rank == 1 ? 22 : 18,
          backgroundColor: color.withValues(alpha: 0.2),
          child: Text(
            initial,
            style: TextStyle(
              fontWeight: FontWeight.w900,
              color: color,
              fontSize: rank == 1 ? 18 : 15,
            ),
          ),
        ),
        const SizedBox(height: 6),
        Text(
          standing.name,
          maxLines: 1,
          overflow: TextOverflow.ellipsis,
          textAlign: TextAlign.center,
          style: TextStyle(
            fontWeight: isMe ? FontWeight.w900 : FontWeight.w800,
            fontSize: 13,
            color: const Color(0xFF1F2937),
          ),
        ),
        const SizedBox(height: 6),
        Container(
          width: double.infinity,
          height: pillarHeight,
          decoration: BoxDecoration(
            gradient: LinearGradient(
              begin: Alignment.topCenter,
              end: Alignment.bottomCenter,
              colors: [color, color.withValues(alpha: 0.78)],
            ),
            borderRadius: const BorderRadius.vertical(top: Radius.circular(14)),
          ),
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Text(
                '${standing.score}',
                style: const TextStyle(
                  color: Colors.white,
                  fontSize: 20,
                  fontWeight: FontWeight.w900,
                ),
              ),
              Text(
                pointsSuffix,
                style: const TextStyle(
                  color: Colors.white70,
                  fontSize: 11,
                  fontWeight: FontWeight.w700,
                ),
              ),
            ],
          ),
        ),
      ],
    );
  }
}

class _StandingRow extends StatelessWidget {
  const _StandingRow({
    required this.rank,
    required this.standing,
    required this.totalRounds,
    required this.isMe,
    required this.text,
  });

  final int rank;
  final WordlePlayerStanding standing;
  final int totalRounds;
  final bool isMe;
  final WordleText text;

  @override
  Widget build(BuildContext context) {
    final badge = switch (rank) {
      1 => '🥇',
      2 => '🥈',
      3 => '🥉',
      _ => '$rank',
    };

    return Container(
      margin: const EdgeInsets.only(bottom: 8),
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
      decoration: BoxDecoration(
        color: isMe ? const Color(0xFFECFDF5) : const Color(0xFFF8FAFC),
        borderRadius: BorderRadius.circular(14),
        border: Border.all(
          color: isMe ? WordleFinalPodiumView._gold : const Color(0xFFE2E8F0),
          width: isMe ? 1.6 : 1,
        ),
      ),
      child: Row(
        children: [
          SizedBox(
            width: 32,
            child: Text(
              badge,
              textAlign: TextAlign.center,
              style: TextStyle(
                fontSize: rank <= 3 ? 20 : 15,
                fontWeight: FontWeight.w900,
                color: WordleFinalPodiumView._darkGreen,
              ),
            ),
          ),
          const SizedBox(width: 8),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Flexible(
                      child: Text(
                        standing.name,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: TextStyle(
                          fontWeight: isMe ? FontWeight.w900 : FontWeight.w700,
                          fontSize: 15,
                          color: const Color(0xFF1F2937),
                        ),
                      ),
                    ),
                    if (isMe) ...[
                      const SizedBox(width: 6),
                      Container(
                        padding: const EdgeInsets.symmetric(
                            horizontal: 6, vertical: 2),
                        decoration: BoxDecoration(
                          color: WordleFinalPodiumView._green,
                          borderRadius: BorderRadius.circular(6),
                        ),
                        child: Text(
                          text('SEN', 'YOU', 'DU', 'TÚ'),
                          style: const TextStyle(
                            color: Colors.white,
                            fontSize: 10,
                            fontWeight: FontWeight.w900,
                          ),
                        ),
                      ),
                    ],
                  ],
                ),
                Text(
                  text(
                    '${standing.wins}/$totalRounds tur kazandı',
                    'Won ${standing.wins}/$totalRounds rounds',
                    '${standing.wins}/$totalRounds Runden gewonnen',
                    'Ganó ${standing.wins}/$totalRounds rondas',
                  ),
                  style: const TextStyle(
                    fontSize: 12,
                    color: Colors.black54,
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ],
            ),
          ),
          Text(
            '${standing.score} ${text.points}',
            style: const TextStyle(
              fontSize: 17,
              fontWeight: FontWeight.w900,
              color: WordleFinalPodiumView._green,
            ),
          ),
        ],
      ),
    );
  }
}
