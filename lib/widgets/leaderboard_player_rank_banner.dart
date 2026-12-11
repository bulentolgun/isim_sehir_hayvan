import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/material.dart';

import '../database/database_manifest.dart';

/// Pure UI card pinned at the top of a leaderboard so the current player
/// always sees their own name, rank, and score at a glance.
class PlayerRankBannerCard extends StatelessWidget {
  const PlayerRankBannerCard({
    super.key,
    required this.playerName,
    required this.language,
    required this.accentColor,
    required this.darkColor,
    required this.lightColor,
    this.rank,
    this.score,
    this.scoreText,
    this.pointsSuffix = '',
    this.isGuest = false,
    this.loading = false,
  });

  final String playerName;
  final DatabaseLanguage language;
  final Color accentColor;
  final Color darkColor;
  final Color lightColor;
  final int? rank;
  final int? score;
  final String? scoreText;
  final String pointsSuffix;
  final bool isGuest;
  final bool loading;

  String _t(String tr, String en, String de, String es) =>
      language.text(tr, en, de, es);

  @override
  Widget build(BuildContext context) {
    final trimmed = playerName.trim();
    final guest = isGuest ||
        trimmed.isEmpty ||
        trimmed.toLowerCase() == 'misafir';
    final displayName = guest
        ? _t('Misafir', 'Guest', 'Gast', 'Invitado')
        : trimmed;

    final String rankBadge;
    if (loading) {
      rankBadge = '…';
    } else if (rank == null || rank! <= 0) {
      rankBadge = '—';
    } else if (rank == 1) {
      rankBadge = '🥇';
    } else if (rank == 2) {
      rankBadge = '🥈';
    } else if (rank == 3) {
      rankBadge = '🥉';
    } else {
      rankBadge = '#$rank';
    }

    final String subtitle;
    if (guest) {
      subtitle = _t(
        'Sıralamaya girmek için oyuncu adıyla giriş yap',
        'Sign in with a player name to join the rankings',
        'Melde dich mit einem Spielernamen für die Rangliste an',
        'Inicia sesión con un nombre para entrar en la clasificación',
      );
    } else if (loading) {
      subtitle = _t(
        'Sıran hesaplanıyor...',
        'Calculating your rank...',
        'Dein Platz wird berechnet...',
        'Calculando tu puesto...',
      );
    } else if (rank != null && rank! > 0) {
      subtitle = _t(
        'Senin sıran: $rank. · ${language.label}',
        'Your rank: #$rank · ${language.label}',
        'Dein Platz: #$rank · ${language.label}',
        'Tu puesto: #$rank · ${language.label}',
      );
    } else {
      subtitle = _t(
        'Bu dilde henüz puanın yok · ${language.label}',
        'No score yet in ${language.label}',
        'Noch keine Punkte auf ${language.label}',
        'Aún sin puntuación en ${language.label}',
      );
    }

    final formattedScore = scoreText ??
        (score != null
            ? (pointsSuffix.isEmpty ? '$score' : '$score $pointsSuffix')
            : '0${pointsSuffix.isEmpty ? '' : ' $pointsSuffix'}');

    return Container(
      margin: const EdgeInsets.fromLTRB(12, 10, 12, 6),
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 11),
      decoration: BoxDecoration(
        gradient: LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [lightColor, Colors.white],
        ),
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: accentColor, width: 1.8),
        boxShadow: [
          BoxShadow(
            color: accentColor.withValues(alpha: 0.14),
            blurRadius: 10,
            offset: const Offset(0, 3),
          ),
        ],
      ),
      child: Row(
        children: [
          Container(
            width: 44,
            height: 44,
            alignment: Alignment.center,
            decoration: BoxDecoration(
              color: accentColor,
              borderRadius: BorderRadius.circular(13),
            ),
            child: Text(
              rankBadge,
              style: TextStyle(
                color: Colors.white,
                fontSize: (rank != null && rank! <= 3) ? 22 : 14,
                fontWeight: FontWeight.w900,
              ),
            ),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Flexible(
                      child: Text(
                        displayName,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: TextStyle(
                          fontSize: 15.5,
                          fontWeight: FontWeight.w900,
                          color: darkColor,
                        ),
                      ),
                    ),
                    if (!guest) ...[
                      const SizedBox(width: 6),
                      Container(
                        padding: const EdgeInsets.symmetric(
                            horizontal: 6, vertical: 2),
                        decoration: BoxDecoration(
                          color: accentColor,
                          borderRadius: BorderRadius.circular(6),
                        ),
                        child: Text(
                          _t('SEN', 'YOU', 'DU', 'TÚ'),
                          style: const TextStyle(
                            color: Colors.white,
                            fontSize: 9.5,
                            fontWeight: FontWeight.w900,
                          ),
                        ),
                      ),
                    ],
                  ],
                ),
                const SizedBox(height: 2),
                Text(
                  subtitle,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(
                    fontSize: 12,
                    fontWeight: FontWeight.w700,
                    color: darkColor.withValues(alpha: 0.72),
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(width: 8),
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
            decoration: BoxDecoration(
              color: Colors.white,
              borderRadius: BorderRadius.circular(11),
              border: Border.all(color: accentColor.withValues(alpha: 0.35)),
            ),
            child: Text(
              guest ? '—' : formattedScore,
              style: TextStyle(
                fontSize: 15,
                fontWeight: FontWeight.w900,
                color: accentColor,
              ),
            ),
          ),
        ],
      ),
    );
  }
}

/// Live Firestore-backed pinned banner that computes the current player's
/// exact rank (fast path from [topDocs], or exact Firestore count query if
/// the player is outside the top 100).
class LeaderboardPlayerRankBanner extends StatefulWidget {
  const LeaderboardPlayerRankBanner({
    super.key,
    required this.collection,
    required this.playerName,
    required this.scoreField,
    required this.language,
    required this.accentColor,
    required this.darkColor,
    required this.lightColor,
    this.pointsSuffix = '',
    this.nameFields = const ['oyuncuAdi', 'kullanici_adi'],
    this.topDocs,
  });

  final CollectionReference<Map<String, dynamic>> collection;
  final String playerName;
  final String scoreField;
  final DatabaseLanguage language;
  final Color accentColor;
  final Color darkColor;
  final Color lightColor;
  final String pointsSuffix;
  final List<String> nameFields;
  final List<QueryDocumentSnapshot>? topDocs;

  @override
  State<LeaderboardPlayerRankBanner> createState() =>
      _LeaderboardPlayerRankBannerState();
}

class _LeaderboardPlayerRankBannerState
    extends State<LeaderboardPlayerRankBanner> {
  Future<({int? rank, int score})>? _remoteLookup;

  String get _trimmed => widget.playerName.trim();
  bool get _isGuest => _trimmed.isEmpty || _trimmed.toLowerCase() == 'misafir';

  ({int rank, int score})? _findInTopDocs() {
    final docs = widget.topDocs;
    if (docs == null || _isGuest) return null;
    final lower = _trimmed.toLowerCase();
    for (var i = 0; i < docs.length; i++) {
      final doc = docs[i];
      final data = doc.data() as Map<String, dynamic>? ?? const {};
      var matched = doc.id.toLowerCase() == lower;
      if (!matched) {
        for (final field in widget.nameFields) {
          final value = data[field];
          if (value is String && value.trim().toLowerCase() == lower) {
            matched = true;
            break;
          }
        }
      }
      if (matched) {
        final score = (data[widget.scoreField] as num?)?.toInt() ?? 0;
        if (score <= 0) return null;
        return (rank: i + 1, score: score);
      }
    }
    return null;
  }

  void _refreshRemoteLookup() {
    if (_isGuest || _findInTopDocs() != null) {
      _remoteLookup = null;
      return;
    }
    _remoteLookup = _fetchExactRank();
  }

  Future<({int? rank, int score})> _fetchExactRank() async {
    try {
      final doc = await widget.collection.doc(_trimmed).get();
      if (!doc.exists || doc.data() == null) {
        return (rank: null, score: 0);
      }
      final score = (doc.data()![widget.scoreField] as num?)?.toInt() ?? 0;
      if (score <= 0) return (rank: null, score: 0);
      final above = await widget.collection
          .where(widget.scoreField, isGreaterThan: score)
          .count()
          .get();
      return (rank: (above.count ?? 0) + 1, score: score);
    } catch (_) {
      return (rank: null, score: 0);
    }
  }

  @override
  void initState() {
    super.initState();
    _refreshRemoteLookup();
  }

  @override
  void didUpdateWidget(covariant LeaderboardPlayerRankBanner oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.collection.path != widget.collection.path ||
        oldWidget.scoreField != widget.scoreField ||
        oldWidget.playerName != widget.playerName ||
        oldWidget.topDocs != widget.topDocs) {
      _refreshRemoteLookup();
    }
  }

  @override
  Widget build(BuildContext context) {
    if (_isGuest) {
      return PlayerRankBannerCard(
        playerName: widget.playerName,
        language: widget.language,
        accentColor: widget.accentColor,
        darkColor: widget.darkColor,
        lightColor: widget.lightColor,
        pointsSuffix: widget.pointsSuffix,
        isGuest: true,
      );
    }

    final localHit = _findInTopDocs();
    if (localHit != null) {
      return PlayerRankBannerCard(
        playerName: _trimmed,
        language: widget.language,
        accentColor: widget.accentColor,
        darkColor: widget.darkColor,
        lightColor: widget.lightColor,
        rank: localHit.rank,
        score: localHit.score,
        pointsSuffix: widget.pointsSuffix,
      );
    }

    final future = _remoteLookup;
    if (future == null) {
      return PlayerRankBannerCard(
        playerName: _trimmed,
        language: widget.language,
        accentColor: widget.accentColor,
        darkColor: widget.darkColor,
        lightColor: widget.lightColor,
        score: 0,
        pointsSuffix: widget.pointsSuffix,
      );
    }

    return FutureBuilder<({int? rank, int score})>(
      future: future,
      builder: (context, snapshot) {
        final loading = snapshot.connectionState == ConnectionState.waiting;
        final data = snapshot.data;
        return PlayerRankBannerCard(
          playerName: _trimmed,
          language: widget.language,
          accentColor: widget.accentColor,
          darkColor: widget.darkColor,
          lightColor: widget.lightColor,
          rank: data?.rank,
          score: data?.score ?? 0,
          pointsSuffix: widget.pointsSuffix,
          loading: loading,
        );
      },
    );
  }
}
