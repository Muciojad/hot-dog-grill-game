import '../simulation/round_rules.dart';

/// Intents and facts driving [AppState] (§2.6).
sealed class AppEvent {
  const AppEvent();
}

/// PLAY or `Push` in the start menu.
final class PlayRequested extends AppEvent {
  const PlayRequested();
}

/// Run ended in failure; [streak] = number of packed sausages.
final class RunEnded extends AppEvent {
  const RunEnded({required this.streak, required this.reason})
      : assert(streak >= 0, 'streak must be >= 0');

  final int streak;
  final FailReason reason;

  @override
  String toString() => 'RunEnded(streak: $streak, reason: $reason)';
}

/// Run failed, but the failure plays out on the grill before the summary.
final class FailRevealStarted extends AppEvent {
  const FailRevealStarted({required this.streak, required this.reason})
      : assert(streak >= 0, 'streak must be >= 0');

  final int streak;
  final FailReason reason;

  @override
  String toString() =>
      'FailRevealStarted(streak: $streak, reason: $reason)';
}

/// The failure reveal is over; the summary shows its result.
final class FailRevealFinished extends AppEvent {
  const FailRevealFinished();
}

/// TAP / PUSH TO RETRY on the summary screen.
final class RetryRequested extends AppEvent {
  const RetryRequested();
}

/// Screen flow: StartMenu → Playing → RunSummary → Playing (retry); a
/// failure may first play out in [RunEnding] (Playing → RunEnding →
/// RunSummary).
///
/// No way back to the menu (§2.6 only provides retry). A disallowed
/// transition is a no-op: [on] returns `this` (the same instance).
sealed class AppState {
  const AppState();

  AppState on(AppEvent event) => switch (this) {
        StartMenu() => switch (event) {
            PlayRequested() => const Playing(),
            RunEnded() ||
            FailRevealStarted() ||
            FailRevealFinished() ||
            RetryRequested() =>
              this,
          },
        Playing() => switch (event) {
            RunEnded(:final streak, :final reason) =>
              RunSummary(streak: streak, reason: reason),
            FailRevealStarted(:final streak, :final reason) =>
              RunEnding(streak: streak, reason: reason),
            PlayRequested() || FailRevealFinished() || RetryRequested() =>
              this,
          },
        RunEnding(:final streak, :final reason) => switch (event) {
            FailRevealFinished() => RunSummary(streak: streak, reason: reason),
            PlayRequested() ||
            RunEnded() ||
            FailRevealStarted() ||
            RetryRequested() =>
              this,
          },
        RunSummary() => switch (event) {
            RetryRequested() => const Playing(),
            PlayRequested() ||
            RunEnded() ||
            FailRevealStarted() ||
            FailRevealFinished() =>
              this,
          },
      };
}

final class StartMenu extends AppState {
  const StartMenu();

  @override
  bool operator ==(Object other) => other is StartMenu;

  @override
  int get hashCode => (StartMenu).hashCode;

  @override
  String toString() => 'StartMenu';
}

final class Playing extends AppState {
  const Playing();

  @override
  bool operator ==(Object other) => other is Playing;

  @override
  int get hashCode => (Playing).hashCode;

  @override
  String toString() => 'Playing';
}

/// The run is over, but the game keeps showing the failure (burning,
/// smoke) for `round.failRevealSec`; input no longer affects the run.
final class RunEnding extends AppState {
  const RunEnding({required this.streak, required this.reason});

  final int streak;
  final FailReason reason;

  @override
  bool operator ==(Object other) =>
      other is RunEnding && other.streak == streak && other.reason == reason;

  @override
  int get hashCode => Object.hash(RunEnding, streak, reason);

  @override
  String toString() => 'RunEnding(streak: $streak, reason: $reason)';
}

final class RunSummary extends AppState {
  const RunSummary({required this.streak, required this.reason});

  final int streak;
  final FailReason reason;

  @override
  bool operator ==(Object other) =>
      other is RunSummary && other.streak == streak && other.reason == reason;

  @override
  int get hashCode => Object.hash(streak, reason);

  @override
  String toString() => 'RunSummary(streak: $streak, reason: $reason)';
}
