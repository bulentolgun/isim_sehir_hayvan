import 'dart:math';

import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_core/firebase_core.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../database/database_manifest.dart';
import '../services/game_leaderboard.dart';
import 'dx_ball_levels.dart';

typedef DxBallScoreEntry = ({
  String playerId,
  String name,
  int points,
  int maxLevel,
  int totalStars,
  int rank,
});

class DxBallProgress {
  const DxBallProgress({
    required this.unlockedLevel,
    required this.starsByLevel,
  });

  final int unlockedLevel;
  final Map<int, int> starsByLevel;

  int starsFor(int levelNumber) => starsByLevel[levelNumber] ?? 0;

  int get totalStars =>
      starsByLevel.values.fold<int>(0, (total, value) => total + value);
}

class DxBallScores {
  DxBallScores(this.playerName, {DatabaseLanguage? language})
      : language = GameLeaderboard.resolveLanguage(language);

  final String playerName;
  final DatabaseLanguage language;
  Future<void> _syncQueue = Future.value();

  static const String _prefUnlockedKey = 'dx_ball_unlocked_level';
  static const String _prefStarsPrefix = 'dx_ball_stars_';
  static const String _prefSoundKey = 'dx_ball_sound_enabled';

  /// Deterministic document ID derived solely from the player's name so the
  /// same player never creates duplicate rows across sessions or devices.
  static String? normalizedPlayerId(String playerName) {
    final trimmed = playerName.trim();
    if (trimmed.isEmpty || trimmed.toLowerCase() == 'misafir') return null;
    return trimmed.toLowerCase().replaceAll('/', '_');
  }

  String? get playerId {
    if (Firebase.apps.isEmpty) return null;
    return normalizedPlayerId(playerName);
  }

  CollectionReference<Map<String, dynamic>> get _players =>
      GameLeaderboard.dxBall.scores(language);

  /// Merges any duplicate player-name entries defensively and computes ranks.
  static List<DxBallScoreEntry> deduplicateAndRank(
    Iterable<
            ({
              String docId,
              String name,
              int points,
              int maxLevel,
              int totalStars,
            })>
        rawEntries,
  ) {
    final merged = <String,
        ({
          String playerId,
          String name,
          int points,
          int maxLevel,
          int totalStars,
        })>{};

    for (final entry in rawEntries) {
      final key = normalizedPlayerId(entry.name);
      if (key == null || entry.points <= 0) continue;
      final existing = merged[key];
      if (existing == null) {
        merged[key] = (
          playerId: key,
          name: entry.name.trim(),
          points: entry.points,
          maxLevel: entry.maxLevel,
          totalStars: entry.totalStars,
        );
      } else {
        merged[key] = (
          playerId: existing.playerId,
          name: existing.name,
          points: existing.points + entry.points,
          maxLevel: max(existing.maxLevel, entry.maxLevel),
          totalStars: max(existing.totalStars, entry.totalStars),
        );
      }
    }

    final sorted = merged.values.toList()
      ..sort((a, b) {
        final cmp = b.points.compareTo(a.points);
        return cmp != 0
            ? cmp
            : a.name.toLowerCase().compareTo(b.name.toLowerCase());
      });

    final ranked = <DxBallScoreEntry>[];
    for (final item in sorted) {
      final rank = ranked.isNotEmpty && ranked.last.points == item.points
          ? ranked.last.rank
          : ranked.length + 1;
      ranked.add((
        playerId: item.playerId,
        name: item.name,
        points: item.points,
        maxLevel: item.maxLevel,
        totalStars: item.totalStars,
        rank: rank,
      ));
    }
    return ranked;
  }

  Stream<List<DxBallScoreEntry>> watch() async* {
    if (Firebase.apps.isEmpty) {
      yield const [];
      return;
    }
    yield* _players
        .where('toplamPuan', isGreaterThan: 0)
        .orderBy('toplamPuan', descending: true)
        .limit(100)
        .snapshots()
        .map((snapshot) {
      final entries = <({
        String docId,
        String name,
        int points,
        int maxLevel,
        int totalStars,
      })>[];
      for (final doc in snapshot.docs) {
        final data = doc.data();
        final name = data['oyuncuAdi'];
        final rawPoints = data['toplamPuan'];
        if (name is! String || name.trim().isEmpty || rawPoints is! num) {
          continue;
        }
        entries.add((
          docId: doc.id,
          name: name,
          points: rawPoints.toInt(),
          maxLevel: (data['enYuksekBolum'] as num?)?.toInt() ?? 1,
          totalStars: (data['toplamYildiz'] as num?)?.toInt() ?? 0,
        ));
      }
      return deduplicateAndRank(entries);
    });
  }

  /// Looks up the current player's exact rank and cumulative score even if
  /// they are outside the top 100.
  Future<({int? rank, int score})> lookupPlayerStanding() async {
    final id = playerId;
    if (id == null) return (rank: null, score: 0);
    try {
      final doc = await _players.doc(id).get();
      if (!doc.exists || doc.data() == null) return (rank: null, score: 0);
      final points = (doc.data()!['toplamPuan'] as num?)?.toInt() ?? 0;
      if (points <= 0) return (rank: null, score: 0);
      final above = await _players
          .where('toplamPuan', isGreaterThan: points)
          .count()
          .get();
      return (rank: (above.count ?? 0) + 1, score: points);
    } catch (_) {
      return (rank: null, score: 0);
    }
  }

  String _pendingDeltaKey(String id) =>
      'dx_ball_pending_delta_${language.name}_$id';
  String _pendingLevelKey(String id) =>
      'dx_ball_pending_level_${language.name}_$id';
  String _pendingStarsKey(String id) =>
      'dx_ball_pending_stars_${language.name}_$id';

  /// Accumulates [addedScore] for the current player (never creating duplicate
  /// player entries) and syncs it to Firestore for the active language.
  Future<void> saveCompletedScore(
    int addedScore, {
    int? clearedLevel,
    int? totalStars,
  }) async {
    final id = playerId;
    if (id == null || addedScore <= 0) return;

    final prefs = await SharedPreferences.getInstance();
    final deltaKey = _pendingDeltaKey(id);
    await prefs.setInt(deltaKey, (prefs.getInt(deltaKey) ?? 0) + addedScore);

    if (clearedLevel != null && clearedLevel > 0) {
      final lvlKey = _pendingLevelKey(id);
      await prefs.setInt(lvlKey, max(prefs.getInt(lvlKey) ?? 1, clearedLevel));
    }
    if (totalStars != null && totalStars >= 0) {
      final starsKey = _pendingStarsKey(id);
      await prefs.setInt(starsKey, max(prefs.getInt(starsKey) ?? 0, totalStars));
    }

    await syncPendingScores();
  }

  Future<void> syncPendingScores() {
    final sync = _syncQueue.then((_) => _syncPendingScores());
    _syncQueue = sync.then<void>((_) {}, onError: (Object _, StackTrace __) {});
    return sync;
  }

  Future<void> _syncPendingScores() async {
    final id = playerId;
    if (id == null) return;

    final prefs = await SharedPreferences.getInstance();
    final deltaKey = _pendingDeltaKey(id);
    final pendingDelta = prefs.getInt(deltaKey) ?? 0;
    if (pendingDelta <= 0) return;

    final pendingLevel = prefs.getInt(_pendingLevelKey(id)) ?? 1;
    final pendingStars = prefs.getInt(_pendingStarsKey(id)) ?? 0;

    final profile = _players.doc(id);
    await profile.firestore.runTransaction((transaction) async {
      final current = (await transaction.get(profile)).data();
      final prevTotal = (current?['toplamPuan'] as num?)?.toInt() ?? 0;
      final prevLevel = (current?['enYuksekBolum'] as num?)?.toInt() ?? 1;
      final prevStars = (current?['toplamYildiz'] as num?)?.toInt() ?? 0;

      transaction.set(
        profile,
        {
          'oyuncuAdi': playerName.trim(),
          'toplamPuan': prevTotal + pendingDelta,
          'enYuksekBolum': max(prevLevel, pendingLevel),
          'toplamYildiz': max(prevStars, pendingStars),
          'sonGuncelleme': FieldValue.serverTimestamp(),
        },
        SetOptions(merge: true),
      );
    });

    final remaining = (prefs.getInt(deltaKey) ?? 0) - pendingDelta;
    if (remaining <= 0) {
      await prefs.remove(deltaKey);
    } else {
      await prefs.setInt(deltaKey, remaining);
    }
  }

  static Future<DxBallProgress> loadProgress() async {
    final prefs = await SharedPreferences.getInstance();
    final unlocked =
        (prefs.getInt(_prefUnlockedKey) ?? 1).clamp(1, DxBallLevels.all.length);
    final stars = <int, int>{};
    for (var i = 1; i <= DxBallLevels.all.length; i++) {
      final s = prefs.getInt('$_prefStarsPrefix$i') ?? 0;
      if (s > 0) stars[i] = s.clamp(0, 3);
    }
    return DxBallProgress(unlockedLevel: unlocked, starsByLevel: stars);
  }

  static Future<DxBallProgress> recordLevelClear(
      int levelNumber, int stars) async {
    final prefs = await SharedPreferences.getInstance();
    final clampedStars = stars.clamp(1, 3);
    final starKey = '$_prefStarsPrefix$levelNumber';
    final prevStars = prefs.getInt(starKey) ?? 0;
    if (clampedStars > prevStars) {
      await prefs.setInt(starKey, clampedStars);
    }

    final prevUnlocked = prefs.getInt(_prefUnlockedKey) ?? 1;
    final nextUnlocked =
        min(DxBallLevels.all.length, max(prevUnlocked, levelNumber + 1));
    if (nextUnlocked > prevUnlocked) {
      await prefs.setInt(_prefUnlockedKey, nextUnlocked);
    }

    return loadProgress();
  }

  static Future<bool> loadSoundEnabled() async {
    final prefs = await SharedPreferences.getInstance();
    return prefs.getBool(_prefSoundKey) ?? true;
  }

  static Future<void> saveSoundEnabled(bool enabled) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setBool(_prefSoundKey, enabled);
  }
}
