import 'round_rules.dart';

/// Run domain event — the sole trigger for juice (VFX, shake, haptics,
/// LED, audio, HUD animations) per D-006. Emitted by `RunSession.tick`.
sealed class GameEvent {
  const GameEvent();
}

/// A new sausage starts landing on the grill; [round] is 1-based.
final class SausageSpawned extends GameEvent {
  const SausageSpawned(this.round);

  final int round;

  @override
  bool operator ==(Object other) =>
      other is SausageSpawned && other.round == round;

  @override
  int get hashCode => Object.hash(SausageSpawned, round);

  @override
  String toString() => 'SausageSpawned($round)';
}

/// Doneness entered the golden window `[targetMin, targetMax]`.
final class EnteredGoldenWindow extends GameEvent {
  const EnteredGoldenWindow();

  @override
  bool operator ==(Object other) => other is EnteredGoldenWindow;

  @override
  int get hashCode => (EnteredGoldenWindow).hashCode;

  @override
  String toString() => 'EnteredGoldenWindow';
}

/// Doneness exceeded `targetMax` (right before `RunFailed(burnt)`).
final class LeftGoldenWindow extends GameEvent {
  const LeftGoldenWindow();

  @override
  bool operator ==(Object other) => other is LeftGoldenWindow;

  @override
  int get hashCode => (LeftGoldenWindow).hashCode;

  @override
  String toString() => 'LeftGoldenWindow';
}

/// Flare-Up zone warning blink starts (`x ∈ [-1, 1]`).
final class FlareTelegraphStarted extends GameEvent {
  const FlareTelegraphStarted(this.zoneCenter);

  final double zoneCenter;

  @override
  bool operator ==(Object other) =>
      other is FlareTelegraphStarted && other.zoneCenter == zoneCenter;

  @override
  int get hashCode => Object.hash(FlareTelegraphStarted, zoneCenter);

  @override
  String toString() => 'FlareTelegraphStarted(@$zoneCenter)';
}

/// Flame burst in the Flare-Up zone.
final class FlareActiveStarted extends GameEvent {
  const FlareActiveStarted(this.zoneCenter);

  final double zoneCenter;

  @override
  bool operator ==(Object other) =>
      other is FlareActiveStarted && other.zoneCenter == zoneCenter;

  @override
  int get hashCode => Object.hash(FlareActiveStarted, zoneCenter);

  @override
  String toString() => 'FlareActiveStarted(@$zoneCenter)';
}

/// Grease under a standing sausage caught fire at [x] (`x ∈ [-1, 1]`, mean of
/// the cells that ignited this frame).
final class GreaseIgnited extends GameEvent {
  const GreaseIgnited(this.x);

  final double x;

  @override
  bool operator ==(Object other) => other is GreaseIgnited && other.x == x;

  @override
  int get hashCode => Object.hash(GreaseIgnited, x);

  @override
  String toString() => 'GreaseIgnited(@$x)';
}

/// Sausage packed; [streak] = counter after this pack.
final class Packed extends GameEvent {
  const Packed(this.streak);

  final int streak;

  @override
  bool operator ==(Object other) => other is Packed && other.streak == streak;

  @override
  int get hashCode => Object.hash(Packed, streak);

  @override
  String toString() => 'Packed($streak)';
}

/// Run ended in failure — the last event before `restart`.
final class RunFailed extends GameEvent {
  const RunFailed(this.reason);

  final FailReason reason;

  @override
  bool operator ==(Object other) =>
      other is RunFailed && other.reason == reason;

  @override
  int get hashCode => Object.hash(RunFailed, reason);

  @override
  String toString() => 'RunFailed($reason)';
}
