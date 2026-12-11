import 'dart:async';

import 'package:audioplayers/audioplayers.dart';
import 'package:flutter/foundation.dart';

class CrystalFlowMusic {
  static const _track = 'audio/crystal_flow_loop.wav';

  AudioPlayer? _player;
  Future<void> _operations = Future.value();
  bool _prepared = false;
  bool _shouldPlay = false;
  bool _disposed = false;

  void setPlaying(bool playing) {
    if (_disposed || _shouldPlay == playing) return;
    _shouldPlay = playing;

    _operations = _operations.then((_) async {
      if (_disposed || _shouldPlay != playing) return;
      if (!playing) {
        if (_prepared) await _player!.pause();
        return;
      }

      final player = _player ??= AudioPlayer();
      if (!_prepared) {
        await player.setReleaseMode(ReleaseMode.loop);
        await player.setVolume(.48);
        await player.setSource(AssetSource(_track));
        _prepared = true;
      }
      if (!_disposed && _shouldPlay) await player.resume();
    }).catchError(_reportError);
  }

  void dispose() {
    _disposed = true;
    unawaited(_operations.then((_) async {
      await _player?.dispose();
    }).catchError(_reportError));
  }

  void _reportError(Object error) {
    debugPrint('Crystal Flow music: $error');
  }
}
