import '../difficulty/round_params.dart';
import 'sausage_cook_model.dart';

/// Reason a run ended in failure (§2.3, §2.4).
enum FailReason { burnt, undercooked, timeout }

/// Outcome of a round (one sausage). Outcomes other than [RoundOngoing] are final.
sealed class RoundOutcome {
  const RoundOutcome();
}

final class RoundOngoing extends RoundOutcome {
  const RoundOngoing();

  @override
  bool operator ==(Object other) => other is RoundOngoing;

  @override
  int get hashCode => (RoundOngoing).hashCode;

  @override
  String toString() => 'RoundOngoing';
}

/// Sausage packed within the golden window.
final class RoundPacked extends RoundOutcome {
  const RoundPacked();

  @override
  bool operator ==(Object other) => other is RoundPacked;

  @override
  int get hashCode => (RoundPacked).hashCode;

  @override
  String toString() => 'RoundPacked';
}

final class RoundFailed extends RoundOutcome {
  const RoundFailed(this.reason);

  final FailReason reason;

  @override
  bool operator ==(Object other) =>
      other is RoundFailed && other.reason == reason;

  @override
  int get hashCode => reason.hashCode;

  @override
  String toString() => 'RoundFailed($reason)';
}

/// Rules of a single round: order timer, burning, and grading the `Push` gesture.
///
/// The caller (`RunSession`) sets the per-frame order: [push] first, then
/// [tick] — a "Push in the timeout frame" tie goes to the player. Within [tick]
/// burning takes precedence over timeout. After a final outcome further calls
/// change nothing and return the same outcome.
final class RoundRules {
  RoundRules(this._params);

  final RoundParams _params;
  double _elapsedSec = 0;
  RoundOutcome _outcome = const RoundOngoing();

  RoundOutcome get outcome => _outcome;
  double get elapsedSec => _elapsedSec;

  /// Time left on the order, never negative (UI time bar).
  double get remainingSec {
    final remaining = _params.timeLimitSec - _elapsedSec;
    return remaining > 0 ? remaining : 0;
  }

  /// [dt] `>= 0`; [doneness] after cooking in this frame.
  RoundOutcome tick(double dt, double doneness) {
    assert(dt >= 0, 'dt must be >= 0, got $dt');
    if (_outcome is! RoundOngoing) return _outcome;
    _elapsedSec += dt;
    if (_gradeOf(doneness) == CookGrade.burnt) {
      return _outcome = const RoundFailed(FailReason.burnt);
    }
    if (_elapsedSec >= _params.timeLimitSec) {
      return _outcome = const RoundFailed(FailReason.timeout);
    }
    return _outcome;
  }

  /// `Push` gesture: packs inside the golden window, otherwise fails the run.
  RoundOutcome push(double doneness) {
    if (_outcome is! RoundOngoing) return _outcome;
    return _outcome = switch (_gradeOf(doneness)) {
      CookGrade.raw => const RoundFailed(FailReason.undercooked),
      CookGrade.ideal => const RoundPacked(),
      CookGrade.burnt => const RoundFailed(FailReason.burnt),
    };
  }

  CookGrade _gradeOf(double doneness) =>
      SausageCookModel.gradeOf(doneness, _params.targetMin, _params.targetMax);
}
