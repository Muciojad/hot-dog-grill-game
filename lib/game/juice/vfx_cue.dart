import '../../core/simulation/game_event.dart';
import '../../core/simulation/round_rules.dart';

/// One visual effect to play, decided from a [GameEvent] (D-006). Sizes and
/// timings come from `JuiceConfig` where the cue is played.
sealed class VfxCue {
  const VfxCue();
}

final class CameraShake extends VfxCue {
  const CameraShake();

  @override
  bool operator ==(Object other) => other is CameraShake;

  @override
  int get hashCode => (CameraShake).hashCode;

  @override
  String toString() => 'CameraShake';
}

/// Sparks over the Flare-Up zone at [normX] (`x ∈ [-1, 1]`).
final class FlareSparks extends VfxCue {
  const FlareSparks(this.normX);

  final double normX;

  @override
  bool operator ==(Object other) =>
      other is FlareSparks && other.normX == normX;

  @override
  int get hashCode => Object.hash(FlareSparks, normX);

  @override
  String toString() => 'FlareSparks(@$normX)';
}

/// Flash and sparks where grease under the sausage ignited, at [normX].
final class GreaseFlare extends VfxCue {
  const GreaseFlare(this.normX);

  final double normX;

  @override
  bool operator ==(Object other) =>
      other is GreaseFlare && other.normX == normX;

  @override
  int get hashCode => Object.hash(GreaseFlare, normX);

  @override
  String toString() => 'GreaseFlare(@$normX)';
}

final class Hitstop extends VfxCue {
  const Hitstop();

  @override
  bool operator ==(Object other) => other is Hitstop;

  @override
  int get hashCode => (Hitstop).hashCode;

  @override
  String toString() => 'Hitstop';
}

final class GoldenShimmer extends VfxCue {
  const GoldenShimmer({required this.on});

  final bool on;

  @override
  bool operator ==(Object other) => other is GoldenShimmer && other.on == on;

  @override
  int get hashCode => Object.hash(GoldenShimmer, on);

  @override
  String toString() => 'GoldenShimmer(${on ? 'on' : 'off'})';
}

/// Black smoke burst from the sausage (burnt failure).
final class SmokeBurst extends VfxCue {
  const SmokeBurst();

  @override
  bool operator ==(Object other) => other is SmokeBurst;

  @override
  int get hashCode => (SmokeBurst).hashCode;

  @override
  String toString() => 'SmokeBurst';
}

/// Small white steam puff from the sausage (undercooked failure).
final class SteamPuff extends VfxCue {
  const SteamPuff();

  @override
  bool operator ==(Object other) => other is SteamPuff;

  @override
  int get hashCode => (SteamPuff).hashCode;

  @override
  String toString() => 'SteamPuff';
}

/// Maps run events to cues, in event order. Effects that follow state
/// (steam, warning smoke, lean) are not events and live elsewhere; the pack
/// burst plays when the flight lands, not on [Packed].
abstract final class JuiceDirector {
  static List<VfxCue> cuesFor(Iterable<GameEvent> events) => [
    for (final event in events) ..._cuesOf(event),
  ];

  static List<VfxCue> _cuesOf(GameEvent event) => switch (event) {
    FlareTelegraphStarted() => const [],
    FlareActiveStarted(:final zoneCenter) => [
      FlareSparks(zoneCenter),
      const CameraShake(),
    ],
    GreaseIgnited(:final x) => [GreaseFlare(x), const CameraShake()],
    EnteredGoldenWindow() => const [GoldenShimmer(on: true)],
    LeftGoldenWindow() || SausageSpawned() => const [GoldenShimmer(on: false)],
    Packed() => const [GoldenShimmer(on: false), Hitstop()],
    RunFailed(:final reason) => [
      const GoldenShimmer(on: false),
      switch (reason) {
        FailReason.burnt => const SmokeBurst(),
        FailReason.undercooked => const SteamPuff(),
        FailReason.timeout => const CameraShake(),
      },
    ],
  };
}
