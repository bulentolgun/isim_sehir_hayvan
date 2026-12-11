import 'dart:math';

import 'package:sqflite/sqflite.dart';

import '../database/database_manager.dart';
import '../database/database_runtime.dart';
import '../wordle/wordle_options.dart' show WordleSpelling;
import 'kelime_islem_engine.dart' show KelimeTuruVerisi;

class KelimeIslemOptions {
  const KelimeIslemOptions({
    this.language = DatabaseLanguage.tr,
    this.difficulty = DatabaseDifficulty.easy,
  });

  static const difficulties = [
    DatabaseDifficulty.easy,
    DatabaseDifficulty.medium,
    DatabaseDifficulty.hard,
  ];

  final DatabaseLanguage language;
  final DatabaseDifficulty difficulty;

  static String languageLabel(DatabaseLanguage language) => switch (language) {
        DatabaseLanguage.tr => 'Türkçe',
        DatabaseLanguage.en => 'English',
        DatabaseLanguage.de => 'Deutsch',
        DatabaseLanguage.es => 'Español',
      };

  static String difficultyLabel(DatabaseDifficulty difficulty) =>
      switch (difficulty) {
        DatabaseDifficulty.easy => 'Kolay',
        DatabaseDifficulty.medium => 'Orta',
        DatabaseDifficulty.hard => 'Zor',
        _ => throw ArgumentError.value(difficulty),
      };

  String key(String word) => WordleSpelling.key(word, language);
  String display(String word) => WordleSpelling.display(word, language);

  List<String> get alphabet => (switch (language) {
        DatabaseLanguage.tr => 'ABCÇDEFGĞHIİJKLMNOÖPRSŞTUÜVYZÂÎÛ',
        DatabaseLanguage.en => 'ABCDEFGHIJKLMNOPQRSTUVWXYZ',
        DatabaseLanguage.de => 'ABCDEFGHIJKLMNOPQRSTUVWXYZÄÖÜẞ',
        DatabaseLanguage.es => 'ABCDEFGHIJKLMNÑOPQRSTUVWXYZÁÉÍÓÚÜ',
      })
          .split('');

  String? jokerLetter(String input) {
    final letter = display(input);
    return alphabet.contains(letter) ? letter : null;
  }
}

class KelimeIslemRoomConfig {
  KelimeIslemRoomConfig(this.options, this.revision) {
    if (!KelimeIslemOptions.difficulties.contains(options.difficulty) ||
        revision.packageId != '${options.language.name}_bir_kelime_bir_islem' ||
        !_version.hasMatch(revision.version) ||
        !_version.hasMatch(revision.schemaVersion) ||
        !_sha.hasMatch(revision.databaseSha256)) {
      throw const FormatException(
          'Bir Kelime Bir İşlem paket kimliği veya sürümü geçersiz.');
    }
  }

  static const gameType = 'KELIME_ISLEM';
  static const field = 'kelimeIslemConfig';
  static const verifiedField = 'kelimeIslemVerified';
  static const openingField = 'kelimeIslemOpening';
  static final _version = RegExp(r'^\d{1,9}\.\d{1,9}\.\d{1,9}$');
  static final _sha = RegExp(r'^[0-9a-f]{64}$');

  final KelimeIslemOptions options;
  final DatabaseRevision revision;

  Map<String, Object> toJson() => {
        'language': options.language.name,
        'difficulty': options.difficulty.code,
        'packageId': revision.packageId,
        'version': revision.version,
        'schemaVersion': revision.schemaVersion,
        'databaseSha256': revision.databaseSha256,
      };

  String get identity => toJson().values.join(':');

  static KelimeIslemRoomConfig read(Map<String, dynamic> room) {
    final value = room[field];
    if (room['oyunTuru'] == gameType && value is Map) {
      final language = DatabaseLanguage.values.asNameMap()[value['language']];
      final difficulty = value['difficulty'];
      final id = value['packageId'];
      final version = value['version'];
      final schema = value['schemaVersion'];
      final sha = value['databaseSha256'];
      if (language != null &&
          room['odaDili'] == language.name &&
          difficulty is int &&
          difficulty >= 1 &&
          difficulty <= 3 &&
          id is String &&
          version is String &&
          schema is String &&
          sha is String) {
        return KelimeIslemRoomConfig(
          KelimeIslemOptions(
              language: language,
              difficulty: KelimeIslemOptions.difficulties[difficulty - 1]),
          (
            packageId: id,
            version: version,
            schemaVersion: schema,
            databaseSha256: sha
          ),
        );
      }
    }
    throw const FormatException(
        'Bir Kelime Bir İşlem odasının veri paketi uyumsuz.');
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

class KelimeIslemDictionary {
  KelimeIslemDictionary._(this._manager, this.config)
      : _alphabet = config.options.alphabet.map(config.options.key).toSet();

  static const _game = DatabaseGame.kelimeIslem;
  static const joker = '★';
  static const tileCount = 8;
  static const minLength = 3;
  static const _signatureChunk = 800;

  final DatabaseManager _manager;
  final KelimeIslemRoomConfig config;
  final Set<String> _alphabet;
  KelimeIslemOptions get options => config.options;

  static Future<KelimeIslemDictionary> open(
      DatabaseManager manager, KelimeIslemOptions options,
      {DatabaseRevision? requiredRevision}) async {
    if (!KelimeIslemOptions.difficulties.contains(options.difficulty)) {
      throw ArgumentError.value(options.difficulty);
    }
    final installed = await manager.ensurePackage(_game, options.language,
        requiredRevision: requiredRevision);
    return KelimeIslemDictionary._(
        manager, KelimeIslemRoomConfig(options, installed.package.revision));
  }

  static Future<KelimeIslemDictionary> prepare(KelimeIslemOptions options,
      {DatabaseRevision? requiredRevision}) async {
    var manager = await GameDatabaseRuntime.open();
    if (requiredRevision != null &&
        manager.packageFor(_game, options.language).revision !=
            requiredRevision &&
        await manager.findInstalled(_game, options.language,
                requiredRevision: requiredRevision) ==
            null) {
      manager = await GameDatabaseRuntime.refresh();
    }
    return open(manager, options, requiredRevision: requiredRevision);
  }

  Future<T> _query<T>(Future<T> Function(Database) query) =>
      _manager.withDatabase(_game, options.language, query,
          requiredRevision: config.revision);

  bool isRack(List<String> letters) =>
      letters.length == tileCount + 1 &&
      letters.where((letter) => letter == joker).length == 1 &&
      letters.every((letter) =>
          letter == joker ||
          (_alphabet.contains(options.key(letter)) &&
              letter == options.display(letter)));

  bool canBuild(String word, List<String> rack) {
    final letters = options.key(word).split('');
    if (!isRack(rack) ||
        letters.length < minLength ||
        letters.length > rack.length ||
        !letters.every(_alphabet.contains)) {
      return false;
    }
    final rest = rack.map(options.key).toList();
    return letters.every((letter) => rest.remove(letter) || rest.remove(joker));
  }

  Future<bool> accepts(String word, List<String> rack) async {
    if (!canBuild(word, rack)) return false;
    return _query((db) async => (await db.rawQuery(
            'SELECT 1 FROM answer_pool WHERE word = ?', [options.key(word)]))
        .isNotEmpty);
  }

  Future<KelimeTuruVerisi> round() => _query((db) async {
        final samples = await db.rawQuery('''
      SELECT word FROM question_pool
      WHERE length = ? AND difficulty = ?
      ORDER BY RANDOM() LIMIT 60
    ''', [tileCount, options.difficulty.code]);
        KelimeTuruVerisi? fallback;
        for (final row in samples) {
          final word = options.display(row['word']! as String);
          final letters = word.split('')..shuffle();
          final rack = List<String>.unmodifiable([...letters, joker]);
          if (!canBuild(word, rack)) continue;
          final result = KelimeTuruVerisi(harfler: rack, ornekUzunKelime: word);
          fallback ??= result;

          // As before, prefer racks that also have 4-, 5- and 6-letter solutions
          // using only the ordinary tiles.
          final signatures = _subsets(letters.map(options.key)).where(
              (signature) => signature.length >= 4 && signature.length <= 6);
          final lengths = await db.rawQuery(
              'SELECT DISTINCT length FROM answer_pool '
              'WHERE letter_signature IN (${_parameters(signatures.length)})',
              signatures.toList());
          if (lengths.length == 3) return result;
        }
        // The eight-letter seed is in answer_pool as well as question_pool.
        if (fallback != null) return fallback;
        throw StateError(
            'Seçilen düzeyde kullanılabilir sekiz harfli soru yok.');
      });

  Future<List<String>> solutions(List<String> rack, {int limit = 6}) async {
    if (!isRack(rack) || limit < 1) return [];
    final subsets =
        _subsets(rack.where((tile) => tile != joker).map(options.key));
    return _query((db) async {
      final words = <String>[];
      for (var length = rack.length; length >= minLength; length--) {
        final signatures = {
          for (final subset in subsets)
            if (subset.length == length) subset,
          for (final subset in subsets)
            if (subset.length == length - 1)
              for (final letter in _alphabet) _insertSorted(subset, letter),
        }.toList();
        final matches = <String>[];
        for (var start = 0;
            start < signatures.length;
            start += _signatureChunk) {
          final chunk = signatures.sublist(
              start, min(start + _signatureChunk, signatures.length));
          final rows = await db.rawQuery(
              'SELECT word FROM answer_pool WHERE letter_signature IN (${_parameters(chunk.length)})',
              chunk);
          matches.addAll(rows.map((row) => row['word']! as String));
        }
        matches.sort();
        words.addAll(matches.take(limit - words.length).map(options.display));
        if (words.length == limit) break;
      }
      return words;
    });
  }

  static Set<String> _subsets(Iterable<String> tiles) {
    final sorted = tiles.toList()..sort();
    final values = <String>{''};
    for (final letter in sorted) {
      values.addAll(values.map((prefix) => '$prefix$letter').toList());
    }
    return values;
  }

  static String _insertSorted(String signature, String letter) {
    var index = 0;
    while (index < signature.length && signature[index].compareTo(letter) < 0) {
      index++;
    }
    return '${signature.substring(0, index)}$letter${signature.substring(index)}';
  }

  static String _parameters(int count) => List.filled(count, '?').join(',');
}
