import 'dart:typed_data';

import 'package:flutter/foundation.dart' show SynchronousFuture;
import 'package:flutter/material.dart';
import 'package:flutter/services.dart' show CachingAssetBundle, rootBundle;
import 'package:flutter_test/flutter_test.dart';
import 'package:isim_sehir_hayvan/database/database_manifest.dart';
import 'package:isim_sehir_hayvan/game_mode_page.dart';
import 'package:isim_sehir_hayvan/game_selection_page.dart';
import 'package:isim_sehir_hayvan/harf_al/harf_al_menu_page.dart';
import 'package:isim_sehir_hayvan/l10n/app_localizations.dart';
import 'package:isim_sehir_hayvan/login_page.dart';
import 'package:isim_sehir_hayvan/result_page.dart';
import 'package:isim_sehir_hayvan/screens/tabu_oyunu.dart';
import 'package:isim_sehir_hayvan/services/app_language.dart';
import 'package:isim_sehir_hayvan/services/multiplayer_rooms.dart';
import 'package:isim_sehir_hayvan/widgets/app_language_menu.dart';
import 'package:isim_sehir_hayvan/widgets/game_letter_keyboard.dart';
import 'package:isim_sehir_hayvan/wordle/wordle_menu_page.dart';
import 'package:shared_preferences/shared_preferences.dart';

class _TabuTestAssets extends CachingAssetBundle {
  _TabuTestAssets(this.path, this.deck);

  final String path;
  final String deck;

  @override
  Future<ByteData> load(String key) => rootBundle.load(key);

  @override
  Future<String> loadString(String key, {bool cache = true}) =>
      key == path ? SynchronousFuture(deck) : rootBundle.loadString(key);
}

void main() {
  const expectedLabels = {
    'tr': (
      'Giriş Yap ve Başla',
      'İsim Şehir Hayvan Oyunu',
      'OYUN MODU SEÇİN',
      '100 Puan'
    ),
    'en': (
      'Login and Start',
      'Word Categories',
      'CHOOSE GAME MODE',
      '100 points'
    ),
    'de': (
      'Anmelden und Starten',
      'Stadt Land Fluss',
      'SPIELMODUS WÄHLEN',
      '100 Punkte'
    ),
    'es': (
      'Iniciar sesión y Empezar',
      'Tutti Frutti',
      'ELEGIR MODO DE JUEGO',
      '100 puntos'
    ),
  };

  for (final entry in expectedLabels.entries) {
    testWidgets(
        '${entry.key}: sign-in, game selection, modes and scoring use the app language',
        (tester) async {
      SharedPreferences.setMockInitialValues({});
      tester.view.devicePixelRatio = 1;
      tester.view.physicalSize = const Size(360, 720);
      addTearDown(tester.view.reset);

      Future<void> open(Widget page) async {
        await tester.pumpWidget(MaterialApp(
          locale: Locale(entry.key),
          localizationsDelegates: AppLocalizations.localizationsDelegates,
          supportedLocales: AppLocalizations.supportedLocales,
          home: page,
        ));
        await tester.pumpAndSettle();
        expect(tester.takeException(), isNull);
      }

      final (signIn, game, modes, points) = entry.value;
      await open(const LoginPage());
      expect(find.text(signIn), findsOneWidget);
      final start = find.text(signIn);
      await tester.ensureVisible(start);
      await tester.tap(start);
      await tester.pumpAndSettle();
      final l10n = lookupAppLocalizations(Locale(entry.key));
      expect(find.text(l10n.userAgreementRequired), findsOneWidget);

      await open(const GameSelectionPage(
          oyuncuAdi: 'Ada', yuzIndex: 0, aksesuarIndex: 0, renkIndex: 0));
      final mainGame = find.text(game);
      expect(mainGame, findsOneWidget);
      await tester.ensureVisible(mainGame);
      await tester.tap(mainGame);
      await tester.pumpAndSettle();
      expect(find.byType(GameModePage), findsOneWidget);
      expect(find.bySemanticsLabel(modes), findsOneWidget);

      await tester.pumpWidget(const SizedBox.shrink());
      await open(const ResultPage(
        oyuncuAdi: 'Ada',
        tumMacSkorlari: {'Ada': 100, 'Luis': 68},
        eskiGenelPuan: 1,
        yeniGenelPuan: 100,
        eskiSiralama: 4,
        yeniSiralama: 3,
      ));
      expect(find.text(points), findsNWidgets(2));

      final report = find.byTooltip(l10n.reportPlayerTooltip);
      await tester.ensureVisible(report);
      await tester.tap(report);
      await tester.pumpAndSettle();
      expect(find.text(l10n.reportPlayerDescription('Luis')), findsOneWidget);
    });
  }

  testWidgets('shared keyboard uses the active game language', (tester) async {
    final semantics = tester.ensureSemantics();
    final keys = <String>[];
    await tester.pumpWidget(MaterialApp(
      home: Scaffold(
        body: GameLetterKeyboard(
          language: DatabaseLanguage.de,
          rows: const [
            ['A', 'Ä', 'SİL'],
          ],
          onKey: keys.add,
          keyColors: (_) =>
              (background: Colors.white, foreground: Colors.black),
          accent: Colors.blue,
          dividerColor: Colors.blue,
        ),
      ),
    ));
    expect(find.text('SENDEN'), findsOneWidget);
    expect(find.bySemanticsLabel('Löschen'), findsOneWidget);
    await tester.tap(find.text('SENDEN'));
    expect(keys, ['ENTER']);
    semantics.dispose();
  });

  testWidgets('game start screens follow the app locale on a narrow display',
      (tester) async {
    tester.view.devicePixelRatio = 1;
    tester.view.physicalSize = const Size(320, 640);
    addTearDown(tester.view.reset);

    Future<void> open(Widget page, String language) async {
      await tester.pumpWidget(MaterialApp(
        locale: Locale(language),
        localizationsDelegates: AppLocalizations.localizationsDelegates,
        supportedLocales: AppLocalizations.supportedLocales,
        home: page,
      ));
      await tester.pumpAndSettle();
      expect(tester.takeException(), isNull);
    }

    await open(const WordleMenuPage.webSolo(), 'es');
    expect(find.text('Dificultad'), findsOneWidget);
    expect(find.text('Zorluk'), findsNothing);

    await open(const HarfAlMenuPage.solo(), 'de');
    expect(find.text('Buchstabenquiz'), findsOneWidget);
    expect(find.text('Schwierigkeit'), findsOneWidget);
    expect(find.text('Zorluk'), findsNothing);
  });

  test('the selected app language is restored on startup', () async {
    SharedPreferences.setMockInitialValues({});
    addTearDown(() => appLocale.value = const Locale('tr'));
    await selectAppLanguage(const Locale('es'));
    appLocale.value = const Locale('tr');
    await loadAppLanguage();
    expect(appLocale.value.languageCode, 'es');
  });

  const tabuLabels = {
    'tr': ('OYUNU BAŞLAT', 'Hayvanlar ve Doğa (34)'),
    'en': ('START GAME', 'Animals and nature (38)'),
    'de': ('SPIEL STARTEN', 'Tiere und Natur (38)'),
    'es': ('INICIAR PARTIDA', 'Animales y naturaleza (38)'),
  };
  for (final MapEntry(key: language, value: (start, animals))
      in tabuLabels.entries) {
    testWidgets('$language: Tabu loads the selected deck', (tester) async {
      SharedPreferences.setMockInitialValues({});
      addTearDown(() => appLocale.value = const Locale('tr'));
      appLocale.value = Locale(language);
      final path = language == 'tr'
          ? 'assets/data/tabu_kartlari_genisletilmis.json'
          : 'assets/data/tabu_kartlari_diller.json';
      final deck = await tester.runAsync(() => rootBundle.loadString(path));
      await tester.pumpWidget(
        DefaultAssetBundle(
          bundle: _TabuTestAssets(path, deck!),
          child: ValueListenableBuilder<Locale>(
            valueListenable: appLocale,
            builder: (_, locale, child) => MaterialApp(
              locale: locale,
              localizationsDelegates: AppLocalizations.localizationsDelegates,
              supportedLocales: AppLocalizations.supportedLocales,
              home: const TabuOyunuEkrani(),
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();
      expect(find.text(start), findsOneWidget);
      expect(find.text(animals), findsOneWidget);
      expect(find.byType(AppLanguageMenu), findsNothing);
    });
  }

  test('online word games require the selected app language', () {
    for (final game in multiplayerGameTypes) {
      final room = {
        'oyunTuru': game,
        'odaDili': 'de',
        'durum': 'BEKLENIYOR',
        'oyuncular': <String>['Ana'],
        'kurucu': 'Ana',
      };
      expect(
          MultiplayerRooms.checkMembership(room,
                  code: '1234', player: 'Luis', language: 'de')
              .gameType,
          game);
      expect(
          () => MultiplayerRooms.checkMembership(room,
              code: '1234', player: 'Luis', language: 'es'),
          throwsA(isA<RoomException>()));
    }
  });
}
