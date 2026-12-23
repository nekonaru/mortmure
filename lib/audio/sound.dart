// Synthesized sound effects and music. No audio assets: short WAV buffers are
// generated at runtime and played through audioplayers.
import 'dart:async';
import 'dart:isolate';
import 'dart:math' as math;
import 'dart:typed_data';

import 'package:audioplayers/audioplayers.dart';

import '../meta/profile.dart';

class Sound {
  Sound._();
  static final Sound i = Sound._();

  static const int _rate = 22050;
  final List<AudioPlayer> _pool = [];
  final Map<String, Uint8List> _cache = {};
  AudioPlayer? _musicPlayer;
  String? _musicTrack;
  Profile? _profile;
  int _next = 0;
  bool _ready = false;
  bool _musicOn = true;

  /// The track most recently requested via [music], even when no player
  /// is available. Exposed for tests.
  String? get currentMusicTrack => _musicTrack;

  Future<void> init(Profile profile) async {
    _profile = profile;
    if (_ready) return;
    _ready = true;
    _musicOn = profile.music;
    profile.addListener(_onProfileChanged);
    try {
      // Mix with whatever the player is listening to instead of taking
      // audio focus and pausing their music.
      await AudioPlayer.global.setAudioContext(
        AudioContext(
          android: const AudioContextAndroid(
            audioFocus: AndroidAudioFocus.none,
          ),
          iOS: AudioContextIOS(
            options: const {AVAudioSessionOptions.mixWithOthers},
          ),
        ),
      );
    } catch (_) {
      // Audio must never break the game.
    }
    try {
      for (var i = 0; i < 4; i++) {
        final p = AudioPlayer();
        await p.setReleaseMode(ReleaseMode.stop);
        _pool.add(p);
      }
      _musicPlayer = AudioPlayer();
      await _musicPlayer!.setReleaseMode(ReleaseMode.loop);
      await _musicPlayer!.setVolume(0.35);
    } catch (_) {
      // Audio must never break the game (for example on an emulator without sound).
      _pool.clear();
      _musicPlayer = null;
    }
  }

  Future<void> play(String name) async {
    final p = _profile;
    if (p == null || !p.sound || _pool.isEmpty) return;
    final bytes = _cache.putIfAbsent(name, () => _build(name));
    final player = _pool[_next++ % _pool.length];
    try {
      await player.stop();
      await player.play(BytesSource(bytes));
    } catch (_) {
      // Audio must never break the game.
    }
  }

  // React to the MUSIC setting: stop when it turns off, resume the
  // remembered track when it turns back on.
  void _onProfileChanged() {
    final p = _profile;
    if (p == null || p.music == _musicOn) return;
    _musicOn = p.music;
    if (!p.music) {
      unawaited(
        _musicPlayer?.stop().catchError((_) {}) ?? Future<void>.value(),
      );
    } else {
      final track = _musicTrack;
      if (track != null) unawaited(music(track));
    }
  }

  Future<void> music(String track) async {
    final p = _profile;
    if (p == null) return;
    // Remember the desired track first, so it can resume when the player
    // becomes available or the MUSIC setting turns back on.
    final previous = _musicTrack;
    _musicTrack = track;
    if (!p.music || _musicPlayer == null) return;
    if (previous == track && _musicPlayer!.state == PlayerState.playing) return;
    // Synthesizing 8 seconds of audio takes real time: keep it off the UI
    // thread so opening a battle never hitches.
    var bytes = _cache['music_$track'];
    if (bytes == null) {
      bytes = await Isolate.run<Uint8List>(() => _musicBytes(track));
      _cache['music_$track'] = bytes;
      // The player may have changed track or disabled music while the
      // isolate was synthesizing: never overwrite the newer choice.
      if (_musicTrack != track || !p.music) return;
    }
    try {
      await _musicPlayer!.stop();
      await _musicPlayer!.play(BytesSource(bytes));
    } catch (_) {
      // Audio must never break the game.
    }
  }

  Future<void> stopMusic() async {
    _musicTrack = null;
    try {
      await _musicPlayer?.stop();
    } catch (_) {}
  }

  /// Silences music while the app is in the background, keeping the track
  /// so [resumeMusic] can bring it back.
  Future<void> pauseMusic() async {
    try {
      await _musicPlayer?.pause();
    } catch (_) {}
  }

  Future<void> resumeMusic() async {
    if (_profile?.music != true) return;
    try {
      await _musicPlayer?.resume();
    } catch (_) {}
  }

  Uint8List _build(String name) {
    switch (name) {
      case 'shot_throw':
        return _tone(320, 0.06, endFreq: 180, wave: _Wave.noise, vol: 0.5);
      case 'shot_string':
        return _tone(520, 0.08, endFreq: 200, wave: _Wave.square, vol: 0.35);
      case 'shot_gun':
        return _tone(180, 0.07, endFreq: 60, wave: _Wave.noise, vol: 0.6);
      case 'shot_launcher':
        return _tone(120, 0.12, endFreq: 50, wave: _Wave.noise, vol: 0.6);
      case 'shot_fire':
        return _tone(200, 0.08, endFreq: 140, wave: _Wave.noise, vol: 0.35);
      case 'shot_energy':
        return _tone(880, 0.1, endFreq: 1320, wave: _Wave.sine, vol: 0.3);
      case 'splat':
        return _tone(140, 0.16, endFreq: 40, wave: _Wave.noise, vol: 0.6);
      case 'coin':
        return _chime(const [1046, 1318], 0.09);
      case 'buy':
        return _chime(const [523, 659, 784], 0.08);
      case 'win':
        return _chime(const [523, 659, 784, 1046], 0.12);
      case 'lose':
        return _chime(const [392, 330, 262, 196], 0.16);
      case 'gate':
        return _chime(const [880, 1174], 0.1);
      case 'boss':
        return _tone(80, 0.4, endFreq: 50, wave: _Wave.square, vol: 0.5);
      case 'wallhit':
        return _tone(110, 0.12, endFreq: 55, wave: _Wave.noise, vol: 0.5);
      default:
        return _tone(440, 0.05, endFreq: 440, wave: _Wave.sine, vol: 0.2);
    }
  }

  /// Synthesizes a music loop. Runs in a background isolate from [music].
  static Uint8List buildMusicBytes(String track) => _musicBytes(track);

  Uint8List _chime(List<double> freqs, double step) {
    final total = (freqs.length * step + 0.12);
    final n = (total * _rate).round();
    final out = List<double>.filled(n, 0);
    for (var fi = 0; fi < freqs.length; fi++) {
      final start = (fi * step * _rate).round();
      final dur = (0.18 * _rate).round();
      for (var i = 0; i < dur && start + i < n; i++) {
        final t = i / _rate;
        final env = math.exp(-t * 18);
        out[start + i] += math.sin(2 * math.pi * freqs[fi] * t) * env * 0.3;
      }
    }
    return _wav(out);
  }

  Uint8List _tone(
    double freq,
    double dur, {
    double? endFreq,
    _Wave wave = _Wave.sine,
    double vol = 0.3,
  }) {
    final n = (dur * _rate).round();
    final out = List<double>.filled(n, 0);
    final rnd = math.Random(7);
    var phase = 0.0;
    for (var i = 0; i < n; i++) {
      final f = (i / n) * ((endFreq ?? freq) - freq) + freq;
      phase += 2 * math.pi * f / _rate;
      final env = math.exp(-(i / n) * 5);
      final double v;
      switch (wave) {
        case _Wave.square:
          v = math.sin(phase) > 0 ? 1 : -1;
        case _Wave.noise:
          v = (rnd.nextDouble() * 2 - 1) * (0.5 + 0.5 * math.sin(phase));
        case _Wave.sine:
          v = math.sin(phase);
      }
      out[i] = v * env * vol;
    }
    return _wav(out);
  }

  Uint8List _wav(List<double> samples) => _wavBytes(samples, _rate);
}

const int kAudioRate = 22050;

/// Music loop for [track]. Pure math, so it can run in an isolate.
/// The length is a whole number of beats and the tail crossfades into the
/// head, so looping it does not click.
Uint8List _musicBytes(String track) {
  final base = track.split('_').first;
  final themeIdx = int.tryParse(track.split('_').last) ?? 0;
  final battle = base == 'battle' || base == 'boss';
  final boss = base == 'boss';
  final beatHz = battle ? 2.2 : 1.4;
  final beats = (8 * beatHz).round();
  final len = (beats / beatHz * kAudioRate).round();
  final root =
      (boss ? 49.0 : (battle ? 55.0 : 65.0)) *
      math.pow(2, themeIdx / 12).toDouble();
  final samples = List<double>.filled(len, 0);
  for (var i = 0; i < len; i++) {
    final t = i / kAudioRate;
    final beat = (t * beatHz).floor();
    final arp = (boss
        ? const [0, 3, 6, 9, 6, 3]
        : const [0, 3, 7, 10, 7, 3])[beat % 6];
    final freq = root * math.pow(2, arp / 12).toDouble();
    final env = math.exp(-((t * beatHz) % 1) * 4);
    final drone = math.sin(2 * math.pi * root * 0.5 * t) * 0.18;
    final pluck = math.sin(2 * math.pi * freq * t) * 0.12 * env;
    final pad = math.sin(2 * math.pi * root * t) * 0.06;
    samples[i] = (drone + pluck + pad).clamp(-0.9, 0.9) * 0.5;
  }
  // Crossfade the tail into the head so the loop point is seamless.
  const xf = kAudioRate ~/ 50; // 20 ms
  for (var i = 0; i < xf; i++) {
    final f = i / xf;
    final tail = samples[len - xf + i];
    samples[len - xf + i] = tail * (1 - f) + samples[i] * f;
  }
  return _wavBytes(samples, kAudioRate);
}

Uint8List _wavBytes(List<double> samples, int rate) {
  final data = ByteData(44 + samples.length * 2);
  void str(int off, String s) {
    for (var i = 0; i < s.length; i++) {
      data.setUint8(off + i, s.codeUnitAt(i));
    }
  }

  str(0, 'RIFF');
  data.setUint32(4, 36 + samples.length * 2, Endian.little);
  str(8, 'WAVE');
  str(12, 'fmt ');
  data.setUint32(16, 16, Endian.little);
  data.setUint16(20, 1, Endian.little);
  data.setUint16(22, 1, Endian.little);
  data.setUint32(24, rate, Endian.little);
  data.setUint32(28, rate * 2, Endian.little);
  data.setUint16(32, 2, Endian.little);
  data.setUint16(34, 16, Endian.little);
  str(36, 'data');
  data.setUint32(40, samples.length * 2, Endian.little);
  for (var i = 0; i < samples.length; i++) {
    data.setInt16(
      44 + i * 2,
      (samples[i].clamp(-1.0, 1.0) * 32767).round(),
      Endian.little,
    );
  }
  return data.buffer.asUint8List();
}

enum _Wave { sine, square, noise }
