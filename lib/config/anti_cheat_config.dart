part of 'game_config.dart';

/// Progi Anti-Cheat — nigdy hardkodowane w logice weryfikacji.
///
/// Granice odrzucają wartości, które po cichu wyłączyłyby zabezpieczenie
/// (tolerancja 1.0) albo odrzucałyby każdą uczciwą rundę. Wyjątek:
/// `minHardwareGyroVariance = 0` celowo wyłącza kontrolę żyroskopu (D-010).
final class AntiCheatConfig {
  const AntiCheatConfig({
    required this.maxPushCadenceHz,
    required this.minRoundDurationMs,
    required this.cookIntegrityTolerance,
    required this.minHardwareGyroVariance,
  });

  factory AntiCheatConfig._read(JsonSection s) => AntiCheatConfig(
    maxPushCadenceHz: s.doubleWhere('maxPushCadenceHz', _positive, '> 0'),
    minRoundDurationMs: s.intWhere('minRoundDurationMs', _nonNegative, '>= 0'),
    cookIntegrityTolerance: s.doubleWhere(
      'cookIntegrityTolerance',
      (v) => v > 0 && v < 1,
      'in (0, 1)',
    ),
    minHardwareGyroVariance: s.doubleWhere(
      'minHardwareGyroVariance',
      _nonNegative,
      '>= 0',
    ),
  );

  final double maxPushCadenceHz;
  final int minRoundDurationMs;
  final double cookIntegrityTolerance;
  final double minHardwareGyroVariance;

  /// Minimalny czas rundy musi być krótszy niż limit czasu rundy na obu końcach
  /// skali trudności — inaczej Anti-Cheat odrzuciłby każdą uczciwą rundę.
  void _checkAgainst(DifficultyConfig difficulty, JsonSection s) {
    final limit = difficulty.roundTimeLimitRangeSec;
    final minSec = minRoundDurationMs / 1000;
    s.requireThat(
      minSec < limit.start && minSec < limit.end,
      'minRoundDurationMs',
      minRoundDurationMs,
      '< difficulty.roundTimeLimitRangeSec (in ms) at both ends',
    );
  }
}
