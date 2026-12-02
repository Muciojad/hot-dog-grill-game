part of 'game_config.dart';

/// Controller LED, phone haptics and HUD/summary animation tuning (§2.6, §3).
/// Look and feel only — no game rules depend on it.
final class FeedbackConfig {
  const FeedbackConfig({
    required this.dangerHeatRatio,
    required this.dangerTimeLeftSec,
    required this.windowPulseHz,
    required this.dangerPulseHz,
    required this.summaryIntroSec,
  });

  factory FeedbackConfig._read(JsonSection s) => FeedbackConfig(
    dangerHeatRatio: s.doubleWhere('dangerHeatRatio', _positive, '> 0'),
    dangerTimeLeftSec: s.doubleWhere('dangerTimeLeftSec', _nonNegative, '>= 0'),
    windowPulseHz: s.doubleWhere('windowPulseHz', _positive, '> 0'),
    dangerPulseHz: s.doubleWhere('dangerPulseHz', _positive, '> 0'),
    summaryIntroSec: s.doubleWhere('summaryIntroSec', _nonNegative, '>= 0'),
  );

  /// Heat under the sausage, as a multiple of `heat.baseHeat`, that counts
  /// as danger (burning grease, Flare-Up).
  final double dangerHeatRatio;

  /// Order time left at or below which the round counts as danger.
  final double dangerTimeLeftSec;

  final double windowPulseHz;
  final double dangerPulseHz;

  /// Summary entrance animation length; retry never waits for it, only for
  /// `round.retryLockSec`.
  final double summaryIntroSec;
}
