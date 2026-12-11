import '../database/database_manager.dart';
import '../wordle/wordle_options.dart' show WordleSpelling;

enum HarfAlRejection {
  missingDefinition,
  invalidWord,
  markup,
  redirect,
  tooShort,
  answer,
  inflection,
  inappropriate,
  wrongLanguage,
  uncertainLanguage,
}

class HarfAlCluePolicy {
  // Also part of the Arena compatibility check.
  static const version = 1;
  static final _letters = RegExp(r'[\p{L}\p{M}]+', unicode: true);
  static final _markup = RegExp(
      r'[<>]|&(?:#\w+|[a-z]{2,});|\{\{|\}\}|\[\[|\]\]|https?://|'
      r'\[\d+\]|\[[\w -]+\]\(|[\uFFFD\u200B-\u200F\u202A-\u202E]',
      caseSensitive: false);
  static final _redirect = RegExp(r'^(?:→|⇒|=|bkz\b|bakınız\b|see(?: also)?\b|'
      r'alternative (?:form|spelling) of\b|(?:plural|singular|past tense) of\b|'
      r'siehe\b|vergleiche\b|véase\b|ver también\b|remite a\b|'
      r'(?:forma|variante|plural|femenino|masculino) de\b)');
  static final _spaces = RegExp(r'\s+');
  static final _abusive = RegExp(
      r'\b(?:pornograf\w*|pornograph\w*|pornograf[ií]a|porn|'
      r'fuck\w*|motherfuck\w*|nigg\w*|rap(?:e|ed|ing|ist)|'
      r'tecavüz\w*|orospu\w*|siktir\w*|'
      r'vergewaltig\w*|fick\w*|'
      r'violaci[oó]n|violad[oa]r?\w*|puta(?:s)?|joder)\b',
      caseSensitive: false,
      unicode: true);
  static final _languageWords = {
    DatabaseLanguage.tr: _words('bir için veya ile olan olarak gibi ve '
        'ya da bu başka şey eden kendi göre çok daha sonra üzere onun '
        'yapılan yapılanı kullanılan karşı içinde biçimi kimse edilen '
        'olmayan sağlayan üzerinde durum kimsenin herhangi türlü'),
    DatabaseLanguage.en: _words('the a an of and for in to that which by from '
        'with or used as who on are is be being one someone something '
        'its into having has this their especially such without any'),
    DatabaseLanguage.de: _words('der die das den dem des ein eine einer einen '
        'einem eines und oder mit von für zu zum zur auf bei durch aus als '
        'sich werden wird etwas einer nach ohne über ist im in am eines'),
    DatabaseLanguage.es: _words('el la los las de del un una unos unas que '
        'con por para como en su sus al se lo o y sin entre sobre quien '
        'algo aquello mediante misma este esta puede otras hace'),
  };
  static final _distinctive = {
    DatabaseLanguage.tr: RegExp('[çğış]|(?:mak|mek|lık|lik|ları|leri)\$'),
    DatabaseLanguage.de: RegExp(r'[äöüß]|(?:ung|schaft|keit|lich)$'),
    DatabaseLanguage.es: RegExp(r'[áéíóúñ]|(?:ción|miento|mente)$'),
  };
  static final _languageWordCounts = {
    for (final word in _languageWords.values.expand((words) => words).toSet())
      word: _languageWords.values.where((words) => words.contains(word)).length,
  };
  static final _suffixes = {
    DatabaseLanguage.tr:
        RegExp(r'^(?:lar|ler|i|ı|u|ü|yi|yı|yu|yü|e|a|ye|ya|te|ta|de|da|'
            r'ten|tan|den|dan|in|ın|un|ün|si|sı|su|sü|nin|nın|nun|nün|'
            r'le|la|lik|lık|luk|lük|li|lı|lu|lü|siz|sız|suz|süz|'
            r'mak|mek|ma|me|yor|ıyor|iyor|uyor|üyor|dı|di|du|dü|'
            r'mış|miş|muş|müş|dır|dir|dur|dür|ım|im|um|üm|'
            r'ımız|imiz|umuz|ümüz|ları|leri|ların|lerin|'
            r'ında|inde|unda|ünde|yı|yi)$'),
    DatabaseLanguage.en: RegExp(r'^(?:s|es|ed|ing|er|ers|est|ly|ness|ment)$'),
    DatabaseLanguage.de: RegExp(r'^(?:s|es|e|er|en|em|n|ern|st|t|te|ten)$'),
    DatabaseLanguage.es:
        RegExp(r'^(?:s|es|a|o|as|os|ado|ada|ados|adas|ido|ida|idos|idas|ando|'
            r'iendo|amos|emos|imos|an|en|aba|aban|aron|ieron|ía|ían|'
            r'ar|er|ir|ó|ió|é|í|áis|éis)$'),
  };
  static final _accent = {
    'á': 'a',
    'é': 'e',
    'í': 'i',
    'ó': 'o',
    'ú': 'u',
    'â': 'a',
    'î': 'i',
    'û': 'u',
    'ä': 'a',
    'ö': 'o',
    'ü': 'u',
  };
  static final _accentPattern = RegExp('[áéíóúâîûäöü]');
  static final _hyphenated = RegExp(r'\p{L}+(?:[-‐‑]\p{L}+)+', unicode: true);
  static final _hyphen = RegExp('[-‐‑]');
  static const _turkishSoftening = {'p': 'b', 'ç': 'c', 't': 'd', 'k': 'ğ'};
  static const _englishIrregular = {
    'child': ['children'],
    'person': ['people'],
    'mouse': ['mice'],
    'goose': ['geese'],
    'tooth': ['teeth'],
    'foot': ['feet'],
    'make': ['made', 'making'],
    'take': ['took', 'taken'],
    'write': ['wrote', 'written'],
    'draw': ['drew', 'drawn'],
  };

  static Set<String> _words(String words) => words.split(' ').toSet();

  static String clean(String raw) => raw.trim().replaceAll(_spaces, ' ');

  static HarfAlRejection? check(
      String word, String clue, DatabaseLanguage language) {
    if (clue.isEmpty) return HarfAlRejection.missingDefinition;
    if (_markup.hasMatch(clue)) return HarfAlRejection.markup;
    final normalized = WordleSpelling.key(clue, language);
    if (_redirect.hasMatch(normalized)) return HarfAlRejection.redirect;
    final tokens = _letters.allMatches(normalized).map((m) => m[0]!).toList();
    if (tokens.length < 3 ||
        tokens.join().length < 10 ||
        tokens.toSet().length < 3) {
      return HarfAlRejection.tooShort;
    }
    final answer = WordleSpelling.key(word, language);
    if (tokens.contains(answer) ||
        _hyphenated.allMatches(normalized).any((match) =>
            _fold(match[0]!.replaceAll(_hyphen, '')) == _fold(answer))) {
      return HarfAlRejection.answer;
    }
    if (tokens.any((token) => _related(answer, token, language))) {
      return HarfAlRejection.inflection;
    }
    if (_abusive.hasMatch(normalized) || _abusive.hasMatch(answer)) {
      return HarfAlRejection.inappropriate;
    }
    final scores = <DatabaseLanguage, int>{};
    for (final candidate in DatabaseLanguage.values) {
      final clueWords = candidate == language
          ? tokens.toSet()
          : _letters
              .allMatches(WordleSpelling.key(clue, candidate))
              .map((m) => m[0]!)
              .toSet();
      scores[candidate] = clueWords.fold(0, (score, token) {
        return score +
            (_languageWords[candidate]!.contains(token)
                ? (_languageWordCounts[token] == 1 ? 2 : 1)
                : 0) +
            (_distinctive[candidate]?.hasMatch(token) == true ? 1 : 0);
      });
    }
    final expected = scores[language]!;
    final alternative = scores.entries
        .where((entry) => entry.key != language)
        .map((entry) => entry.value)
        .reduce((a, b) => a > b ? a : b);
    if (alternative >= 4 && alternative >= expected + 3) {
      return HarfAlRejection.wrongLanguage;
    }
    if (expected < 2 || expected <= alternative) {
      return HarfAlRejection.uncertainLanguage;
    }
    return null;
  }

  static String _fold(String text) => text
      .replaceAllMapped(_accentPattern, (match) => _accent[match[0]]!)
      .replaceAll('ß', 'ss');

  static bool _related(String answer, String token, DatabaseLanguage language) {
    final foldedAnswer = _fold(answer);
    final foldedToken = _fold(token);
    if (foldedAnswer == foldedToken) return true;
    final suffix = _suffixes[language]!;
    if (token.startsWith(answer) &&
        suffix.hasMatch(token.substring(answer.length))) {
      return true;
    }
    if (language == DatabaseLanguage.de &&
        foldedToken.startsWith(foldedAnswer) &&
        suffix.hasMatch(foldedToken.substring(foldedAnswer.length))) {
      return true;
    }
    if (language == DatabaseLanguage.tr) {
      final softened = _turkishSoftening[answer[answer.length - 1]];
      if (softened != null) {
        final stem = '${answer.substring(0, answer.length - 1)}$softened';
        if (token.startsWith(stem) &&
            suffix.hasMatch(token.substring(stem.length))) {
          return true;
        }
      }
    }
    if (language == DatabaseLanguage.en) {
      if (_englishIrregular[answer]?.contains(token) == true) return true;
      if (answer.endsWith('y') &&
          token == '${answer.substring(0, answer.length - 1)}ies') {
        return true;
      }
      if (answer.endsWith('e') &&
          token.startsWith(answer.substring(0, answer.length - 1)) &&
          suffix.hasMatch(token.substring(answer.length - 1))) {
        return true;
      }
      if (token.startsWith('$answer${answer[answer.length - 1]}') &&
          suffix.hasMatch(token.substring(answer.length + 1))) {
        return true;
      }
    }
    final ending = switch (language) {
      DatabaseLanguage.es => RegExp(r'(?:ar|er|ir|[ao])$'),
      DatabaseLanguage.de => RegExp(r'(?:en|n)$'),
      DatabaseLanguage.tr => RegExp(r'(?:mak|mek)$'),
      DatabaseLanguage.en => null,
    };
    final stem = ending == null ? answer : answer.replaceFirst(ending, '');
    return stem.length >= 3 &&
        stem != answer &&
        token.startsWith(stem) &&
        suffix.hasMatch(token.substring(stem.length));
  }
}
