import 'package:flutter/foundation.dart' show kIsWeb;
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:isim_sehir_hayvan/ad_service.dart';
import 'package:isim_sehir_hayvan/contact_us_page.dart';
import 'package:isim_sehir_hayvan/l10n/app_localizations.dart';

void main() {
  testWidgets('web ad widgets take up no space', (tester) async {
    await tester.pumpWidget(const MaterialApp(
      home: Scaffold(
        body: Column(
          children: [BottomBannerAdWidget(), MediumRectangleAdWidget()],
        ),
      ),
    ));

    expect(tester.getSize(find.byType(BottomBannerAdWidget)), Size.zero);
    expect(tester.getSize(find.byType(MediumRectangleAdWidget)), Size.zero);
  }, skip: !kIsWeb);

  testWidgets('web contact page omits the entire ad section', (tester) async {
    await tester.pumpWidget(const MaterialApp(
      locale: Locale('tr'),
      supportedLocales: AppLocalizations.supportedLocales,
      localizationsDelegates: AppLocalizations.localizationsDelegates,
      home: ContactUsPage(oyuncuAdi: 'Deniz'),
    ));
    await tester.pumpAndSettle();

    expect(find.byType(MediumRectangleAdWidget), findsNothing);
    expect(
      find.byWidgetPredicate(
        (widget) => widget is Container && widget.constraints?.maxHeight == 250,
      ),
      findsNothing,
    );
  }, skip: !kIsWeb);
}
