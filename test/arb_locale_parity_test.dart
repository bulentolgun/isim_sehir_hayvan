import 'dart:convert';
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';

Map<String, String> _messages(String locale) {
  final file = File('lib/l10n/app_$locale.arb');
  final bundle = jsonDecode(file.readAsStringSync()) as Map<String, dynamic>;
  return {
    for (final entry in bundle.entries)
      if (!entry.key.startsWith('@')) entry.key: entry.value as String,
  };
}

Set<String> _placeholders(String message) => RegExp(r'\{([a-zA-Z_]\w*)\s*[,}]')
    .allMatches(message)
    .map((match) => match.group(1)!)
    .toSet();

void main() {
  final turkish = _messages('tr');
  for (final locale in ['en', 'de', 'es']) {
    test('$locale matches the Turkish ARB keys and placeholders', () {
      final translations = _messages(locale);
      expect(translations.keys, unorderedEquals(turkish.keys));
      for (final entry in turkish.entries) {
        final translation = translations[entry.key]!;
        expect(translation.trim(), isNotEmpty, reason: entry.key);
        expect(_placeholders(translation),
            unorderedEquals(_placeholders(entry.value)),
            reason: entry.key);
      }
    });
  }
}
