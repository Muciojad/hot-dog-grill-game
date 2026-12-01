part of 'game_config.dart';

/// Parametry detekcji gestów z surowego IMU (§2.4, §3). Przyspieszenia w `g`.
final class InputConfig {
  const InputConfig({
    required this.tiltFullScaleG,
    required this.tiltDeadZone,
    required this.tiltFilterTimeConstantMs,
    required this.pushThresholdG,
    required this.pushCooldownMs,
    required this.virtualTiltRampPerSec,
  });

  factory InputConfig._read(JsonSection s) => InputConfig(
    tiltFullScaleG: s.doubleWhere('tiltFullScaleG', _positive, '> 0'),
    tiltDeadZone: s.doubleWhere(
      'tiltDeadZone',
      (v) => v >= 0 && v < 1,
      'in [0, 1)',
    ),
    tiltFilterTimeConstantMs: s.intWhere(
      'tiltFilterTimeConstantMs',
      _nonNegative,
      '>= 0',
    ),
    pushThresholdG: s.doubleWhere('pushThresholdG', _positive, '> 0'),
    pushCooldownMs: s.intWhere('pushCooldownMs', _nonNegative, '>= 0'),
    virtualTiltRampPerSec: s.doubleWhere(
      'virtualTiltRampPerSec',
      _positive,
      '> 0',
    ),
  );

  /// Przechył (składowa `ax`), przy którym tilt osiąga ±1.
  final double tiltFullScaleG;

  /// Część skali wokół zera, w której tilt = 0 (wyjście przeskalowane do ±1).
  final double tiltDeadZone;

  /// Stała czasowa filtra dolnoprzepustowego tiltu; 0 = bez filtra.
  final int tiltFilterTimeConstantMs;

  /// Odchylenie `|‖a‖ − 1 g|`, którego przekroczenie (ściśle) jest impulsem Push.
  final double pushThresholdG;

  /// Czas po Pushu, w którym kolejne impulsy są ignorowane.
  final int pushCooldownMs;

  /// Tempo (jednostki tiltu na sekundę), z jakim wirtualny kontroler
  /// (klawiatura/dotyk) zbliża tilt do celu — także przy powrocie do 0.
  final double virtualTiltRampPerSec;

  /// Cooldown krótszy niż minimalny odstęp z Anti-Cheat pozwoliłby uczciwemu
  /// graczowi przekroczyć `maxPushCadenceHz` i zostać oflagowanym.
  void _checkAgainst(AntiCheatConfig antiCheat, JsonSection s) {
    s.requireThat(
      pushCooldownMs >= 1000 / antiCheat.maxPushCadenceHz,
      'pushCooldownMs',
      pushCooldownMs,
      '>= 1000 / antiCheat.maxPushCadenceHz',
    );
  }
}
