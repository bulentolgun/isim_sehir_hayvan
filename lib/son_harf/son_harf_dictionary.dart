import '../database/database_manager.dart';
import '../database/database_runtime.dart';
import '../wordle/wordle_options.dart' show WordleSpelling;

class SonHarfOptions {
  const SonHarfOptions({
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

  String nextLetter(String word) {
    final normalized = key(word);
    if (normalized.isEmpty) return 'K';
    final last = normalized[normalized.length - 1];
    return display(language == DatabaseLanguage.tr && last == 'ğ' ? 'g' : last);
  }

  List<List<String>> get keyboard {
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
      if (rows.length > 3) rows[3].split(''),
    ];
  }
}

class SonHarfRoomConfig {
  SonHarfRoomConfig(this.options, this.revision) {
    if (!SonHarfOptions.difficulties.contains(options.difficulty) ||
        revision.packageId != '${options.language.name}_kelime_zinciri' ||
        !_version.hasMatch(revision.version) ||
        !_version.hasMatch(revision.schemaVersion) ||
        !_sha.hasMatch(revision.databaseSha256)) {
      throw const FormatException(
          'Son Harf paket kimliği veya sürümü geçersiz.');
    }
  }

  static const gameType = 'SON_HARF';
  static const field = 'sonHarfConfig';
  static const verifiedField = 'sonHarfVerified';
  static const openingField = 'sonHarfOpening';
  static final _version = RegExp(r'^\d{1,9}\.\d{1,9}\.\d{1,9}$');
  static final _sha = RegExp(r'^[0-9a-f]{64}$');

  final SonHarfOptions options;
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

  static SonHarfRoomConfig read(Map<String, dynamic> room) {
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
        return SonHarfRoomConfig(
          SonHarfOptions(
              language: language,
              difficulty: SonHarfOptions.difficulties[difficulty - 1]),
          (
            packageId: id,
            version: version,
            schemaVersion: schema,
            databaseSha256: sha
          ),
        );
      }
    }
    throw const FormatException('Son Harf odasının veri paketi uyumsuz.');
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

class SonHarfDictionary {
  SonHarfDictionary._(this._manager, this.config);

  static const _game = DatabaseGame.sonHarf;
  final DatabaseManager _manager;
  final SonHarfRoomConfig config;
  SonHarfOptions get options => config.options;

  static Future<SonHarfDictionary> open(
      DatabaseManager manager, SonHarfOptions options,
      {DatabaseRevision? requiredRevision}) async {
    if (!SonHarfOptions.difficulties.contains(options.difficulty)) {
      throw ArgumentError.value(options.difficulty);
    }
    final installed = await manager.ensurePackage(_game, options.language,
        requiredRevision: requiredRevision);
    return SonHarfDictionary._(
        manager, SonHarfRoomConfig(options, installed.package.revision));
  }

  static Future<SonHarfDictionary> prepare(SonHarfOptions options,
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

  Future<String> opening() async {
    final turkish = options.language == DatabaseLanguage.tr;
    final rows = await _manager
        .withDatabase(_game, options.language, (db) => db.rawQuery('''
        SELECT q.word
        FROM question_pool q
        WHERE q.difficulty = ? AND q.length BETWEEN 4 AND 7
        ${turkish ? "AND q.last_letter NOT IN ('ğ', 'j', 'ö')" : ''}
        AND EXISTS (
          SELECT 1 FROM question_pool next
          WHERE next.first_letter = q.last_letter
            AND next.difficulty = q.difficulty
            AND next.word <> q.word
        )
        ORDER BY RANDOM() LIMIT 1
      ''', [options.difficulty.code]), requiredRevision: config.revision);
    if (rows.isEmpty) {
      throw StateError('Seçilen düzeyde zinciri başlatacak kelime bulunamadı.');
    }
    return options.display(rows.single['word']! as String);
  }

  Future<String?> validate(
      String answer, String requiredLetter, Iterable<String> used) async {
    final language = options.language;
    final word = options.key(answer);
    final first = options.key(requiredLetter);
    final display = options.display(word);
    if (word.length < 3) {
      return language.text(
        'En az 3 harfli bir kelime yazmalısın!',
        'Enter a word with at least 3 letters!',
        'Gib ein Wort mit mindestens 3 Buchstaben ein!',
        '¡Escribe una palabra de al menos 3 letras!',
      );
    }
    if (first.length != 1 || !word.startsWith(first)) {
      return language.text(
        'Kelime "$requiredLetter" harfi ile başlamalı!',
        'The word must start with "$requiredLetter"!',
        'Das Wort muss mit "$requiredLetter" beginnen!',
        '¡La palabra debe empezar por "$requiredLetter"!',
      );
    }
    if (used.any((previous) => options.key(previous) == word)) {
      return language.text(
        '"$display" bu oyunda daha önce kullanıldı!',
        '"$display" has already been used!',
        '"$display" wurde schon verwendet!',
        '¡Ya se ha usado "$display"!',
      );
    }
    final found = await _manager
        .withDatabase(_game, options.language, (db) => db.rawQuery('''
        SELECT 1 FROM answer_pool
        WHERE word = ? AND first_letter = ? AND length BETWEEN 3 AND 15
      ''', [word, first]), requiredRevision: config.revision);
    return found.isEmpty
        ? language.text(
            '"$display" sözlükte bulunamadı!',
            '"$display" is not in the dictionary!',
            '"$display" steht nicht im Wörterbuch!',
            '¡"$display" no aparece en el diccionario!',
          )
        : null;
  }

  Future<String?> botAnswer(
      String requiredLetter, Iterable<String> used) async {
    final first = options.key(requiredLetter);
    if (first.length != 1) return null;
    final usedKeys = used.map(options.key).toSet();
    final rows = await _manager.withDatabase(
        _game, options.language, (db) => db.rawQuery('''
        SELECT word FROM question_pool
        WHERE first_letter = ? AND difficulty = ? AND length BETWEEN 3 AND 15
        ORDER BY RANDOM()
      ''', [first, options.difficulty.code]),
        requiredRevision: config.revision);
    // Filter past plays in memory to avoid SQLite's bound variable limit
    // when a long chain contains many used words.
    for (final row in rows) {
      final word = row['word']! as String;
      if (!usedKeys.contains(word)) return options.display(word);
    }
    return null;
  }
}
