import 'dart:math';

import 'package:cloud_firestore/cloud_firestore.dart';

import '../database/database_manifest.dart';
import '../services/game_leaderboard.dart';
import '../services/multiplayer_scores.dart';
import '../wordle/wordle_options.dart' show WordleSpelling;

class KelimeAviTile {
  const KelimeAviTile({
    required this.letter,
    required this.keyLetter,
    required this.points,
    this.multiplier = 1,
  });

  final String letter;
  final String keyLetter;
  final int points;
  final int multiplier;

  Map<String, Object> toJson() => {
        'l': letter,
        'k': keyLetter,
        'p': points,
        'm': multiplier,
      };

  static KelimeAviTile? fromJson(Object? raw) {
    if (raw is! Map) return null;
    final letter = raw['l'];
    final keyLetter = raw['k'];
    final points = raw['p'];
    final multiplier = raw['m'];
    if (letter is! String ||
        letter.isEmpty ||
        keyLetter is! String ||
        keyLetter.isEmpty ||
        points is! int ||
        points < 1 ||
        points > 12 ||
        multiplier is! int ||
        (multiplier != 1 && multiplier != 2 && multiplier != 3)) {
      return null;
    }
    return KelimeAviTile(
      letter: letter,
      keyLetter: keyLetter,
      points: points,
      multiplier: multiplier,
    );
  }
}

class KelimeAviTrieNode {
  final Map<String, KelimeAviTrieNode> children = {};
  bool isWord = false;
  String? word;
}

class KelimeAviTrie {
  final KelimeAviTrieNode root = KelimeAviTrieNode();
  int _wordCount = 0;

  int get wordCount => _wordCount;

  void insert(String normalizedWord) {
    if (normalizedWord.length < 3 || normalizedWord.length > 16) return;
    var node = root;
    for (var i = 0; i < normalizedWord.length; i++) {
      final ch = normalizedWord[i];
      node = node.children.putIfAbsent(ch, KelimeAviTrieNode.new);
    }
    if (!node.isWord) {
      node.isWord = true;
      node.word = normalizedWord;
      _wordCount++;
    }
  }

  bool contains(String normalizedWord) {
    var node = root;
    for (var i = 0; i < normalizedWord.length; i++) {
      final next = node.children[normalizedWord[i]];
      if (next == null) return false;
      node = next;
    }
    return node.isWord;
  }
}

class KelimeAviBoard {
  const KelimeAviBoard({
    required this.language,
    required this.tiles,
    required this.validWords,
    required this.countsByLength,
  });

  static const int gridSize = 4;
  static const int tileCount = gridSize * gridSize;

  final DatabaseLanguage language;
  final List<KelimeAviTile> tiles;

  /// Normalized lowercase keys of all valid 3..16 letter words on this board.
  final Set<String> validWords;

  /// Word count grouped by word length, sorted ascending by key.
  final Map<int, int> countsByLength;

  int get totalWords => validWords.length;

  /// Returns the base tile index (0..15) shown at visual position [visualIndex]
  /// after [quarterTurns] clockwise 90° rotations.
  static int visualToBase(int visualIndex, int quarterTurns) {
    final turns = ((quarterTurns % 4) + 4) % 4;
    var row = visualIndex ~/ gridSize;
    var col = visualIndex % gridSize;
    for (var i = 0; i < turns; i++) {
      final nextRow = gridSize - 1 - col;
      final nextCol = row;
      row = nextRow;
      col = nextCol;
    }
    return row * gridSize + col;
  }

  /// Checks whether two base tile indices are 8-way adjacent on the 4×4 board.
  static bool areAdjacent(int a, int b) {
    if (a == b || a < 0 || a >= tileCount || b < 0 || b >= tileCount) {
      return false;
    }
    final dr = (a ~/ gridSize - b ~/ gridSize).abs();
    final dc = (a % gridSize - b % gridSize).abs();
    return dr <= 1 && dc <= 1;
  }

  /// Validates a sequence of base indices and returns the normalized word key.
  String? wordKeyForPath(List<int> path) {
    if (path.isEmpty) return null;
    final seen = <int>{};
    final buffer = StringBuffer();
    for (var i = 0; i < path.length; i++) {
      final idx = path[i];
      if (idx < 0 || idx >= tileCount || !seen.add(idx)) return null;
      if (i > 0 && !areAdjacent(path[i - 1], idx)) return null;
      buffer.write(tiles[idx].keyLetter);
    }
    return buffer.toString();
  }

  String displayWordForPath(List<int> path) {
    final buffer = StringBuffer();
    for (final idx in path) {
      if (idx >= 0 && idx < tileCount) {
        buffer.write(tiles[idx].letter);
      }
    }
    return buffer.toString();
  }

  String displayWord(String normalizedKey) =>
      WordleSpelling.display(normalizedKey, language);

  /// Calculates points for a valid swiped path:
  /// sum of (tile.points * tile.multiplier) + length bonus for 5+ letter words.
  int scorePath(List<int> path) {
    var total = 0;
    for (final idx in path) {
      final tile = tiles[idx];
      total += tile.points * tile.multiplier;
    }
    if (path.length >= 5) {
      total += (path.length - 4) * 3;
    }
    return total;
  }

  Map<String, Object> toJson() => {
        'language': language.name,
        'tiles': [for (final tile in tiles) tile.toJson()],
      };

  static List<KelimeAviTile>? parseTiles(
      Object? raw, DatabaseLanguage expectedLanguage) {
    if (raw is! Map || raw['language'] != expectedLanguage.name) return null;
    final rawTiles = raw['tiles'];
    if (rawTiles is! List || rawTiles.length != tileCount) return null;
    final parsed = <KelimeAviTile>[];
    for (final item in rawTiles) {
      final tile = KelimeAviTile.fromJson(item);
      if (tile == null) return null;
      parsed.add(tile);
    }
    return parsed;
  }
}

class KelimeAviEngine {
  static const int minWordLength = 3;
  static const int maxWordLength = 16;
  static const List<int> allowedDurations = [60, 90, 120];
  static const int defaultDurationSeconds = 90;

  static const _neighbors = <List<int>>[
    [1, 4, 5],
    [0, 2, 4, 5, 6],
    [1, 3, 5, 6, 7],
    [2, 6, 7],
    [0, 1, 5, 8, 9],
    [0, 1, 2, 4, 6, 8, 9, 10],
    [1, 2, 3, 5, 7, 9, 10, 11],
    [2, 3, 6, 10, 11],
    [4, 5, 9, 12, 13],
    [4, 5, 6, 8, 10, 12, 13, 14],
    [5, 6, 7, 9, 11, 13, 14, 15],
    [6, 7, 10, 14, 15],
    [8, 9, 13],
    [8, 9, 10, 12, 14],
    [9, 10, 11, 13, 15],
    [10, 11, 14],
  ];

  static const Map<DatabaseLanguage, List<({String ch, int weight, int points})>>
      _letterProfiles = {
    DatabaseLanguage.tr: [
      (ch: 'a', weight: 12, points: 1),
      (ch: 'e', weight: 10, points: 1),
      (ch: 'i', weight: 9, points: 1),
      (ch: 'k', weight: 7, points: 1),
      (ch: 'l', weight: 7, points: 1),
      (ch: 'r', weight: 7, points: 1),
      (ch: 'n', weight: 7, points: 1),
      (ch: 't', weight: 6, points: 1),
      (ch: 'ı', weight: 6, points: 1),
      (ch: 'm', weight: 5, points: 2),
      (ch: 's', weight: 5, points: 2),
      (ch: 'd', weight: 5, points: 2),
      (ch: 'u', weight: 4, points: 2),
      (ch: 'y', weight: 4, points: 2),
      (ch: 'o', weight: 4, points: 2),
      (ch: 'b', weight: 4, points: 2),
      (ch: 'ü', weight: 3, points: 3),
      (ch: 'ş', weight: 3, points: 3),
      (ch: 'z', weight: 3, points: 3),
      (ch: 'g', weight: 3, points: 3),
      (ch: 'ç', weight: 2, points: 4),
      (ch: 'h', weight: 2, points: 4),
      (ch: 'p', weight: 2, points: 4),
      (ch: 'c', weight: 2, points: 4),
      (ch: 'v', weight: 2, points: 5),
      (ch: 'ö', weight: 2, points: 5),
      (ch: 'f', weight: 1, points: 6),
      (ch: 'ğ', weight: 1, points: 6),
      (ch: 'j', weight: 1, points: 8),
    ],
    DatabaseLanguage.en: [
      (ch: 'e', weight: 12, points: 1),
      (ch: 'a', weight: 9, points: 1),
      (ch: 't', weight: 9, points: 1),
      (ch: 'o', weight: 8, points: 1),
      (ch: 'i', weight: 8, points: 1),
      (ch: 'n', weight: 7, points: 1),
      (ch: 's', weight: 7, points: 1),
      (ch: 'r', weight: 7, points: 1),
      (ch: 'l', weight: 6, points: 1),
      (ch: 'd', weight: 5, points: 2),
      (ch: 'c', weight: 4, points: 2),
      (ch: 'u', weight: 4, points: 2),
      (ch: 'm', weight: 4, points: 2),
      (ch: 'p', weight: 4, points: 2),
      (ch: 'h', weight: 4, points: 3),
      (ch: 'g', weight: 3, points: 3),
      (ch: 'b', weight: 3, points: 3),
      (ch: 'f', weight: 2, points: 4),
      (ch: 'y', weight: 2, points: 4),
      (ch: 'w', weight: 2, points: 4),
      (ch: 'k', weight: 2, points: 5),
      (ch: 'v', weight: 2, points: 5),
      (ch: 'x', weight: 1, points: 7),
      (ch: 'z', weight: 1, points: 7),
      (ch: 'j', weight: 1, points: 8),
      (ch: 'q', weight: 1, points: 8),
    ],
    DatabaseLanguage.de: [
      (ch: 'e', weight: 14, points: 1),
      (ch: 'n', weight: 10, points: 1),
      (ch: 'i', weight: 8, points: 1),
      (ch: 's', weight: 8, points: 1),
      (ch: 'r', weight: 8, points: 1),
      (ch: 'a', weight: 7, points: 1),
      (ch: 't', weight: 7, points: 1),
      (ch: 'd', weight: 5, points: 2),
      (ch: 'h', weight: 5, points: 2),
      (ch: 'u', weight: 5, points: 2),
      (ch: 'l', weight: 5, points: 2),
      (ch: 'c', weight: 4, points: 2),
      (ch: 'g', weight: 4, points: 2),
      (ch: 'm', weight: 4, points: 3),
      (ch: 'o', weight: 4, points: 3),
      (ch: 'b', weight: 3, points: 3),
      (ch: 'w', weight: 3, points: 3),
      (ch: 'f', weight: 3, points: 4),
      (ch: 'k', weight: 3, points: 4),
      (ch: 'z', weight: 2, points: 4),
      (ch: 'p', weight: 2, points: 4),
      (ch: 'v', weight: 2, points: 5),
      (ch: 'ä', weight: 2, points: 5),
      (ch: 'ö', weight: 1, points: 6),
      (ch: 'ü', weight: 2, points: 5),
      (ch: 'j', weight: 1, points: 7),
    ],
    DatabaseLanguage.es: [
      (ch: 'e', weight: 13, points: 1),
      (ch: 'a', weight: 12, points: 1),
      (ch: 'o', weight: 9, points: 1),
      (ch: 's', weight: 8, points: 1),
      (ch: 'r', weight: 7, points: 1),
      (ch: 'n', weight: 7, points: 1),
      (ch: 'i', weight: 7, points: 1),
      (ch: 'd', weight: 5, points: 2),
      (ch: 'l', weight: 6, points: 1),
      (ch: 'c', weight: 5, points: 2),
      (ch: 't', weight: 5, points: 2),
      (ch: 'u', weight: 5, points: 2),
      (ch: 'm', weight: 4, points: 2),
      (ch: 'p', weight: 4, points: 2),
      (ch: 'b', weight: 3, points: 3),
      (ch: 'g', weight: 3, points: 3),
      (ch: 'v', weight: 2, points: 4),
      (ch: 'y', weight: 2, points: 4),
      (ch: 'q', weight: 1, points: 6),
      (ch: 'h', weight: 2, points: 4),
      (ch: 'f', weight: 2, points: 5),
      (ch: 'z', weight: 2, points: 5),
      (ch: 'j', weight: 1, points: 6),
      (ch: 'ñ', weight: 1, points: 7),
    ],
  };

  static int pointsForLetter(String normalizedLetter, DatabaseLanguage language) {
    final profile = _letterProfiles[language]!;
    for (final entry in profile) {
      if (entry.ch == normalizedLetter) return entry.points;
    }
    return 3;
  }

  /// Solves all valid words on a 4×4 board using Trie-pruned DFS in ~5–20 ms.
  static Set<String> solve(List<KelimeAviTile> tiles, KelimeAviTrie trie) {
    assert(tiles.length == KelimeAviBoard.tileCount);
    final found = <String>{};
    final visited = List<bool>.filled(KelimeAviBoard.tileCount, false);

    void dfs(int index, KelimeAviTrieNode node) {
      final next = node.children[tiles[index].keyLetter];
      if (next == null) return;
      if (next.isWord && next.word != null) {
        found.add(next.word!);
      }
      visited[index] = true;
      for (final neighbor in _neighbors[index]) {
        if (!visited[neighbor]) {
          dfs(neighbor, next);
        }
      }
      visited[index] = false;
    }

    for (var i = 0; i < KelimeAviBoard.tileCount; i++) {
      dfs(i, trie.root);
    }
    return found;
  }

  static Map<int, int> countByLength(Iterable<String> words) {
    final counts = <int, int>{};
    for (final word in words) {
      counts[word.length] = (counts[word.length] ?? 0) + 1;
    }
    final sortedKeys = counts.keys.toList()..sort();
    return {for (final k in sortedKeys) k: counts[k]!};
  }

  static KelimeAviBoard buildFromTiles({
    required DatabaseLanguage language,
    required List<KelimeAviTile> tiles,
    required KelimeAviTrie trie,
  }) {
    final valid = solve(tiles, trie);
    return KelimeAviBoard(
      language: language,
      tiles: List<KelimeAviTile>.unmodifiable(tiles),
      validWords: Set<String>.unmodifiable(valid),
      countsByLength: Map<int, int>.unmodifiable(countByLength(valid)),
    );
  }

  /// Generates a rich 4×4 board by optionally snaking a real seed word
  /// and picking the highest-quality board across several fast candidates.
  static KelimeAviBoard generateBoard({
    required DatabaseLanguage language,
    required KelimeAviTrie trie,
    List<String> seedWords = const [],
    Random? random,
    int minWordsTarget = 40,
    int maxAttempts = 18,
  }) {
    final rng = random ?? Random();
    final bag = <String>[];
    for (final entry in _letterProfiles[language]!) {
      for (var i = 0; i < entry.weight; i++) {
        bag.add(entry.ch);
      }
    }

    KelimeAviBoard? best;
    var bestScore = -1;

    for (var attempt = 0; attempt < maxAttempts; attempt++) {
      final letters = List<String?>.filled(KelimeAviBoard.tileCount, null);

      if (seedWords.isNotEmpty) {
        final seed = seedWords[rng.nextInt(seedWords.length)];
        _snakeWordIntoGrid(seed, letters, rng);
      }

      for (var i = 0; i < KelimeAviBoard.tileCount; i++) {
        letters[i] ??= bag[rng.nextInt(bag.length)];
      }

      final multipliers = List<int>.filled(KelimeAviBoard.tileCount, 1);
      final indices = List<int>.generate(KelimeAviBoard.tileCount, (i) => i)
        ..shuffle(rng);
      multipliers[indices[0]] = 3;
      multipliers[indices[1]] = 3;
      multipliers[indices[2]] = 2;

      final tiles = [
        for (var i = 0; i < KelimeAviBoard.tileCount; i++)
          KelimeAviTile(
            letter: WordleSpelling.display(letters[i]!, language),
            keyLetter: letters[i]!,
            points: pointsForLetter(letters[i]!, language),
            multiplier: multipliers[i],
          ),
      ];

      final valid = solve(tiles, trie);
      final longWords = valid.where((w) => w.length >= 6).length;
      final quality = valid.length + longWords * 4;

      if (quality > bestScore) {
        bestScore = quality;
        best = KelimeAviBoard(
          language: language,
          tiles: List<KelimeAviTile>.unmodifiable(tiles),
          validWords: Set<String>.unmodifiable(valid),
          countsByLength: Map<int, int>.unmodifiable(countByLength(valid)),
        );
      }

      if (valid.length >= minWordsTarget && longWords >= 3) {
        break;
      }
    }

    return best!;
  }

  static void _snakeWordIntoGrid(
      String word, List<String?> grid, Random rng) {
    if (word.length < 5 || word.length > 9) return;
    final starts = List<int>.generate(KelimeAviBoard.tileCount, (i) => i)
      ..shuffle(rng);

    for (final start in starts.take(6)) {
      final path = <int>[start];
      final used = <int>{start};
      var ok = true;
      for (var step = 1; step < word.length; step++) {
        final candidates = [
          for (final n in _neighbors[path.last])
            if (!used.contains(n)) n,
        ];
        if (candidates.isEmpty) {
          ok = false;
          break;
        }
        final pick = candidates[rng.nextInt(candidates.length)];
        path.add(pick);
        used.add(pick);
      }
      if (ok) {
        for (var i = 0; i < word.length; i++) {
          grid[path[i]] = word[i];
        }
        return;
      }
    }
  }

  /// Saves solo or multiplayer score to the language-specific collection.
  static Future<void> skorKaydet({
    required String oyuncuAdi,
    required int kazanilanPuan,
    required bool isArena,
    String? macId,
    DatabaseLanguage? language,
  }) async {
    final temizAd = oyuncuAdi.trim();
    if (temizAd.isEmpty || temizAd == 'Misafir' || kazanilanPuan <= 0) return;

    if (isArena && macId != null) {
      await saveMultiplayerScore(
        collection: GameLeaderboard.kelimeAvi.collectionName(language),
        player: temizAd,
        matchId: macId,
        points: kazanilanPuan,
      );
      return;
    }

    await GameLeaderboard.kelimeAvi
        .scores(language)
        .doc(temizAd)
        .set({
      'oyuncuAdi': temizAd,
      'toplamPuan': FieldValue.increment(kazanilanPuan),
      'sonGuncelleme': FieldValue.serverTimestamp(),
      isArena ? 'pvpPuan' : 'soloPuan': FieldValue.increment(kazanilanPuan),
    }, SetOptions(merge: true));
  }
}
