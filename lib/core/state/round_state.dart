import '../simulation/round_rules.dart';

/// Zdarzenia sterujące [RoundState]. Odmierzanie czasu (spawn, animacja
/// pakowania) należy do `RunSession` — maszyna tylko przechodzi między stanami.
sealed class RoundEvent {
  const RoundEvent();
}

/// Parówka wylądowała na ruszcie.
final class SpawnCompleted extends RoundEvent {
  const SpawnCompleted();
}

/// `Push` w złotym oknie — `RoundRules` zwróciło `RoundPacked`.
final class PackAccepted extends RoundEvent {
  const PackAccepted();
}

/// `RoundRules` zwróciło `RoundFailed`.
final class RoundLost extends RoundEvent {
  const RoundLost(this.reason);

  final FailReason reason;

  @override
  String toString() => 'RoundLost($reason)';
}

/// Koniec animacji przelotu do bułki.
final class PackAnimationCompleted extends RoundEvent {
  const PackAnimationCompleted();
}

/// Stan jednej parówki: Spawning → Grilling → Packing → Spawning (następna)
/// albo Grilling → [Failed] (stan końcowy).
///
/// Niedozwolone przejście to no-op: [on] zwraca `this` (ta sama instancja).
/// `Push` i timery przychodzą asynchronicznie, więc spóźnione zdarzenie nie
/// może ani wywrócić gry, ani podwoić pakowania.
sealed class RoundState {
  const RoundState();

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

/// Stan końcowy — każde kolejne zdarzenie jest ignorowane.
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
