import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:isim_sehir_hayvan/kelime_islem/kelime_islem_menu_page.dart';
import 'package:isim_sehir_hayvan/l10n/app_localizations.dart';

void main() {
  testWidgets('the German menu and friend-room entry use the app language',
      (tester) async {
    tester.view.devicePixelRatio = 1;
    tester.view.physicalSize = const Size(320, 568);
    addTearDown(tester.view.reset);

    await tester.pumpWidget(const MaterialApp(
      locale: Locale('de'),
      localizationsDelegates: AppLocalizations.localizationsDelegates,
      supportedLocales: AppLocalizations.supportedLocales,
      home: KelimeIslemMenuPage(
          oyuncuAdi: 'Misafir', yuzIndex: 0, aksesuarIndex: 0, renkIndex: 0),
    ));
    await tester.pumpAndSettle();
    expect(find.text('Wort und Zahl'), findsOneWidget);
    expect(find.text('Willkommen, Gast!'), findsOneWidget);
    expect(find.text('Wortschwierigkeit'), findsOneWidget);
    expect(find.text('Allein spielen'), findsOneWidget);

    final playWithFriends = find.text('Mit Freunden spielen (2–10 Personen)');
    await tester.ensureVisible(playWithFriends);
    await tester.tap(playWithFriends);
    await tester.pumpAndSettle();
    expect(find.text('Raum erstellen'), findsOneWidget);
    final joinByCode = find.text('Mit Code beitreten');
    await tester.tap(joinByCode);
    await tester.pumpAndSettle();
    expect(find.text('Raum beitreten'), findsOneWidget);
    expect(find.text('Abbrechen'), findsOneWidget);

    tester.view.physicalSize = const Size(1440, 900);
    await tester.pumpAndSettle();
    expect(find.text('Raum beitreten'), findsOneWidget);
  });
}
