part of 'game_config.dart';

/// Round transition durations timed by `RunSession` (§2.4): the sausage
/// landing on the grill and flying into the bun after a successful `Push`,
/// plus how long the run summary ignores retry (§2.6).
final class RoundConfig {
  const RoundConfig({
    required this.spawnDurationSec,
    required this.packAnimationSec,
    required this.retryLockSec,
    required this.failRevealSec,
  });

  factory RoundConfig._read(JsonSection s) => RoundConfig(
    spawnDurationSec: s.doubleWhere('spawnDurationSec', _positive, '> 0'),
    packAnimationSec: s.doubleWhere('packAnimationSec', _positive, '> 0'),
    retryLockSec: s.doubleWhere(
      'retryLockSec',
      (v) => v >= 0 && v < _retryLockLimitSec,
      'in [0, $_retryLockLimitSec)',
    ),
    failRevealSec: s.doubleWhere(
      'failRevealSec',
      (v) => v >= 0 && v <= _failRevealLimitSec,
      'in [0, $_failRevealLimitSec]',
    ),
  );

  // Retry must stay an instant restart (§2.6: under 0.3 s).
  static const double _retryLockLimitSec = 0.3;

  // A longer pause would make a failure feel like a hang.
  static const double _failRevealLimitSec = 3;

  final double spawnDurationSec;
  final double packAnimationSec;

  /// Push spam right after a failure must not skip the summary.
  final double retryLockSec;

  /// How long a failure plays out on the grill (burning, smoke) before the
  /// summary; `0` shows the summary at once.
  final double failRevealSec;
}
