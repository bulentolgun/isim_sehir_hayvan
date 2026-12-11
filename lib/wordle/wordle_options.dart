import '../database/database_manifest.dart';

class WordleOptions {
  const WordleOptions({
    this.language = DatabaseLanguage.tr,
    this.length = 5,
    this.difficulty = DatabaseDifficulty.easy,
  });

  static const lengths = [5, 6, 7];
  static const difficulties = [
    DatabaseDifficulty.easy,
    DatabaseDifficulty.medium,
    DatabaseDifficulty.hard,
  ];

  final DatabaseLanguage language;
  final int length;
  final DatabaseDifficulty difficulty;

  void validate() {
    if (!lengths.contains(length) || !difficulties.contains(difficulty)) {
      throw const FormatException('Invalid Wordle length or difficulty');
    }
  }

  WordleOptions copyWith(
          {DatabaseLanguage? language,
          int? length,
          DatabaseDifficulty? difficulty}) =>
      WordleOptions(
          language: language ?? this.language,
          length: length ?? this.length,
          difficulty: difficulty ?? this.difficulty);
}

class WordleRoomConfig {
  WordleRoomConfig(this.options, this.revision) {
    options.validate();
    if (revision.packageId != '${options.language.name}_wordle' ||
        !_version.hasMatch(revision.version) ||
        !_version.hasMatch(revision.schemaVersion) ||
        !_sha256.hasMatch(revision.databaseSha256)) {
      throw const FormatException('Invalid Wordle database revision');
    }
  }

  static const gameType = 'WORDLE';
  static const field = 'wordleConfig';
  static const verifiedField = 'wordleVerified';
  static final _version = RegExp(r'^\d{1,9}\.\d{1,9}\.\d{1,9}$');
  static final _sha256 = RegExp(r'^[0-9a-f]{64}$');

  final WordleOptions options;
  final DatabaseRevision revision;

  String get identity => [
        options.language.name,
        options.length,
        options.difficulty.code,
        revision.packageId,
        revision.version,
        revision.schemaVersion,
        revision.databaseSha256
      ].join(':');

  Map<String, Object> toJson() => {
        'language': options.language.name,
        'length': options.length,
        'difficulty': options.difficulty.code,
        'packageId': revision.packageId,
        'version': revision.version,
        'schemaVersion': revision.schemaVersion,
        'databaseSha256': revision.databaseSha256,
      };

  static WordleRoomConfig? read(Map<String, dynamic> room) {
    if (!room.containsKey(field)) return null;
    final value = room[field];
    if (value is! Map) throw const FormatException('Invalid Wordle room setup');
    final language = DatabaseLanguage.values.asNameMap()[value['language']];
    final length = value['length'];
    final level = value['difficulty'];
    final packageId = value['packageId'];
    final version = value['version'];
    final schemaVersion = value['schemaVersion'];
    final sha = value['databaseSha256'];
    if (language == null ||
        room['odaDili'] != language.name ||
        length is! int ||
        level is! int ||
        level < 1 ||
        level > 3 ||
        packageId is! String ||
        version is! String ||
        schemaVersion is! String ||
        sha is! String) {
      throw const FormatException('Invalid Wordle room setup');
    }
    return WordleRoomConfig(
      WordleOptions(
          language: language,
          length: length,
          difficulty: DatabaseDifficulty.values[level]),
      (
        packageId: packageId,
        version: version,
        schemaVersion: schemaVersion,
        databaseSha256: sha
      ),
    );
  }

  static bool allowsPlay(Map<String, dynamic> room, WordleRoomConfig? local,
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

class WordleSpelling {
  static const _composed = {
    'a\u0301': 'á',
    'e\u0301': 'é',
    'i\u0301': 'í',
    'o\u0301': 'ó',
    'u\u0301': 'ú',
    'a\u0302': 'â',
    'i\u0302': 'î',
    'u\u0302': 'û',
    'a\u0308': 'ä',
    'o\u0308': 'ö',
    'u\u0308': 'ü',
    'n\u0303': 'ñ',
    'c\u0327': 'ç',
    's\u0327': 'ş',
    'g\u0306': 'ğ',
  };
  static final _marked = RegExp(r'[a-zı][\u0300-\u036f]');

  static String key(String input, DatabaseLanguage language) {
    var text = input.trim();
    if (language == DatabaseLanguage.tr) {
      text = text
          .replaceAll('I\u0307', 'İ')
          .replaceAll('i\u0307', 'i')
          .replaceAll('İ', 'i')
          .replaceAll('I', 'ı');
      text = text.replaceAll('ı\u0302', 'î');
    }
    return text
        .replaceAll('ẞ', 'ß')
        .toLowerCase()
        .replaceAllMapped(_marked, (match) => _composed[match[0]] ?? match[0]!);
  }

  static String display(String input, DatabaseLanguage language) {
    var text = key(input, language);
    if (language == DatabaseLanguage.tr) {
      text = text.replaceAll('i', 'İ').replaceAll('ı', 'I');
    }
    return text.replaceAll('ß', 'ẞ').toUpperCase();
  }
}
