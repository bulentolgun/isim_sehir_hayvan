import 'package:flutter/widgets.dart';

import '../database/database_manifest.dart';
import '../l10n/app_localizations.dart';

class HangmanText {
  const HangmanText(this.language);

  HangmanText.of(BuildContext context)
      : language = Localizations.localeOf(context).languageCode;

  final String language;

  String call(String tr, String en, String de, String es) => switch (language) {
        'en' => en,
        'de' => de,
        'es' => es,
        _ => tr,
      };

  String category(String? name) => name == null
      ? call('Kategori ipucu yok', 'No category hint', 'Kein Kategoriehinweis',
          'Sin pista de categoría')
      : '${call('KATEGORİ', 'CATEGORY', 'KATEGORIE', 'CATEGORÍA')}: $name';

  String hint(String? name, String? clue) => clue == null || clue.isEmpty
      ? category(name)
      : lookupAppLocalizations(Locale(DatabaseLanguage.fromCode(language).name))
          .hangmanDefinitionHint(clue);

  String get packageError => call(
      'Adam Asmaca kelime paketi açılamadı.',
      'Could not open the Hangman word pack.',
      'Das Galgenmännchen-Wortpaket konnte nicht geöffnet werden.',
      'No se pudo abrir el paquete de palabras del ahorcado.');

  String get retry =>
      call('Tekrar dene', 'Try again', 'Erneut versuchen', 'Reintentar');

  String difficulty(DatabaseDifficulty value) => switch (value) {
        DatabaseDifficulty.easy => call('Kolay', 'Easy', 'Leicht', 'Fácil'),
        DatabaseDifficulty.medium => call('Orta', 'Medium', 'Mittel', 'Medio'),
        DatabaseDifficulty.hard => call('Zor', 'Hard', 'Schwer', 'Difícil'),
        DatabaseDifficulty.review => throw ArgumentError.value(value),
      };

  static String languageName(DatabaseLanguage value) => switch (value) {
        DatabaseLanguage.tr => 'Türkçe',
        DatabaseLanguage.en => 'English',
        DatabaseLanguage.de => 'Deutsch',
        DatabaseLanguage.es => 'Español',
      };
}
