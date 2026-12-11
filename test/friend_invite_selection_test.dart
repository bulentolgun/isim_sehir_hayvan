import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:isim_sehir_hayvan/l10n/app_localizations.dart';
import 'package:isim_sehir_hayvan/widgets/online_friend_invite_picker.dart';

void main() {
  testWidgets('ten online friends are submitted as one selection',
      (tester) async {
    tester.view.devicePixelRatio = 1;
    tester.view.physicalSize = const Size(360, 600);
    addTearDown(tester.view.reset);
    final names = List.generate(
        11, (index) => 'Arkadaş ${(index + 1).toString().padLeft(2, '0')}');
    final submissions = <List<String>>[];

    await tester.pumpWidget(_app(Center(
      child: SizedBox(
        height: 258,
        child: FriendInviteSelection(
          friends: {
            for (final name in names) name: true,
            'Çevrimdışı arkadaş': false,
          },
          accent: Colors.purple,
          onInvite: submissions.add,
        ),
      ),
    )));

    Finder tile(String name) => find.byKey(ValueKey(name));
    for (final name in names.take(10)) {
      await tester.scrollUntilVisible(tile(name), 110);
      await tester.tap(tile(name));
      await tester.pump();
    }
    expect(submissions, isEmpty);
    final extra = tile(names.last);
    await tester.scrollUntilVisible(extra, 110);
    expect(tester.widget<CheckboxListTile>(extra).onChanged, isNull);
    final offline = tile('Çevrimdışı arkadaş');
    await tester.scrollUntilVisible(offline, 110);
    expect(tester.widget<CheckboxListTile>(offline).onChanged, isNull);

    await tester.tap(find.text('Davet Et (10/10)'));
    await tester.tap(find.text('Davet Et (10/10)'));
    expect(submissions, [names.take(10).toList()]);
  });

  testWidgets('a friend going offline is removed from the selected invites',
      (tester) async {
    final friends = ValueNotifier({'Ada': true, 'Deniz': true});
    addTearDown(friends.dispose);
    final submissions = <List<String>>[];

    await tester.pumpWidget(_app(ValueListenableBuilder<Map<String, bool>>(
      valueListenable: friends,
      builder: (context, status, _) => FriendInviteSelection(
        friends: status,
        accent: Colors.purple,
        onInvite: submissions.add,
      ),
    )));
    final onlineLabel = find.descendant(
      of: find.byKey(const ValueKey('Ada')),
      matching: find.text('Çevrimiçi'),
    );
    final onlineStyle = tester.widget<Text>(onlineLabel).style!;
    expect(onlineStyle.fontWeight, FontWeight.w800);
    expect(onlineStyle.fontSize, greaterThanOrEqualTo(14));
    expect(
      find.ancestor(
        of: onlineLabel,
        matching: find.byWidgetPredicate((widget) =>
            widget is DecoratedBox &&
            widget.decoration is BoxDecoration &&
            (widget.decoration as BoxDecoration).color ==
                const Color(0xFFDCFCE7)),
      ),
      findsOneWidget,
    );
    await tester.tap(find.text('Ada'));
    await tester.tap(find.text('Deniz'));
    await tester.pump();
    expect(find.text('Davet Et (2/10)'), findsOneWidget);

    friends.value = {'Ada': true, 'Deniz': false};
    await tester.pump();
    expect(
      find.descendant(
        of: find.byKey(const ValueKey('Deniz')),
        matching: find.text('Çevrimdışı'),
      ),
      findsOneWidget,
    );
    await tester.tap(find.text('Davet Et (1/10)'));
    expect(submissions, [
      ['Ada']
    ]);
  });
}

Widget _app(Widget child) => MaterialApp(
      locale: const Locale('tr'),
      supportedLocales: AppLocalizations.supportedLocales,
      localizationsDelegates: AppLocalizations.localizationsDelegates,
      home: Scaffold(body: child),
    );
