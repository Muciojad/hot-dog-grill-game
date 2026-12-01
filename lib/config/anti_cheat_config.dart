part of 'game_config.dart';

/// Anti-Cheat thresholds — never hardcoded in verification logic.
///
/// Bounds reject values that would silently disable a safeguard
/// (tolerance 1.0) or reject every honest round. Exception:
/// `minHardwareGyroVariance = 0` intentionally disables the gyro check (D-010).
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

  /// Minimum round duration must be shorter than the round time limit at both
  /// ends of the difficulty scale — otherwise Anti-Cheat rejects every honest round.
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
