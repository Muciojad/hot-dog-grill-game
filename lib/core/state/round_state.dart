import '../simulation/round_rules.dart';

/// Events driving [RoundState]. Timing (spawn, pack animation) belongs to
/// `RunSession` — the machine only moves between states.
sealed class RoundEvent {
  const RoundEvent();
}

/// The sausage landed on the grill.
final class SpawnCompleted extends RoundEvent {
  const SpawnCompleted();
}

/// `Push` within the golden window — `RoundRules` returned `RoundPacked`.
final class PackAccepted extends RoundEvent {
  const PackAccepted();
}

/// `RoundRules` returned `RoundFailed`.
final class RoundLost extends RoundEvent {
  const RoundLost(this.reason);

  final FailReason reason;

  @override
  String toString() => 'RoundLost($reason)';
}

/// The fly-into-bun animation finished.
final class PackAnimationCompleted extends RoundEvent {
  const PackAnimationCompleted();
}

/// State of one sausage: Spawning → Grilling → Packing → Spawning (next one)
/// or Grilling → [Failed] (terminal state).
///
/// A disallowed transition is a no-op: [on] returns `this` (the same instance).
/// `Push` and timers arrive asynchronously, so a late event can neither
/// crash the game nor double a pack.
sealed class RoundState {
  const RoundState();

  /// Whether tilt may move the sausage (landing and grilling only).
  bool get allowsRolling => switch (this) {
        Spawning() || Grilling() => true,
        Packing() || Failed() => false,
      };

  RoundState on(RoundEvent event) => switch (this) {
        Spawning() => switch (event) {
            SpawnCompleted() => const Grilling(),
            PackAccepted() || RoundLost() || PackAnimationCompleted() => this,
          },
        Grilling() => switch (event) {
            PackAccepted() => const Packing(),
            RoundLost(:final reason) => Failed(reason),
            SpawnCompleted() || PackAnimationCompleted() => this,
          },
        Packing() => switch (event) {
            PackAnimationCompleted() => const Spawning(),
            SpawnCompleted() || PackAccepted() || RoundLost() => this,
          },
        Failed() => switch (event) {
            SpawnCompleted() ||
            PackAccepted() ||
            RoundLost() ||
            PackAnimationCompleted() =>
              this,
          },
      };
}

final class Spawning extends RoundState {
  const Spawning();

  @override
  bool operator ==(Object other) => other is Spawning;

  @override
  int get hashCode => (Spawning).hashCode;

  @override
  String toString() => 'Spawning';
}

final class Grilling extends RoundState {
  const Grilling();

  @override
  bool operator ==(Object other) => other is Grilling;

  @override
  int get hashCode => (Grilling).hashCode;

  @override
  String toString() => 'Grilling';
}

final class Packing extends RoundState {
  const Packing();

  @override
  bool operator ==(Object other) => other is Packing;

  @override
  int get hashCode => (Packing).hashCode;

  @override
  String toString() => 'Packing';
}

/// Terminal state — every further event is ignored.
final class Failed extends RoundState {
  const Failed(this.reason);

  final FailReason reason;

  @override
  bool operator ==(Object other) => other is Failed && other.reason == reason;

  @override
  int get hashCode => reason.hashCode;

  @override
  String toString() => 'Failed($reason)';
}
