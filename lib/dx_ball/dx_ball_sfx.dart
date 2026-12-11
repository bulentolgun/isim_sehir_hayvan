import 'dart:math';
import 'dart:typed_data';

import 'package:audioplayers/audioplayers.dart';

import 'dx_ball_engine.dart';

/// Zero-asset retro arcade sound synthesizer for Tuğla Kırıcı.
/// Generates short 16-bit mono PCM WAV buffers in memory and plays them via
/// `audioplayers` [BytesSource] for low-latency feedback across mobile & web.
class DxBallSfx {
  DxBallSfx({this.enabled = true});

  static const int _sampleRate = 22050;
  static const int _poolSize = 4;

  static final Map<DxSoundEvent, Uint8List> _buffers = {
    DxSoundEvent.paddle: _synthSweep(380, 580, 0.065, volume: 0.42),
    DxSoundEvent.wall: _synthSweep(260, 200, 0.045, volume: 0.30),
    DxSoundEvent.brick: _synthSweep(520, 820, 0.065, volume: 0.38, square: 0.25),
    DxSoundEvent.armor: _synthSweep(900, 620, 0.075, volume: 0.35, square: 0.55),
    DxSoundEvent.explode: _synthExplosion(0.21, volume: 0.50),
    DxSoundEvent.powerUp: _synthArpeggio([523.25, 659.25, 783.99], 0.065, volume: 0.42),
    DxSoundEvent.laser: _synthSweep(1180, 340, 0.065, volume: 0.28, square: 0.35),
    DxSoundEvent.loseLife: _synthSweep(420, 145, 0.26, volume: 0.44, square: 0.30),
    DxSoundEvent.win:
        _synthArpeggio([523.25, 659.25, 783.99, 1046.5], 0.085, volume: 0.45),
    DxSoundEvent.gameOver:
        _synthArpeggio([392.0, 329.63, 220.0], 0.135, volume: 0.44),
  };

  bool enabled;
  bool _disposed = false;
  List<AudioPlayer>? _pool;
  int _cursor = 0;
  final Map<DxSoundEvent, DateTime> _lastPlayed = {};

  Future<void> play(DxSoundEvent event) async {
    if (!enabled || _disposed) return;

    final now = DateTime.now();
    final prev = _lastPlayed[event];
    if (prev != null && now.difference(prev).inMilliseconds < 28) {
      return;
    }
    _lastPlayed[event] = now;

    final bytes = _buffers[event];
    if (bytes == null) return;

    try {
      final pool = _ensurePool();
      final player = pool[_cursor];
      _cursor = (_cursor + 1) % pool.length;
      await player.stop();
      await player.play(BytesSource(bytes, mimeType: 'audio/wav'));
    } catch (_) {
      // Ignore audio errors on unsupported platforms or headless tests.
    }
  }

  List<AudioPlayer> _ensurePool() {
    if (_pool != null) return _pool!;
    _pool = List.generate(_poolSize, (_) {
      final p = AudioPlayer();
      p.setReleaseMode(ReleaseMode.stop);
      return p;
    });
    return _pool!;
  }

  Future<void> dispose() async {
    _disposed = true;
    final pool = _pool;
    _pool = null;
    if (pool == null) return;
    for (final player in pool) {
      try {
        await player.dispose();
      } catch (_) {}
    }
  }

  static Uint8List _synthSweep(
    double startHz,
    double endHz,
    double seconds, {
    double volume = 0.4,
    double square = 0.0,
  }) {
    final count = (_sampleRate * seconds).round();
    final samples = Int16List(count);
    var phase = 0.0;
    for (var i = 0; i < count; i++) {
      final t = i / count;
      final freq = startHz + (endHz - startHz) * t;
      phase += 2 * pi * freq / _sampleRate;
      final sine = sin(phase);
      final sq = sine >= 0 ? 1.0 : -1.0;
      final wave = sine * (1 - square) + sq * square;
      final env = (1.0 - t) * (i < 60 ? i / 60.0 : 1.0);
      samples[i] = (wave * env * volume * 32767).round().clamp(-32767, 32767);
    }
    return _encodeWav(samples);
  }

  static Uint8List _synthArpeggio(
    List<double> notes,
    double noteSeconds, {
    double volume = 0.4,
  }) {
    final perNote = (_sampleRate * noteSeconds).round();
    final samples = Int16List(perNote * notes.length);
    for (var n = 0; n < notes.length; n++) {
      final freq = notes[n];
      var phase = 0.0;
      for (var i = 0; i < perNote; i++) {
        final t = i / perNote;
        phase += 2 * pi * freq / _sampleRate;
        final wave = sin(phase) * 0.75 + (sin(phase * 2) * 0.25);
        final env = (1.0 - t * 0.65) * (i < 45 ? i / 45.0 : 1.0);
        samples[n * perNote + i] =
            (wave * env * volume * 32767).round().clamp(-32767, 32767);
      }
    }
    return _encodeWav(samples);
  }

  static Uint8List _synthExplosion(double seconds, {double volume = 0.5}) {
    final count = (_sampleRate * seconds).round();
    final samples = Int16List(count);
    final rng = Random(42);
    var phase = 0.0;
    var lp = 0.0;
    for (var i = 0; i < count; i++) {
      final t = i / count;
      final freq = 175.0 * (1.0 - t * 0.72);
      phase += 2 * pi * freq / _sampleRate;
      final boom = sin(phase) * 0.55;
      final white = rng.nextDouble() * 2.0 - 1.0;
      lp = lp * 0.78 + white * 0.22;
      final env = pow(1.0 - t, 1.5).toDouble();
      final val = (boom + lp * 0.9) * env * volume;
      samples[i] = (val * 32767).round().clamp(-32767, 32767);
    }
    return _encodeWav(samples);
  }

  static Uint8List _encodeWav(Int16List samples) {
    final dataSize = samples.length * 2;
    final buffer = ByteData(44 + dataSize);
    void writeAscii(int offset, String text) {
      for (var i = 0; i < text.length; i++) {
        buffer.setUint8(offset + i, text.codeUnitAt(i));
      }
    }

    writeAscii(0, 'RIFF');
    buffer.setUint32(4, 36 + dataSize, Endian.little);
    writeAscii(8, 'WAVE');
    writeAscii(12, 'fmt ');
    buffer.setUint32(16, 16, Endian.little); // PCM chunk size
    buffer.setUint16(20, 1, Endian.little); // PCM format
    buffer.setUint16(22, 1, Endian.little); // mono
    buffer.setUint32(24, _sampleRate, Endian.little);
    buffer.setUint32(28, _sampleRate * 2, Endian.little); // byte rate
    buffer.setUint16(32, 2, Endian.little); // block align
    buffer.setUint16(34, 16, Endian.little); // bits per sample
    writeAscii(36, 'data');
    buffer.setUint32(40, dataSize, Endian.little);

    for (var i = 0; i < samples.length; i++) {
      buffer.setInt16(44 + i * 2, samples[i], Endian.little);
    }
    return buffer.buffer.asUint8List();
  }
}
