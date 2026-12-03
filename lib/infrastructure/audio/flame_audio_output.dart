import 'dart:async';
import 'dart:math' as math;

import 'package:flame_audio/flame_audio.dart';
import 'package:flutter/foundation.dart';

import '../../config/game_config.dart';
import '../../core/audio/sfx_port.dart';
import 'music_playlist.dart';

/// Music and SFX on `audioplayers`, with files from `assets/audio/`
/// (prepared by `tool/prepare_audio.sh`).
///
/// Each cue owns `audio.maxVoicesPerCue` players used in turn, so one more
/// sound of a kind replaces its oldest voice. `AudioPool` is not used: it
/// keeps creating players past its maximum (D-038).
final class FlameAudioOutput implements AudioOutput {
  FlameAudioOutput._(this._config, this._music, this._voices, this._random);

  static const List<String> _tracks = ['music_1.mp3', 'music_2.mp3'];

  /// The drip comes in baked pitch variants (-10..+10 %): Web `<audio>`
  /// keeps the pitch when the playback rate changes.
  static const Map<SfxCue, List<String>> _files = {
    SfxCue.fireBurst: ['fire_start.mp3'],
    SfxCue.sausageIgnite: ['sausage_ignite.mp3'],
    SfxCue.packDing: ['pack_ding.mp3'],
    SfxCue.greaseDrip: [
      'grease_drip_0.mp3',
      'grease_drip_1.mp3',
      'grease_drip_2.mp3',
      'grease_drip_3.mp3',
      'grease_drip_4.mp3',
    ],
  };

  final AudioConfig _config;
  final MusicPlaylist _music;
  final Map<SfxCue, _VoiceRing> _voices;
  final math.Random _random;
  bool _muted = false;

  /// Preloads the SFX; music streams when it starts. A file that fails to
  /// load only logs — the game must start without sound rather than not at all.
  static Future<FlameAudioOutput> load(AudioConfig config) async {
    try {
      await FlameAudio.audioCache.loadAll([
        for (final files in _files.values) ...files,
      ]);
    } on Object catch (e) {
      _log(e);
    }
    final music = MusicPlaylist(
      player: _AudioPlayerTrack(await _newPlayer(PlayerMode.mediaPlayer)),
      tracks: _tracks,
      volume: config.musicVolume,
      onError: _log,
    );
    final voices = {
      for (final cue in SfxCue.values)
        cue: _VoiceRing([
          for (var i = 0; i < config.maxVoicesPerCue; i++)
            await _newPlayer(PlayerMode.lowLatency),
        ]),
    };
    return FlameAudioOutput._(config, music, voices, math.Random());
  }

  @override
  void play(SfxCue cue) {
    if (_muted) return;
    final files = _files[cue]!;
    final file = files[_random.nextInt(files.length)];
    final player = _voices[cue]!.next();
    unawaited(
      player
          .stop()
          .then(
            (_) => player.play(AssetSource(file), volume: _config.sfxVolume),
          )
          .catchError(_log),
    );
  }

  @override
  void startMusic() => _music.start();

  @override
  void setMuted(bool muted) {
    _muted = muted;
    _music.setMuted(muted);
  }

  @override
  void setActive(bool active) => _music.setActive(active);

  /// One failing player does not keep the others open.
  Future<void> dispose() async {
    await _music.dispose().catchError(_log);
    for (final ring in _voices.values) {
      await ring.dispose();
    }
  }

  static Future<AudioPlayer> _newPlayer(PlayerMode mode) async {
    final player = AudioPlayer()..audioCache = FlameAudio.audioCache;
    try {
      await player.setPlayerMode(mode);
      await player.setReleaseMode(ReleaseMode.stop);
    } on Object catch (e) {
      _log(e);
    }
    return player;
  }

  static void _log(Object error) => debugPrint('Audio failed: $error');
}

final class _VoiceRing {
  _VoiceRing(this._players);

  final List<AudioPlayer> _players;
  int _next = 0;

  AudioPlayer next() {
    final player = _players[_next];
    _next = (_next + 1) % _players.length;
    return player;
  }

  Future<void> dispose() async {
    for (final player in _players) {
      await player.dispose().catchError(FlameAudioOutput._log);
    }
  }
}

final class _AudioPlayerTrack implements TrackPlayer {
  _AudioPlayerTrack(this._player);

  final AudioPlayer _player;

  @override
  Stream<void> get onComplete => _player.onPlayerComplete;

  @override
  Future<void> play(String asset, {required double volume}) =>
      _player.play(AssetSource(asset), volume: volume);

  @override
  Future<void> setVolume(double volume) => _player.setVolume(volume);

  @override
  Future<void> pause() => _player.pause();

  @override
  Future<void> resume() => _player.resume();

  @override
  Future<void> dispose() => _player.dispose();
}
