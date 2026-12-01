part of 'game_config.dart';

/// Czasy przejść rundy odmierzane przez `RunSession` (§2.4): lądowanie
/// parówki na ruszcie i przelot do bułki po udanym `Push`.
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
