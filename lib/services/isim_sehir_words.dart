import 'dart:math';

import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:cloud_functions/cloud_functions.dart';
import 'package:firebase_core/firebase_core.dart';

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
      if (count is int && count >= _botMinCatalogCount) {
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
  static const _botShortlistSize = 12;
  static const _botMinCatalogCount = 5;
  static const _botMaxNaturalLength = 15;

  String _key(String word) => WordleSpelling.key(word, language)
      .replaceAll('’', "'")
      .replaceAll(_spaces, ' ');

  bool accepts(int category, String word) =>
      _accepted.contains((category, _key(word)));

  static bool _isNaturalBotWord(String word) {
    final trimmed = word.trim();
    if (trimmed.isEmpty || trimmed.length > _botMaxNaturalLength) return false;
    return trimmed.split(_spaces).length <= 2;
  }

  String? botWord(
      int category, String letter, List<String> fallback, Random random) {
    final seen = <String>{};
    final combined = [
      ...fallback,
      ...?_ranked[(category, _key(letter))],
    ].where((word) => word.trim().isNotEmpty && seen.add(_key(word))).toList();
    if (combined.isEmpty) return null;

    final natural = combined.where(_isNaturalBotWord).toList();
    final pool = natural.isNotEmpty ? natural : combined;
    final shortlist = pool.take(_botShortlistSize).toList();
    if (shortlist.length == 1) return shortlist.first;

    // Gentle front-weighted choice: everyday top answers appear more often,
    // while deeper entries still rotate in so bots never look repetitive.
    var totalWeight = 0;
    for (var i = 0; i < shortlist.length; i++) {
      totalWeight += shortlist.length + 2 - i;
    }
    var roll = random.nextInt(totalWeight);
    for (var i = 0; i < shortlist.length; i++) {
      roll -= shortlist.length + 2 - i;
      if (roll < 0) return shortlist[i];
    }
    return shortlist.first;
  }
}

class IsimSehirWords {
  static const rejectedCollection = 'reddedilen_kelimeler';
  static const _remoteTimeout = Duration(seconds: 2);
  static const _refreshEvery = Duration(seconds: 30);
  static final _spaces = RegExp(r'\s+');
  static final _validWordChars = RegExp(r"^[\p{L}\s'\-]+$", unicode: true);
  static final _current = <String, IsimSehirWordCatalog>{};
  static final _requests =
      <String, ({DateTime started, Future<IsimSehirWordCatalog> result})>{};

  static String categoryLabelTr(int categoryId) => switch (categoryId) {
        1 => 'İsim',
        2 => 'Şehir',
        3 => 'Hayvan',
        4 => 'Bitki',
        5 => 'Eşya',
        6 => 'Ülke',
        _ => 'Diğer',
      };

  /// Cleans a candidate rejected word and filters out empty, 1-char,
  /// overly long, or non-letter spam inputs.
  static String? sanitizeRejectedWord(String raw) {
    final cleaned = raw.trim().replaceAll('’', "'").replaceAll(_spaces, ' ');
    if (cleaned.length < 2 || cleaned.length > 40) return null;
    if (!_validWordChars.hasMatch(cleaned)) return null;
    return cleaned;
  }

  /// Deterministic Firestore doc ID per (language, category, normalized word)
  /// so repeated rejections increment `sayac` instead of creating duplicates.
  static String? rejectedWordDocId(
    DatabaseLanguage language,
    int categoryId,
    String word,
  ) {
    if (categoryId < 1 || categoryId > 6) return null;
    final cleaned = sanitizeRejectedWord(word);
    if (cleaned == null) return null;
    final normalized = WordleSpelling.key(cleaned, language)
        .replaceAll('’', "'")
        .replaceAll(_spaces, ' ')
        .trim();
    if (normalized.length < 2) return null;
    final safeKey = normalized.replaceAll('/', '_');
    return '${language.name}_${categoryId}_$safeKey';
  }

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
    if (Firebase.apps.isEmpty) {
      return _current[code] ?? IsimSehirWordCatalog(language, const []);
    }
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

  /// Logs rejected (0-point) İsim Şehir answers that started with the right
  /// letter into Firestore `reddedilen_kelimeler` so the admin can review and
  /// approve missing valid words. Never writes `durum` so admin decisions
  /// (`reddedildi` / `onaylandi`) are preserved across future rounds.
  static Future<void> recordRejectedWords({
    required DatabaseLanguage language,
    required String letter,
    required Iterable<({int categoryId, String word})> rejected,
  }) async {
    if (Firebase.apps.isEmpty) return;
    final cleanLetter = letter.trim();
    if (cleanLetter.isEmpty) return;

    final seen = <String>{};
    final col = FirebaseFirestore.instance.collection(rejectedCollection);

    for (final item in rejected) {
      final cleaned = sanitizeRejectedWord(item.word);
      if (cleaned == null) continue;
      final docId = rejectedWordDocId(language, item.categoryId, cleaned);
      if (docId == null || !seen.add(docId)) continue;
      final normalized = WordleSpelling.key(cleaned, language)
          .replaceAll('’', "'")
          .replaceAll(_spaces, ' ')
          .trim();

      try {
        await col.doc(docId).set({
          'dil': language.name,
          'kategoriId': item.categoryId,
          'kategoriAdi': categoryLabelTr(item.categoryId),
          'harf': cleanLetter[0].toUpperCase(),
          'kelime': cleaned,
          'normalize': normalized,
          'sayac': FieldValue.increment(1),
          'sonGorme': FieldValue.serverTimestamp(),
        }, SetOptions(merge: true)).timeout(const Duration(seconds: 4));
      } catch (_) {
        // Logging rejected words must never block or fail a game round.
      }
    }
  }

  static Future<void> recordSolo({
    required String language,
    required String letter,
    required String matchId,
    required int round,
    required Map<String, String> answers,
  }) async {
    if (Firebase.apps.isEmpty) return;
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
