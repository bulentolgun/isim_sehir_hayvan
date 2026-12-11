import 'dart:math';

import '../database/database_manager.dart';
import '../database/database_runtime.dart';
import '../wordle/wordle_options.dart' show WordleSpelling;
import 'harf_al_clue_policy.dart';

class HarfAlSoru {
  const HarfAlSoru({required this.kelime, required this.tanim});

  final String kelime;
  final String tanim;

  int get harfSayisi => kelime.length;
  int get bazPuan => harfSayisi * 100;

  Map<String, String> toJson() => {'kelime': kelime, 'tanim': tanim};
}

class HarfAlOptions {
  const HarfAlOptions({
    this.language = DatabaseLanguage.tr,
    this.difficulty = DatabaseDifficulty.easy,
  });

  static const lengths = [4, 5, 6, 7, 8, 9, 10];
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

  static List<List<String>> keyboard(DatabaseLanguage language) {
    final rows = switch (language) {
      DatabaseLanguage.tr => ['ERTYUIOPĞÜ', 'ASDFGHJKLŞİ', 'ZCVBNMÖÇ', 'ÂÎÛ'],
      DatabaseLanguage.en => ['QWERTYUIOP', 'ASDFGHJKL', 'ZXCVBNM'],
      DatabaseLanguage.de => ['QWERTZUIOPÜ', 'ASDFGHJKLÖÄ', 'YXCVBNMẞ'],
      DatabaseLanguage.es => ['QWERTYUIOP', 'ASDFGHJKLÑ', 'ZXCVBNM', 'ÁÉÍÓÚÜ'],
    };
    return [
      rows[0].split(''),
      rows[1].split(''),
      ['ENTER', ...rows[2].split(''), 'SİL'],
      if (rows.length == 4) rows[3].split(''),
    ];
  }
}

class HarfAlRoomConfig {
  HarfAlRoomConfig(this.options, this.revision) {
    if (!HarfAlOptions.difficulties.contains(options.difficulty) ||
        revision.packageId != '${options.language.name}_puzzle' ||
        !_version.hasMatch(revision.version) ||
        !_version.hasMatch(revision.schemaVersion) ||
        !_sha.hasMatch(revision.databaseSha256)) {
      throw const FormatException(
          'Harf Al paket kimliği veya sürümü geçersiz.');
    }
  }

  static const gameType = 'HARF_AL';
  static const field = 'harfAlConfig';
  static const verifiedField = 'harfAlVerified';
  static const deckField = 'harfAlDeck';
  static final _version = RegExp(r'^\d{1,9}\.\d{1,9}\.\d{1,9}$');
  static final _sha = RegExp(r'^[0-9a-f]{64}$');

  final HarfAlOptions options;
  final DatabaseRevision revision;

  Map<String, Object> toJson() => {
        'language': options.language.name,
        'difficulty': options.difficulty.code,
        'packageId': revision.packageId,
        'version': revision.version,
        'schemaVersion': revision.schemaVersion,
        'databaseSha256': revision.databaseSha256,
        'cluePolicy': HarfAlCluePolicy.version,
      };

  String get identity => toJson().values.join(':');

  static HarfAlRoomConfig read(Map<String, dynamic> room) {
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
          sha is String &&
          value['cluePolicy'] == HarfAlCluePolicy.version) {
        return HarfAlRoomConfig(
          HarfAlOptions(
              language: language,
              difficulty: HarfAlOptions.difficulties[difficulty - 1]),
          (
            packageId: id,
            version: version,
            schemaVersion: schema,
            databaseSha256: sha
          ),
        );
      }
    }
    throw const FormatException('Harf Al odasının veri paketi uyumsuz.');
  }

  bool allowsPlay(Map<String, dynamic> room, Iterable<String> players) {
    try {
      final verified = room[verifiedField];
      return read(room).identity == identity &&
          players.isNotEmpty &&
          verified is Map &&
          players.every((player) => verified[player] == identity);
    } on FormatException {
      return false;
    }
  }
}

typedef HarfAlAudit = void Function(
    int length, String word, int? definitionId, HarfAlRejection? rejection);

class HarfAlDictionary {
  HarfAlDictionary._(this.config, this._questions);

  final HarfAlRoomConfig config;
  final Map<int, Map<String, Set<String>>> _questions;
  HarfAlOptions get options => config.options;

  static Future<HarfAlDictionary> prepare(HarfAlOptions options,
      {DatabaseRevision? requiredRevision}) async {
    var manager = await GameDatabaseRuntime.open();
    if (requiredRevision != null &&
        manager.packageFor(DatabaseGame.harfAl, options.language).revision !=
            requiredRevision &&
        await manager.findInstalled(DatabaseGame.harfAl, options.language,
                requiredRevision: requiredRevision) ==
            null) {
      manager = await GameDatabaseRuntime.refresh();
    }
    final dictionary =
        await open(manager, options, requiredRevision: requiredRevision);
    dictionary.requireComplete();
    return dictionary;
  }

  static Future<HarfAlDictionary> open(
      DatabaseManager manager, HarfAlOptions options,
      {DatabaseRevision? requiredRevision, HarfAlAudit? audit}) async {
    if (!HarfAlOptions.difficulties.contains(options.difficulty)) {
      throw ArgumentError.value(options.difficulty);
    }
    final installed = await manager.ensurePackage(
        DatabaseGame.harfAl, options.language,
        requiredRevision: requiredRevision);
    final revision = installed.package.revision;
    final rows = await manager.withDatabase(
        DatabaseGame.harfAl, options.language, (db) => db.rawQuery('''
          SELECT q.length, q.word, d.id, d.definition
          FROM question_pool q
          LEFT JOIN definitions d ON d.word = q.word
          WHERE q.difficulty = ? AND q.length BETWEEN 4 AND 10
          ORDER BY q.length, q.word, d.id
        ''', [options.difficulty.code]),
        requiredRevision: revision);

    final alphabet = HarfAlOptions.keyboard(options.language)
        .expand((row) => row)
        .where((key) => key.length == 1)
        .toSet();
    final questions = <int, Map<String, Set<String>>>{
      for (final length in HarfAlOptions.lengths) length: {},
    };
    for (final row in rows) {
      final length = row['length']! as int;
      final word = row['word']! as String;
      final display = WordleSpelling.display(word, options.language);
      final clue = HarfAlCluePolicy.clean(row['definition'] as String? ?? '');
      final rejection = display.length != length ||
              !display.split('').every(alphabet.contains)
          ? HarfAlRejection.invalidWord
          : HarfAlCluePolicy.check(word, clue, options.language);
      audit?.call(length, word, row['id'] as int?, rejection);
      if (rejection == null) {
        (questions[length]![display] ??= {}).add(clue);
      }
    }
    return HarfAlDictionary._(HarfAlRoomConfig(options, revision), questions);
  }

  int wordCount(int length) => _questions[length]!.length;
  int clueCount(int length) => _questions[length]!
      .values
      .fold(0, (total, clues) => total + clues.length);

  List<int> get missingLengths =>
      HarfAlOptions.lengths.where((length) => wordCount(length) < 2).toList();

  void requireComplete() {
    final missing = missingLengths;
    if (missing.isNotEmpty) {
      throw StateError('${HarfAlOptions.languageLabel(options.language)} · '
          '${HarfAlOptions.difficultyLabel(options.difficulty)} '
          'için şu uzunluklarda en az iki uygun soru gerekli '
          '(${missing.join(', ')} harf).');
    }
  }

  List<HarfAlSoru> pick({Random? random}) {
    requireComplete();
    final rng = random ?? Random();
    return [
      for (final pool in _questions.values)
        for (final word in (pool.keys.toList()..shuffle(rng)).take(2))
          HarfAlSoru(
              kelime: word,
              tanim: pool[word]!.elementAt(rng.nextInt(pool[word]!.length))),
    ];
  }

  bool containsDeck(Object? deck) {
    if (deck is! List || deck.length != HarfAlOptions.lengths.length * 2) {
      return false;
    }
    final seen = <String>{};
    for (var index = 0; index < deck.length; index++) {
      final question = deck[index];
      if (question is! Map ||
          question['kelime'] is! String ||
          question['tanim'] is! String) {
        return false;
      }
      final word = question['kelime'] as String;
      final length = HarfAlOptions.lengths[index ~/ 2];
      if (!seen.add(word) ||
          _questions[length]![word]?.contains(question['tanim']) != true) {
        return false;
      }
    }
    return true;
  }
}
