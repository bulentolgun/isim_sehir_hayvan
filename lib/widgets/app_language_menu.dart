import 'package:flutter/material.dart';

import '../l10n/app_localizations.dart';
import '../services/app_language.dart';

class AppLanguageMenu extends StatelessWidget {
  const AppLanguageMenu({super.key});

  static const _labels = {
    'tr': 'Türkçe',
    'de': 'Deutsch',
    'en': 'English',
    'es': 'Español',
  };

  @override
  Widget build(BuildContext context) {
    final language = Localizations.localeOf(context).languageCode;
    final l10n = AppLocalizations.of(context) ??
        lookupAppLocalizations(Locale(language));
    return PopupMenuButton<Locale>(
      icon: const Icon(Icons.language, color: Color(0xFF4A148C), size: 26),
      tooltip: l10n.appLanguageTooltip,
      initialValue: Locale(language),
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(15)),
      onSelected: selectAppLanguage,
      itemBuilder: (_) => [
        for (final entry in _labels.entries)
          PopupMenuItem(value: Locale(entry.key), child: Text(entry.value)),
      ],
    );
  }
}
