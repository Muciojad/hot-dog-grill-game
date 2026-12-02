import 'dart:async';

/// One streaming music player, as [MusicPlaylist] needs it.
abstract interface class TrackPlayer {
  /// Fires when the current track ends by itself.
  Stream<void> get onComplete;

  Future<void> play(String asset, {required double volume});
  Future<void> setVolume(double volume);
  Future<void> pause();
  Future<void> resume();
  Future<void> dispose();
}

/// Plays [tracks] one after another in an endless loop. Mute only drops the
/// volume, so unmuting continues where the music is.
final class MusicPlaylist {
  MusicPlaylist({
    required this._player,
    required List<String> tracks,
    required this._volume,
    this._onError,
  }) : _tracks = List.unmodifiable(tracks) {
    if (tracks.isEmpty) throw ArgumentError.value(tracks, 'tracks', 'empty');
  }

  final TrackPlayer _player;
  final List<String> _tracks;
  final double _volume;
  final void Function(Object error)? _onError;
  StreamSubscription<void>? _completions;
  int _index = 0;
  bool _muted = false;
  bool _active = true;
  bool _disposed = false;
  bool _playFailed = false;

  bool get _started => _completions != null;
  double get _currentVolume => _muted ? 0 : _volume;

  /// Later calls do nothing, unless the last play failed (e.g. the browser
  /// refused it before a real user activation) — then they retry it.
  void start() {
    if (_disposed) return;
    if (_started) {
      if (_playFailed) _playCurrent();
      return;
    }
    _completions = _player.onComplete.listen((_) => _next());
    _playCurrent();
  }

  void setMuted(bool muted) {
    if (_muted == muted) return;
    _muted = muted;
    if (_started && !_disposed) _guard(_player.setVolume(_currentVolume));
  }

  /// Pauses in the background and resumes the same track on return.
  void setActive(bool active) {
    if (_active == active) return;
    _active = active;
    if (!_started || _disposed) return;
    _guard(active ? _player.resume() : _player.pause());
  }

  Future<void> dispose() async {
    if (_disposed) return;
    _disposed = true;
    await _completions?.cancel();
    await _player.dispose();
  }

  void _next() {
    if (_disposed) return;
    _index = (_index + 1) % _tracks.length;
    _playCurrent();
  }

  void _playCurrent() {
    _playFailed = false;
    unawaited(
      _player.play(_tracks[_index], volume: _currentVolume).catchError((
        Object e,
      ) {
        _playFailed = true;
        _onError?.call(e);
      }),
    );
  }

  void _guard(Future<void> call) {
    unawaited(call.catchError((Object e) => _onError?.call(e)));
  }
}
