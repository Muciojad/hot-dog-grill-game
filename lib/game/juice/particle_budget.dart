import 'dart:math' as math;

/// Caps live particles and emitters (`JuiceConfig.maxParticles` /
/// `maxEmitters`) — Flame has no particle pools, so emissions are trimmed
/// instead to keep mobile Web frame times stable.
final class ParticleBudget {
  ParticleBudget({required this.maxParticles, required this.maxEmitters})
    : assert(maxParticles > 0 && maxEmitters > 0);

  final int maxParticles;
  final int maxEmitters;
  int _particles = 0;
  int _emitters = 0;

  int get liveParticles => _particles;
  int get liveEmitters => _emitters;

  /// Grants up to [requested] particles for one new emitter; `0` means
  /// nothing may be emitted and no emitter slot was taken. With a [share]
  /// below 1 the grant stops once that part of either limit is in use, so
  /// continuous trails leave room for one-off bursts.
  int reserve(int requested, {double share = 1}) {
    final s = share.clamp(0.0, 1.0);
    if (s == 0) return 0;
    // Any positive share keeps at least one slot, even with tiny limits.
    final particleCap = math.max(1, (maxParticles * s).floor());
    final emitterCap = math.max(1, (maxEmitters * s).floor());
    if (requested <= 0 || _emitters >= emitterCap) return 0;
    final granted = math.min(
      requested,
      math.max(0, particleCap - _particles),
    );
    if (granted == 0) return 0;
    _particles += granted;
    _emitters++;
    return granted;
  }

  /// Returns what one emitter got from [reserve] once it has finished.
  void release(int granted) {
    if (granted <= 0) return;
    _particles = (_particles - granted).clamp(0, maxParticles);
    _emitters = (_emitters - 1).clamp(0, maxEmitters);
  }
}
