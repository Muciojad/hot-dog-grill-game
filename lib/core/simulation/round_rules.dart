import '../difficulty/round_params.dart';
import 'sausage_cook_model.dart';

/// Powód zakończenia runu porażką (§2.3, §2.4).
enum FailReason { burnt, undercooked, timeout }

/// Wynik rundy (jednej parówki). Wyniki inne niż [RoundOngoing] są końcowe.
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

/// Parówka zapakowana w złotym oknie.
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

/// Reguły jednej rundy: timer zamówienia, spalenie i ocena gestu `Push`.
///
/// Kolejność w klatce ustala wywołujący (`RunSession`): najpierw [push], potem
/// [tick] — remis „Push w klatce timeoutu” wygrywa gracz. W samym [tick]
/// spalenie ma pierwszeństwo przed timeoutem. Po wyniku końcowym kolejne
/// wywołania nic nie zmieniają i zwracają ten sam wynik.
final class RoundRules {
  RoundRules(this._params);

  final RoundParams _params;
  double _elapsedSec = 0;
  RoundOutcome _outcome = const RoundOngoing();

  RoundOutcome get outcome => _outcome;
  double get elapsedSec => _elapsedSec;

  /// Czas do końca zamówienia, nigdy ujemny (pasek czasu w UI).
  double get remainingSec {
    final remaining = _params.timeLimitSec - _elapsedSec;
    return remaining > 0 ? remaining : 0;
  }

  /// [dt] `>= 0`; [doneness] po wysmażeniu w tej klatce.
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

  /// Gest `Push`: pakuje w złotym oknie, poza nim kończy run porażką.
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
