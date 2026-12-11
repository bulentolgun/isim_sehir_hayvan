import 'dart:math';

import '../database/database_manager.dart';
import '../database/database_runtime.dart';
import 'kelime_avi_engine.dart';

class KelimeAviOptions {
  const KelimeAviOptions({
    this.language = DatabaseLanguage.tr,
    this.durationSeconds = KelimeAviEngine.defaultDurationSeconds,
  });

  final DatabaseLanguage language;
  final int durationSeconds;

  void validate() {
    if (!KelimeAviEngine.allowedDurations.contains(durationSeconds)) {
      throw const FormatException('Invalid Word Hunt duration');
    }
  }
}

class KelimeAviRoomConfig {
  KelimeAviRoomConfig(this.options, this.revision) {
    options.validate();
    if (revision.packageId != '${options.language.name}_kelime_zinciri' ||
        !_version.hasMatch(revision.version) ||
        !_version.hasMatch(revision.schemaVersion) ||
        !_sha.hasMatch(revision.databaseSha256)) {
      throw const FormatException(
          'Kelime Avı paket kimliği veya sürümü geçersiz.');
    }
  }

  static const gameType = 'KELIME_AVI';
  static const field = 'kelimeAviConfig';
  static const verifiedField = 'kelimeAviVerified';
  static const boardField = 'kelimeAviBoard';
  static final _version = RegExp(r'^\d{1,9}\.\d{1,9}\.\d{1,9}$');
  static final _sha = RegExp(r'^[0-9a-f]{64}$');

  final KelimeAviOptions options;
  final DatabaseRevision revision;

  Map<String, Object> toJson() => {
        'language': options.language.name,
        'durationSeconds': options.durationSeconds,
        'packageId': revision.packageId,
        'version': revision.version,
        'schemaVersion': revision.schemaVersion,
        'databaseSha256': revision.databaseSha256,
      };

  String get identity => toJson().values.join(':');

  static KelimeAviRoomConfig read(Map<String, dynamic> room) {
    final value = room[field];
    if (room['oyunTuru'] == gameType && value is Map) {
      final language = DatabaseLanguage.values.asNameMap()[value['language']];
      final duration = value['durationSeconds'];
      final id = value['packageId'];
      final version = value['version'];
      final schema = value['schemaVersion'];
      final sha = value['databaseSha256'];
      if (language != null &&
          room['odaDili'] == language.name &&
          duration is int &&
          KelimeAviEngine.allowedDurations.contains(duration) &&
          id is String &&
          version is String &&
          schema is String &&
          sha is String) {
        return KelimeAviRoomConfig(
          KelimeAviOptions(language: language, durationSeconds: duration),
          (
            packageId: id,
            version: version,
            schemaVersion: schema,
            databaseSha256: sha,
          ),
        );
      }
    }
    throw const FormatException('Kelime Avı odasının veri paketi uyumsuz.');
  }

  bool allowsPlay(Map<String, dynamic> room, Iterable<String> players) {
    try {
      final verified = room[verifiedField];
      return read(room).identity == identity &&
          verified is Map &&
          players.isNotEmpty &&
          players.every((player) => verified[player] == identity);
    } on FormatException {
      return false;
    }
  }
}

class _CachedTrie {
  const _CachedTrie(this.trie, this.seeds);

  final KelimeAviTrie trie;
  final List<String> seeds;
}

class KelimeAviDictionary {
  KelimeAviDictionary._(this.config, this._trie, this._seeds);

  // Uses the largest bundled multilingual word package (kelime_zinciri.db.gz):
  // TR 54.190, EN 388.950, DE 125.327, ES 65.990 words.
  static const _game = DatabaseGame.sonHarf;
  static final _cache = <String, _CachedTrie>{};

  final KelimeAviRoomConfig config;
  final KelimeAviTrie _trie;
  final List<String> _seeds;

  KelimeAviOptions get options => config.options;
  int get wordCount => _trie.wordCount;

  static Future<KelimeAviDictionary> open(
    DatabaseManager manager,
    KelimeAviOptions options, {
    DatabaseRevision? requiredRevision,
  }) async {
    options.validate();
    final installed = await manager.ensurePackage(
      _game,
      options.language,
      requiredRevision: requiredRevision,
    );
    final revision = installed.package.revision;
    final cacheKey = '${revision.packageId}:${revision.databaseSha256}';
    final cached = _cache[cacheKey];
    if (cached != null) {
      return KelimeAviDictionary._(
        KelimeAviRoomConfig(options, revision),
        cached.trie,
        cached.seeds,
      );
    }

    final loaded = await manager.withDatabase(
      _game,
      options.language,
      (db) async {
        final trie = KelimeAviTrie();
        final answerRows = await db.rawQuery(
          'SELECT word FROM answer_pool WHERE length BETWEEN ? AND ?',
          [KelimeAviEngine.minWordLength, KelimeAviEngine.maxWordLength],
        );
        for (final row in answerRows) {
          final w = row['word'] as String?;
          if (w != null) trie.insert(w);
        }

        final seedRows = await db.rawQuery(
          'SELECT word FROM question_pool WHERE length BETWEEN 6 AND 8 '
          'ORDER BY RANDOM() LIMIT 400',
        );
        final seeds = <String>[];
        for (final row in seedRows) {
          final w = row['word'] as String?;
          if (w != null && w.length >= 6 && w.length <= 8) {
            seeds.add(w);
          }
        }
        return _CachedTrie(trie, List<String>.unmodifiable(seeds));
      },
      requiredRevision: revision,
    );

    _cache[cacheKey] = loaded;
    return KelimeAviDictionary._(
      KelimeAviRoomConfig(options, revision),
      loaded.trie,
      loaded.seeds,
    );
  }

  static Future<KelimeAviDictionary> prepare(
    KelimeAviOptions options, {
    DatabaseRevision? requiredRevision,
  }) async {
    var manager = await GameDatabaseRuntime.open();
    if (requiredRevision != null &&
        manager.packageFor(_game, options.language).revision !=
            requiredRevision &&
        await manager.findInstalled(
              _game,
              options.language,
              requiredRevision: requiredRevision,
            ) ==
            null) {
      manager = await GameDatabaseRuntime.refresh();
    }
    return open(manager, options, requiredRevision: requiredRevision);
  }

  KelimeAviBoard generateBoard({Random? random}) =>
      KelimeAviEngine.generateBoard(
        language: options.language,
        trie: _trie,
        seedWords: _seeds,
        random: random,
      );

  KelimeAviBoard? decodeBoard(Object? raw) {
    final tiles = KelimeAviBoard.parseTiles(raw, options.language);
    if (tiles == null) return null;
    return KelimeAviEngine.buildFromTiles(
      language: options.language,
      tiles: tiles,
      trie: _trie,
    );
  }
}
