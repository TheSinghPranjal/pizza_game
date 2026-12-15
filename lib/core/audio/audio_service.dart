import 'dart:async';

import 'package:audioplayers/audioplayers.dart';

abstract interface class AudioService {
  void play(String effect, {double volume});
  void music(String? track);
  void setSound(bool on);
  void setMusic(bool on);
  void setBackgrounded(bool away);
}

class SilentAudio implements AudioService {
  const SilentAudio();
  @override
  void play(String effect, {double volume = 1}) {}
  @override
  void music(String? track) {}
  @override
  void setSound(bool on) {}
  @override
  void setMusic(bool on) {}
  @override
  void setBackgrounded(bool away) {}
}

/// Round-robin effect voices plus one looping music player. Audio problems never reach the game.
class DeviceAudio implements AudioService {
  DeviceAudio() {
    _quiet(() => AudioPlayer.global.setAudioContext(AudioContextConfig(focus: AudioContextConfigFocus.mixWithOthers, respectSilence: true).build()));
  }

  static const _voices = 6;

  /// Continuous gestures fire many events; these keep their sounds from piling up.
  static const _minGapMs = {'grate': 200, 'dough': 260, 'stir': 360, 'sprinkle': 110, 'plop': 45, 'chop': 60, 'error': 300};

  final _pool = <AudioPlayer>[];
  final _last = <String, int>{};
  AudioPlayer? _musicPlayer;
  String? _track;
  Future<void> _musicQueue = Future.value();
  int _next = 0;
  bool _sound = true, _music = true, _away = false;

  /// The plugin polls the playback position every frame by default; the game never needs it.
  AudioPlayer _player() => AudioPlayer()..positionUpdater = null;

  void _quiet(Future<void> Function() f) => unawaited(Future.sync(f).catchError((Object _) {}));

  @override
  void play(String effect, {double volume = 1}) {
    if (!_sound || _away) return;
    final now = DateTime.now().millisecondsSinceEpoch;
    if (now - (_last[effect] ?? 0) < (_minGapMs[effect] ?? 0)) return;
    _last[effect] = now;
    _quiet(() async {
      if (_pool.length < _voices) _pool.add(_player());
      final p = _pool[_next++ % _pool.length];
      await p.stop();
      await p.play(AssetSource('audio/effects/$effect.wav'), volume: volume);
    });
  }

  @override
  void music(String? track) {
    if (_track == track) return;
    _track = track;
    _apply();
  }

  /// One change at a time, so a quick away-and-back can never leave music playing in the background.
  void _apply() => _musicQueue = _musicQueue.then((_) => _applyNow()).catchError((Object _) {});

  Future<void> _applyNow() async {
    final p = _musicPlayer ??= _player();
    await p.stop();
    if (_track == null || !_music || _away) return;
    await p.setReleaseMode(ReleaseMode.loop);
    await p.play(AssetSource('audio/music/$_track.m4a'), volume: .32);
  }

  @override
  void setSound(bool on) => _sound = on;

  @override
  void setMusic(bool on) {
    if (_music == on) return;
    _music = on;
    _apply();
  }

  @override
  void setBackgrounded(bool away) {
    if (_away == away) return;
    _away = away;
    _apply();
  }
}
