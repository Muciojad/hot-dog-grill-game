part of 'game_config.dart';

/// Music and SFX tuning (R-025, D-038). Feel only — no game rules depend on it.
final class AudioConfig {
  const AudioConfig({
    required this.musicVolume,
    required this.sfxVolume,
    required this.maxVoicesPerCue,
    required this.fireMinGapSec,
    required this.dripsPerSecAtBaseHeat,
    required this.maxDripsPerSec,
  });

  factory AudioConfig._read(JsonSection s) {
    final config = AudioConfig(
      musicVolume: s.doubleWhere('musicVolume', _unit, 'in [0, 1]'),
      sfxVolume: s.doubleWhere('sfxVolume', _unit, 'in [0, 1]'),
      maxVoicesPerCue: s.intWhere('maxVoicesPerCue', _positive, '>= 1'),
      fireMinGapSec: s.doubleWhere('fireMinGapSec', _nonNegative, '>= 0'),
      dripsPerSecAtBaseHeat: s.doubleWhere(
        'dripsPerSecAtBaseHeat',
        _positive,
        '> 0',
      ),
      maxDripsPerSec: s.doubleWhere('maxDripsPerSec', _positive, '> 0'),
    );
    s.requireThat(
      config.maxDripsPerSec >= config.dripsPerSecAtBaseHeat,
      'maxDripsPerSec',
      config.maxDripsPerSec,
      '>= dripsPerSecAtBaseHeat',
    );
    return config;
  }

  final double musicVolume;
  final double sfxVolume;

  /// Same sound playing at once; one more takes over the oldest voice.
  final int maxVoicesPerCue;

  /// Shortest gap between two fire bursts (Flare-Up, grease ignition).
  final double fireMinGapSec;

  /// Grease drip sounds per second at `heat.baseHeat`, scaling with the heat
  /// under the sausage up to [maxDripsPerSec].
  final double dripsPerSecAtBaseHeat;
  final double maxDripsPerSec;
}
