import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:isim_sehir_hayvan/l10n/app_localizations.dart';
import 'package:isim_sehir_hayvan/widgets/room_invite_landing_page.dart';

void main() {
  for (final (isIOS, storeLabel, storeUrl) in [
    (
      true,
      "App Store'dan indir",
      'https://apps.apple.com/app/id6800477424',
    ),
    (
      false,
      "Google Play'den indir",
      'https://play.google.com/store/apps/details?id=com.tamam.isim_sehir_hayvan',
    ),
  ]) {
    testWidgets('$storeLabel, room code badge, and web continuation',
        (tester) async {
      var continued = false;
      Uri? launchedUri;

      await tester.pumpWidget(MaterialApp(
        locale: const Locale('tr'),
        localizationsDelegates: AppLocalizations.localizationsDelegates,
        supportedLocales: AppLocalizations.supportedLocales,
        home: RoomInviteLandingPage(
          isIOS: isIOS,
          roomCode: '4829',
          onOpenStore: (uri) async {
            launchedUri = uri;
            return true;
          },
          onContinueOnWeb: () => continued = true,
        ),
      ));
      await tester.pumpAndSettle();

      expect(find.text('ODA #4829'), findsOneWidget);
      expect(find.text(storeLabel), findsOneWidget);
      expect(continued, isFalse);
      expect(launchedUri, isNull);

      await tester.tap(find.text(storeLabel));
      await tester.pump();
      expect(launchedUri, Uri.parse(storeUrl));

      await tester.tap(find.text('Web’den devam et'));
      expect(continued, isTrue);
    });
  }
}
