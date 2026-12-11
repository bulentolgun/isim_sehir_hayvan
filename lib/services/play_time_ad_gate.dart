import 'dart:async';

import 'package:flutter/widgets.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../ad_service.dart';

class PlayTimeAdGate {
  PlayTimeAdGate({
    required Future<bool> Function() showAd,
    Duration Function()? now,
  })  : _showAd = showAd,
        _now = now ?? (() => _monotonicClock.elapsed);

  static final _monotonicClock = Stopwatch()..start();
  static final instance = PlayTimeAdGate(
    showAd: AdService.instance.showInterstitial,
  );

  static const _preferenceKey = 'play_time_ad_elapsed_ms';
  static const _interval = Duration(minutes: 10);
  static const _checkpointInterval = Duration(seconds: 5);

  final Future<bool> Function() _showAd;
  final Duration Function() _now;
  SharedPreferences? _preferences;
  int _persistedMilliseconds = 0;
  Duration _elapsed = Duration.zero;
  Duration? _activeSince;
  Timer? _checkpointTimer;
  bool _foreground = false;
  bool _showingAd = false;
  bool _writing = false;

  Future<void> initialize() async {
    if (_preferences != null) return;
    try {
      final preferences = await SharedPreferences.getInstance();
      _persistedMilliseconds = preferences.getInt(_preferenceKey) ?? 0;
      _elapsed = Duration(
          milliseconds:
              _persistedMilliseconds.clamp(0, _interval.inMilliseconds));
      _preferences = preferences;
    } catch (error) {
      debugPrint('Oyun süresi yüklenemedi: $error');
    }
  }

  void setForeground(bool foreground) {
    if (_foreground == foreground) return;
    _foreground = foreground;
    _updateClock();
  }

  // Call only at points where play can wait for a full-screen ad to close.
  Future<bool> beforeContinue() async {
    if (_showingAd) return false;
    _checkpoint();
    if (!_foreground || _elapsed < _interval) return true;

    _showingAd = true;
    _updateClock();
    try {
      if (await _showAd()) _elapsed = Duration.zero;
    } catch (error) {
      debugPrint('Geçiş reklamı gösterilemedi: $error');
    } finally {
      _showingAd = false;
      _updateClock();
    }
    return true;
  }

  void _updateClock() {
    _checkpoint();
    _checkpointTimer?.cancel();
    if (_foreground && !_showingAd && _elapsed < _interval) {
      _activeSince = _now();
      _checkpointTimer =
          Timer.periodic(_checkpointInterval, (_) => _checkpoint());
    } else {
      _activeSince = null;
      _checkpointTimer = null;
    }
  }

  void _checkpoint() {
    final start = _activeSince;
    if (start != null) {
      final now = _now();
      _elapsed += now - start;
      _activeSince = now;
      if (_elapsed >= _interval) {
        _elapsed = _interval;
        _activeSince = null;
        _checkpointTimer?.cancel();
        _checkpointTimer = null;
      }
    }
    _saveIfNeeded();
  }

  void _saveIfNeeded() {
    final preferences = _preferences;
    final milliseconds = _elapsed.inMilliseconds;
    if (preferences == null ||
        _writing ||
        _persistedMilliseconds == milliseconds) {
      return;
    }
    _writing = true;
    unawaited(_save(preferences, milliseconds));
  }

  Future<void> _save(SharedPreferences preferences, int milliseconds) async {
    var saved = false;
    try {
      saved = await preferences.setInt(_preferenceKey, milliseconds);
    } catch (error) {
      debugPrint('Oyun süresi kaydedilemedi: $error');
    } finally {
      _writing = false;
      if (saved) {
        _persistedMilliseconds = milliseconds;
        _saveIfNeeded();
      }
    }
  }
}

Future<bool> waitForAdBreak(BuildContext context) async {
  if (!context.mounted) return false;
  final route = ModalRoute.of(context);
  if (route?.isCurrent == false) return false;
  return await PlayTimeAdGate.instance.beforeContinue() &&
      context.mounted &&
      (route?.isCurrent ?? true);
}

Future<void> pushAfterAdBreak(BuildContext context, Route<void> route) async {
  if (!await waitForAdBreak(context) || !context.mounted) return;
  await Navigator.of(context).push(route);
}
