import 'dart:math';

import 'package:flutter/foundation.dart';

import '../database/database_manager.dart';
import '../database/database_runtime.dart';
import '../services/sozluk_service.dart';
import 'wordle_options.dart';

class WordleDictionary {
  const WordleDictionary.legacy()
      : options = const WordleOptions(),
        config = null,
        _manager = null;

  WordleDictionary._(this.options, DatabaseRevision revision, this._manager)
      : config = WordleRoomConfig(options, revision);

  static final _random = Random();

  final WordleOptions options;
  final WordleRoomConfig? config;
  final DatabaseManager? _manager;

  static Future<WordleDictionary> open(
      DatabaseManager manager, WordleOptions options,
      {DatabaseRevision? requiredRevision,
      DatabaseProgressCallback? onProgress}) async {
    options.validate();
    final installed = await manager.ensurePackage(
        DatabaseGame.wordle, options.language,
        requiredRevision: requiredRevision, onProgress: onProgress);
    return WordleDictionary._(options, installed.package.revision, manager);
  }

  Future<String> pick() async {
    final manager = _manager;
    if (manager == null) {
      final word =
          await SozlukService().wordleKelimeGetir(harfSayisi: options.length);
      return WordleSpelling.display(word, options.language);
    }
    final word = await manager
        .withDatabase(DatabaseGame.wordle, options.language, (db) async {
      final args = [options.length, options.difficulty.code];
      const filter = 'length = ? AND difficulty = ?';
      final counts = await db.rawQuery(
          'SELECT COUNT(*) AS total FROM question_pool WHERE $filter', args);
      final total = counts.single['total']! as int;
      if (total == 0) throw StateError('This Wordle question pool is empty');
      final rows = await db.query('question_pool',
          columns: ['word'],
          where: filter,
          whereArgs: args,
          orderBy: 'word',
          limit: 1,
          offset: _random.nextInt(total));
      return rows.single['word']! as String;
    }, requiredRevision: config!.revision);
    return WordleSpelling.display(word, options.language);
  }

  Future<bool> accepts(String guess) async {
    final word = WordleSpelling.key(guess, options.language);
    if (word.length != options.length) return false;
    final manager = _manager;
    if (manager == null) {
      return SozlukService()
          .kelimeGecerliMi(word, beklenenUzunluk: options.length);
    }
    return manager.withDatabase(DatabaseGame.wordle, options.language,
        (db) async {
      final rows = await db.query('answer_pool',
          columns: ['word'],
          where: 'word = ? AND length = ?',
          whereArgs: [word, options.length],
          limit: 1);
      return rows.isNotEmpty;
    }, requiredRevision: config!.revision);
  }
}

class WordleRuntime {
  static bool get usesPackages => GameDatabaseRuntime.usesPackages;
  static bool get supportsLegacyRooms => kIsWeb || !usesPackages;

  static void useDevelopmentManager(Future<DatabaseManager> Function() open) =>
      GameDatabaseRuntime.useDevelopmentManager(open);

  static Future<WordleDictionary> prepare(WordleOptions options,
      {WordleRoomConfig? room, DatabaseProgressCallback? onProgress}) async {
    if (!usesPackages) {
      if (room != null) {
        throw UnsupportedError('This Wordle room requires a database package');
      }
      return const WordleDictionary.legacy();
    }
    if (room != null &&
        (room.options.language != options.language ||
            room.options.length != options.length ||
            room.options.difficulty != options.difficulty)) {
      throw StateError(
          'Wordle room settings do not match the requested package');
    }
    var manager = await GameDatabaseRuntime.open();
    final revision = room?.revision;
    if (revision != null &&
        manager.packageFor(DatabaseGame.wordle, options.language).revision !=
            revision &&
        await manager.findInstalled(DatabaseGame.wordle, options.language,
                requiredRevision: revision) ==
            null) {
      manager = await GameDatabaseRuntime.refresh();
    }
    final dictionary = await WordleDictionary.open(manager, options,
        requiredRevision: revision, onProgress: onProgress);
    if (room != null && room.identity != dictionary.config!.identity) {
      throw StateError(
          'Wordle room settings do not match the requested package');
    }
    return dictionary;
  }
}
