/// Sausage doneness grade relative to the round's golden window (§2.3).
enum CookGrade { raw, ideal, burnt }

/// Cooking progress of one sausage: `doneness += heat * baseCookRate * dt`
/// (§2.2). The caller supplies heat (`HeatField.sampleSausage`), so the model
/// does not know about the heat field.
final class SausageCookModel {
  SausageCookModel({required double baseCookRate})
    : assert(baseCookRate > 0, 'baseCookRate must be > 0'),
      _baseCookRate = baseCookRate;

  final double _baseCookRate;
  double _doneness = 0;

  /// `1.0` = 100%; no upper bound (a burnt sausage may reach `1.2+`).
  double get doneness => _doneness;

  /// [heat] `>= 0` (0 = cold zone), [dt] `>= 0` — the game loop never passes
  /// negatives; asserts catch caller bugs in debug.
  void cook(double heat, double dt) {
    assert(heat >= 0, 'heat must be >= 0, got $heat');
    assert(dt >= 0, 'dt must be >= 0, got $dt');
    _doneness += heat * _baseCookRate * dt;
  }

  /// Closed window: `doneness == targetMin` and `== targetMax` are [CookGrade.ideal].
  CookGrade gradeFor(double targetMin, double targetMax) =>
      gradeOf(_doneness, targetMin, targetMax);

  /// Grades any value — the rule shared by the model and `RoundRules`.
  static CookGrade gradeOf(
    double doneness,
    double targetMin,
    double targetMax,
  ) {
    if (doneness < targetMin) return CookGrade.raw;
    if (doneness > targetMax) return CookGrade.burnt;
    return CookGrade.ideal;
  }

  /// A new sausage starts raw.
  void reset() => _doneness = 0;
}
