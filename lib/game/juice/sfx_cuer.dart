import '../../config/game_config.dart';
import '../../core/audio/sfx_port.dart';
import '../../core/simulation/game_event.dart';
import 'emission_accumulator.dart';

/// Turns each run tick into sound effects: event cues (fire bursts spaced by
/// `audio.fireMinGapSec`) and grease drips at a rate that follows the heat
/// under a grilling sausage.
final class SfxCuer {
  SfxCuer({
    required this._port,
    required this._audio,
    required this._baseHeat,
  });

  final SfxPort _port;
  final AudioConfig _audio;
  final double _baseHeat;
  final EmissionAccumulator _drips = EmissionAccumulator();
  double _clockSec = 0;
  double? _lastFireSec;

  void onTick({
    required double dt,
    required List<GameEvent> events,
    required double heat,
    required bool grilling,
  }) {
    if (dt > 0 && dt.isFinite) _clockSec += dt;
    for (final cue in SfxDirector.cuesFor(events)) {
      if (cue == SfxCue.fireBurst && !_fireReady()) continue;
      _port.play(cue);
    }
    final drips = _drips.take(grilling ? _dripRate(heat) : 0, dt);
    // Several drips in one frame would only stack the same sound.
    if (drips > 0) _port.play(SfxCue.greaseDrip);
  }

  /// The packed sausage reached the counter.
  void packLanded() => _port.play(SfxCue.packDing);

  bool _fireReady() {
    final last = _lastFireSec;
    if (last != null && _clockSec - last < _audio.fireMinGapSec) return false;
    _lastFireSec = _clockSec;
    return true;
  }

  double _dripRate(double heat) {
    if (!(heat > 0) || !heat.isFinite) return 0;
    final rate = _audio.dripsPerSecAtBaseHeat * heat / _baseHeat;
    return rate < _audio.maxDripsPerSec ? rate : _audio.maxDripsPerSec;
  }
}
