/// Stopień wysmażenia parówki względem złotego okna rundy (§2.3).
enum CookGrade { raw, ideal, burnt }

/// Postęp wysmażania jednej parówki: `doneness += heat * baseCookRate * dt`
/// (§2.2). Ciepło podaje wywołujący (`HeatField.sampleSausage`), więc model
/// nie zna pola ciepła.
final class SausageCookModel {
  SausageCookModel({required double baseCookRate})
    : assert(baseCookRate > 0, 'baseCookRate must be > 0'),
      _baseCookRate = baseCookRate;

  final double _baseCookRate;
  double _doneness = 0;

  /// `1.0` = 100%; bez górnego limitu (spalona parówka może mieć `1.2+`).
  double get doneness => _doneness;

  /// [heat] `>= 0` (0 = wygaszona strefa), [dt] `>= 0` — pętla gry nigdy nie
  /// podaje ujemnych; asserty łapią błąd wywołującego w debugu.
  void cook(double heat, double dt) {
    assert(heat >= 0, 'heat must be >= 0, got $heat');
    assert(dt >= 0, 'dt must be >= 0, got $dt');
    _doneness += heat * _baseCookRate * dt;
  }

  /// Okno domknięte: `doneness == targetMin` i `== targetMax` to [CookGrade.ideal].
  CookGrade gradeFor(double targetMin, double targetMax) =>
      gradeOf(_doneness, targetMin, targetMax);

  /// Ocena dowolnej wartości — wspólna reguła dla modelu i `RoundRules`.
  static CookGrade gradeOf(
    double doneness,
    double targetMin,
    double targetMax,
  ) {
    if (doneness < targetMin) return CookGrade.raw;
    if (doneness > targetMax) return CookGrade.burnt;
    return CookGrade.ideal;
  }

  /// Nowa parówka zaczyna od surowej.
  void reset() => _doneness = 0;
}
