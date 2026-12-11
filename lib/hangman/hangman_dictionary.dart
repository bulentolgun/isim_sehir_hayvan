import 'dart:math';

import '../database/database_manager.dart';
import '../database/database_runtime.dart';
import '../harf_al/harf_al_clue_policy.dart';
import '../wordle/wordle_options.dart' show WordleSpelling;
import 'hangman_word_service.dart';

class HangmanOptions {
  const HangmanOptions({
    this.language = DatabaseLanguage.tr,
    this.difficulty = DatabaseDifficulty.easy,
    this.length,
  });

  static const lengths = [4, 5, 6, 7, 8, 9, 10, 11];
  static const difficulties = [
    DatabaseDifficulty.easy,
    DatabaseDifficulty.medium,
    DatabaseDifficulty.hard,
  ];

  final DatabaseLanguage language;
  final DatabaseDifficulty difficulty;
  // A null length lets each round draw from the full 4–11 range.
  final int? length;

  void validate() {
    if (!difficulties.contains(difficulty) ||
        (length != null && !lengths.contains(length))) {
      throw const FormatException('Invalid Hangman difficulty or word length');
    }
  }

  static List<String> keyboard(DatabaseLanguage language,
      {bool classic = false}) {
    const turkish = 'ABCÇDEFGĞHIİJKLMNOÖPRSŞTUÜVYZ';
    return (switch (language) {
      DatabaseLanguage.tr => classic ? turkish : '${turkish}ÂÎÛ',
      DatabaseLanguage.en => 'ABCDEFGHIJKLMNOPQRSTUVWXYZ',
      DatabaseLanguage.de => 'ABCDEFGHIJKLMNOPQRSTUVWXYZÄÖÜẞ',
      DatabaseLanguage.es => 'ABCDEFGHIJKLMNÑOPQRSTUVWXYZÁÉÍÓÚÜ',
    })
        .split('');
  }
}

class HangmanRoomConfig {
  HangmanRoomConfig(this.options, this.revision) {
    options.validate();
    if (revision.packageId != '${options.language.name}_puzzle' ||
        !_version.hasMatch(revision.version) ||
        !_version.hasMatch(revision.schemaVersion) ||
        !_sha.hasMatch(revision.databaseSha256)) {
      throw const FormatException('Invalid Hangman package revision');
    }
  }

  static const gameType = 'ADAM_ASMACA';
  static const field = 'hangmanConfig';
  static const verifiedField = 'hangmanVerified';
  static final _version = RegExp(r'^\d{1,9}\.\d{1,9}\.\d{1,9}$');
  static final _sha = RegExp(r'^[0-9a-f]{64}$');

  final HangmanOptions options;
  final DatabaseRevision revision;

  String get identity => [
        options.language.name,
        options.difficulty.code,
        options.length ?? 'any',
        revision.packageId,
        revision.version,
        revision.schemaVersion,
        revision.databaseSha256,
      ].join(':');

  Map<String, Object?> toJson() => {
        'language': options.language.name,
        'difficulty': options.difficulty.code,
        'length': options.length,
        'packageId': revision.packageId,
        'version': revision.version,
        'schemaVersion': revision.schemaVersion,
        'databaseSha256': revision.databaseSha256,
      };

  static HangmanRoomConfig? read(Map<String, dynamic> room) {
    if (!room.containsKey(field)) return null;
    final value = room[field];
    if (value is! Map || !value.containsKey('length')) {
      throw const FormatException('Invalid Hangman room settings');
    }
    final language = DatabaseLanguage.values.asNameMap()[value['language']];
    final difficulty = value['difficulty'];
    final length = value['length'];
    final id = value['packageId'];
    final version = value['version'];
    final schema = value['schemaVersion'];
    final sha = value['databaseSha256'];
    if (language == null ||
        room['odaDili'] != language.name ||
        difficulty is! int ||
        difficulty < 1 ||
        difficulty > HangmanOptions.difficulties.length ||
        (length != null && length is! int) ||
        id is! String ||
        version is! String ||
        schema is! String ||
        sha is! String) {
      throw const FormatException('Invalid Hangman room settings');
    }
    return HangmanRoomConfig(
      HangmanOptions(
          language: language,
          difficulty: HangmanOptions.difficulties[difficulty - 1],
          length: length as int?),
      (
        packageId: id,
        version: version,
        schemaVersion: schema,
        databaseSha256: sha
      ),
    );
  }

  static bool allowsPlay(Map<String, dynamic> room, HangmanRoomConfig? local,
      Iterable<String> players) {
    try {
      final configured = read(room);
      if (configured?.identity != local?.identity) return false;
      if (configured == null) return true;
      final verified = room[verifiedField];
      return verified is Map &&
          players.isNotEmpty &&
          players.every((player) => verified[player] == configured.identity);
    } on FormatException {
      return false;
    }
  }
}

class HangmanDictionary {
  HangmanDictionary._(this._manager, this.config);

  static const _maxClueLength = 150;

  final DatabaseManager _manager;
  final HangmanRoomConfig config;
  HangmanOptions get options => config.options;

  static Future<HangmanDictionary> open(
      DatabaseManager manager, HangmanOptions options,
      {DatabaseRevision? requiredRevision,
      DatabaseProgressCallback? onProgress}) async {
    options.validate();
    final installed = await manager.ensurePackage(
        DatabaseGame.adamAsmaca, options.language,
        requiredRevision: requiredRevision, onProgress: onProgress);
    return HangmanDictionary._(
        manager, HangmanRoomConfig(options, installed.package.revision));
  }

  static Future<HangmanDictionary> prepare(HangmanOptions options,
      {DatabaseRevision? requiredRevision,
      DatabaseProgressCallback? onProgress}) async {
    var manager = await GameDatabaseRuntime.open();
    if (requiredRevision != null &&
        manager
                .packageFor(DatabaseGame.adamAsmaca, options.language)
                .revision !=
            requiredRevision &&
        await manager.findInstalled(DatabaseGame.adamAsmaca, options.language,
                requiredRevision: requiredRevision) ==
            null) {
      manager = await GameDatabaseRuntime.refresh();
    }
    return open(manager, options,
        requiredRevision: requiredRevision, onProgress: onProgress);
  }

  Future<List<HangmanWord>> pick({int count = 1}) async {
    final letters = WordleSpelling.key(
        HangmanOptions.keyboard(options.language).join(), options.language);
    final rows = await _manager.withDatabase(
      DatabaseGame.adamAsmaca,
      options.language,
      (db) => db.rawQuery('''
        WITH candidates AS (
          SELECT word, RANDOM() AS draw_order
          FROM question_pool
          WHERE difficulty = ? AND length BETWEEN ? AND ?
            AND LENGTH(word) = length AND word NOT GLOB ?
          ORDER BY draw_order LIMIT ?
        )
        SELECT c.word, d.definition
        FROM candidates c
        LEFT JOIN definitions d ON d.word = c.word
          AND LENGTH(TRIM(d.definition)) BETWEEN 10 AND ?
        ORDER BY c.draw_order, d.id
      ''', [
        options.difficulty.code,
        options.length ?? HangmanOptions.lengths.first,
        options.length ?? HangmanOptions.lengths.last,
        '*[^$letters]*',
        max(48, count * 6),
        _maxClueLength,
      ]),
      requiredRevision: config.revision,
    );
    final candidates = <String, String?>{};
    for (final row in rows) {
      final word = row['word']! as String;
      if (candidates[word] != null) continue;
      candidates.putIfAbsent(word, () => null);
      final definition = row['definition'] as String?;
      if (definition == null) continue;
      final clue = HarfAlCluePolicy.clean(definition);
      if (HarfAlCluePolicy.check(word, clue, options.language) == null) {
        candidates[word] = clue;
      }
    }
    if (candidates.length < count) {
      throw StateError('The Hangman question pool has too few playable words');
    }

    // Keep a round playable when the requested pool has too few usable clues.
    final ordered = [
      ...candidates.entries.where((entry) => entry.value != null),
      ...candidates.entries.where((entry) => entry.value == null),
    ];
    return ordered
        .take(count)
        .map((entry) => HangmanWord(
            WordleSpelling.display(entry.key, options.language), null,
            clue: entry.value))
        .toList();
  }
}
