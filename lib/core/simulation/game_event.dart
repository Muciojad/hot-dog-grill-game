import 'round_rules.dart';

/// Zdarzenie domenowe runu — jedyny wyzwalacz juice (VFX, shake, haptyka,
/// LED, audio, animacje HUD) wg D-006. Emitowane przez `RunSession.tick`.
sealed class GameEvent {
  const GameEvent();
}

/// Nowa parówka zaczyna lądować na ruszcie; [round] liczony od 1.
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

/// Wysmażenie weszło w złote okno `[targetMin, targetMax]`.
final class EnteredGoldenWindow extends GameEvent {
  const EnteredGoldenWindow();

  @override
  bool operator ==(Object other) => other is EnteredGoldenWindow;

  @override
  int get hashCode => (EnteredGoldenWindow).hashCode;

  @override
  String toString() => 'EnteredGoldenWindow';
}

/// Wysmażenie przekroczyło `targetMax` (tuż przed `RunFailed(burnt)`).
final class LeftGoldenWindow extends GameEvent {
  const LeftGoldenWindow();

  @override
  bool operator ==(Object other) => other is LeftGoldenWindow;

  @override
  int get hashCode => (LeftGoldenWindow).hashCode;

  @override
  String toString() => 'LeftGoldenWindow';
}

/// Start ostrzegawczego mrugania strefy Flare-Upu (`x ∈ [-1, 1]`).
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

/// Buchnięcie płomienia w strefie Flare-Upu.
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

/// Parówka zapakowana; [streak] = licznik po tym pakowaniu.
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

/// Run zakończony porażką — ostatnie zdarzenie przed `restart`.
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
