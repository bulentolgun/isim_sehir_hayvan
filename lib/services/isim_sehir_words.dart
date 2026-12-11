import 'dart:math';

import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:cloud_functions/cloud_functions.dart';

import '../database/database_manifest.dart';
import '../wordle/wordle_options.dart' show WordleSpelling;

class IsimSehirWordCatalog {
  IsimSehirWordCatalog(this.language, Iterable<Map<String, dynamic>> entries) {
    final popular = <(int, String), List<({String word, int count})>>{};
    for (final entry in entries) {
      final category = entry['category'];
      final word = entry['word'];
      if (category is! int || category < 1 || category > 6 || word is! String) {
        continue;
      }
      final key = _key(word);
      if (key.length < 2 || !_accepted.add((category, key))) continue;
      final count = entry['count'];
      if (count is int && count > 0) {
        (popular[(category, key[0])] ??= []).add((word: word, count: count));
      }
    }
    for (final entry in popular.entries) {
      final ranked = entry.value..sort((a, b) => b.count.compareTo(a.count));
      _ranked[entry.key] = ranked.map((item) => item.word).toList();
    }
  }

  final DatabaseLanguage language;
  final _accepted = <(int, String)>{};
  final _ranked = <(int, String), List<String>>{};
  static final _spaces = RegExp(r'\s+');
  static const _botShortlistSize = 5;

  String _key(String word) => WordleSpelling.key(word, language)
      .replaceAll('’', "'")
      .replaceAll(_spaces, ' ');

  bool accepts(int category, String word) =>
      _accepted.contains((category, _key(word)));

  String? botWord(
      int category, String letter, List<String> fallback, Random random) {
    final seen = <String>{};
    final shortlist = [
      ...?_ranked[(category, _key(letter))],
      ...fallback,
    ].where((word) => seen.add(_key(word))).take(_botShortlistSize).toList();
    return shortlist.isEmpty
        ? null
        : shortlist[random.nextInt(shortlist.length)];
  }
}

class IsimSehirWords {
  static const _remoteTimeout = Duration(seconds: 2);
  static const _refreshEvery = Duration(seconds: 30);
  static final _current = <String, IsimSehirWordCatalog>{};
  static final _requests =
      <String, ({DateTime started, Future<IsimSehirWordCatalog> result})>{};

  static Future<IsimSehirWordCatalog> catalog(String locale) {
    final language = DatabaseLanguage.fromCode(locale);
    final code = language.name;
    final existing = _requests[code];
    final now = DateTime.now();
    if (existing != null && now.difference(existing.started) < _refreshEvery) {
      return existing.result;
    }
    final result = _load(language);
    _requests[code] = (started: now, result: result);
    return result;
  }

  static Future<IsimSehirWordCatalog> _load(DatabaseLanguage language) async {
    final code = language.name;
    try {
      final snapshot = await FirebaseFirestore.instance
          .collection('isimSehirWordCatalog')
          .doc(code)
          .get()
          .timeout(_remoteTimeout);
      final rows = snapshot.data()?['entries'] as List? ?? const [];
      return _current[code] = IsimSehirWordCatalog(
          language, rows.whereType<Map<String, dynamic>>());
    } on Exception {
      return _current[code] ?? IsimSehirWordCatalog(language, const []);
    }
  }

  static Future<void> recordSolo({
    required String language,
    required String letter,
    required String matchId,
    required int round,
    required Map<String, String> answers,
  }) async {
    try {
      await FirebaseFunctions.instance
          .httpsCallable('recordIsimSehirSoloWords')
          .call<void>({
        'language': language,
        'letter': letter,
        'matchId': matchId,
        'round': round,
        'answers': answers,
      }).timeout(const Duration(seconds: 6));
    } on Exception {
      // A word report never blocks scoring or finishing a round.
    }
  }
}
