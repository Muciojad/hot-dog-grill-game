part of 'game_config.dart';

/// Round transition durations timed by `RunSession` (§2.4): the sausage
/// landing on the grill and flying into the bun after a successful `Push`.
final class RoundConfig {
  const RoundConfig({
    required this.spawnDurationSec,
    required this.packAnimationSec,
  });

  factory RoundConfig._read(JsonSection s) => RoundConfig(
    spawnDurationSec: s.doubleWhere('spawnDurationSec', _positive, '> 0'),
    packAnimationSec: s.doubleWhere('packAnimationSec', _positive, '> 0'),
  );

  final double spawnDurationSec;
  final double packAnimationSec;
}
