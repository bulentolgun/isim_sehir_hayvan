import 'dart:async';

import 'package:flutter_test/flutter_test.dart';
import 'package:isim_sehir_hayvan/services/play_time_ad_gate.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  setUp(() => SharedPreferences.setMockInitialValues({}));

  test('eight minutes survive restart and the next safe transition shows an ad',
      () async {
    var elapsed = Duration.zero;
    var shown = 0;
    PlayTimeAdGate newGate() => PlayTimeAdGate(
          now: () => elapsed,
          showAd: () async {
            shown++;
            return true;
          },
        );

    final firstSession = newGate();
    addTearDown(() => firstSession.setForeground(false));
    await firstSession.initialize();
    firstSession.setForeground(true);
    elapsed += const Duration(minutes: 8);
    expect(await firstSession.beforeContinue(), isTrue);
    expect(shown, 0);
    firstSession.setForeground(false);
    await (await SharedPreferences.getInstance()).reload();

    elapsed += const Duration(hours: 1);
    final secondSession = newGate();
    addTearDown(() => secondSession.setForeground(false));
    await secondSession.initialize();
    secondSession.setForeground(true);
    elapsed += const Duration(minutes: 1, seconds: 59);
    expect(await secondSession.beforeContinue(), isTrue);
    expect(shown, 0);
    elapsed += const Duration(seconds: 1);
    expect(shown, 0);
    expect(await secondSession.beforeContinue(), isTrue);
    expect(shown, 1);

    final preferences = await SharedPreferences.getInstance();
    await preferences.reload();
    final thirdSession = newGate();
    addTearDown(() => thirdSession.setForeground(false));
    await thirdSession.initialize();
    thirdSession.setForeground(true);
    expect(await thirdSession.beforeContinue(), isTrue);
    expect(shown, 1);
  });

  test(
      'an unavailable ad stays due and concurrent transitions wait for dismissal',
      () async {
    var elapsed = Duration.zero;
    var attempts = 0;
    final dismissal = Completer<bool>();
    final gate = PlayTimeAdGate(
      now: () => elapsed,
      showAd: () => ++attempts == 1 ? Future.value(false) : dismissal.future,
    );
    addTearDown(() => gate.setForeground(false));
    await gate.initialize();
    gate.setForeground(true);
    elapsed += const Duration(minutes: 10);

    expect(await gate.beforeContinue(), isTrue);
    expect(attempts, 1);
    final continuing = gate.beforeContinue();
    expect(attempts, 2);
    expect(await gate.beforeContinue(), isFalse);
    elapsed += const Duration(minutes: 11);
    dismissal.complete(true);
    expect(await continuing, isTrue);

    expect(await gate.beforeContinue(), isTrue);
    expect(attempts, 2);
  });
}
