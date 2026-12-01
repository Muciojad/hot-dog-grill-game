import 'dart:math' as math;

import '../../config/game_config.dart';
import 'controller_input_source.dart';
import 'imu_sample.dart';

/// Wykrywa Tilt i Push z kolejnych próbek IMU (§2.4).
///
/// Nazwa z prefiksem `Imu`, żeby nie kolidować z widgetem `GestureDetector`.
/// Czas płynie wyłącznie z `timestampMs` próbek. Cofnięty czas (reboot
/// urządzenia, zawinięcie uint32 po ~49 dniach) liczy się jako `dt` 0 —
/// tracimy jedną próbkę upływu czasu, potem liczenie idzie od nowej bazy.
///
/// Push to odchylenie modułu przyspieszenia od 1 g w obie strony; przy progu
/// ≥ 1 g spadek swobodny (moduł → 0) nie może go wyzwolić — reaguje tylko
/// wyraźne pchnięcie (zamierzone, D-018).
final class ImuGestureDetector {
  ImuGestureDetector(this._config);

  /// Moduł wektora przyspieszenia w spoczynku (grawitacja), w `g`.
  static const double _restMagnitudeG = 1;

  final InputConfig _config;

  int? _lastTimestampMs;
  double _tilt = 0;
  double _cooldownLeftMs = 0;

  /// Push możliwy dopiero po próbce poniżej progu — chroni przed fantomowym
  /// Pushem przy podłączaniu i przed wielokrotnym Pushem z jednego impulsu.
  bool _armed = false;

  /// Zapomina stan poprzedniej sesji (nowe połączenie, zmiana źródła):
  /// kolejna próbka inicjalizuje filtr, a Push wymaga ponownego uzbrojenia.
  void reset() {
    _lastTimestampMs = null;
    _tilt = 0;
    _cooldownLeftMs = 0;
    _armed = false;
  }

  /// Ramka dla [sample] albo `null`, gdy próbka ma wartości nieskończone/NaN
  /// (odrzucona, stan detektora bez zmian).
  ControllerFrame? process(ImuSample sample) {
    if (!sample.isFinite) return null;
    final isFirst = _lastTimestampMs == null;
    final dtMs = _advanceClock(sample.timestampMs);
    _tilt = _filterTilt(_targetTilt(sample.ax), dtMs, isFirst: isFirst);
    final push = _detectPush(sample, dtMs);
    return ControllerFrame(
      timestampMs: sample.timestampMs,
      seqNum: sample.seqNum,
      ax: sample.ax,
      ay: sample.ay,
      az: sample.az,
      gx: sample.gx,
      tiltX: _tilt,
      isPushTriggered: push,
    );
  }

  int _advanceClock(int timestampMs) {
    final last = _lastTimestampMs;
    _lastTimestampMs = timestampMs;
    if (last == null) return 0;
    return math.max(0, timestampMs - last);
  }

  double _targetTilt(double ax) {
    final raw = (ax / _config.tiltFullScaleG).clamp(-1.0, 1.0);
    final deadZone = _config.tiltDeadZone;
    final magnitude = raw.abs();
    if (magnitude <= deadZone) return 0;
    return raw.sign * (magnitude - deadZone) / (1 - deadZone);
  }

  double _filterTilt(double target, int dtMs, {required bool isFirst}) {
    final tau = _config.tiltFilterTimeConstantMs;
    if (isFirst || tau == 0) return target;
    final alpha = 1 - math.exp(-dtMs / tau);
    return _tilt + alpha * (target - _tilt);
  }

  bool _detectPush(ImuSample s, int dtMs) {
    _cooldownLeftMs = math.max(0, _cooldownLeftMs - dtMs);
    final magnitude = math.sqrt(s.ax * s.ax + s.ay * s.ay + s.az * s.az);
    final isImpulse =
        (magnitude - _restMagnitudeG).abs() > _config.pushThresholdG;
    if (!isImpulse) {
      _armed = true;
      return false;
    }
    final fires = _armed && _cooldownLeftMs == 0;
    // Impuls zaczęty w cooldownie też rozbraja — nie odpali po jego końcu.
    _armed = false;
    if (fires) _cooldownLeftMs = _config.pushCooldownMs.toDouble();
    return fires;
  }
}
