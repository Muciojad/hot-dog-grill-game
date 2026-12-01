import 'dart:collection';
import 'dart:math' as math;

import '../../config/game_config.dart';
import '../difficulty/round_params.dart';
import 'flare_cycle.dart';

export '../difficulty/round_params.dart'
    show FlareSchedule, FlaresDisabled, FlaresEnabled;
export 'flare_cycle.dart'
    show FlareActive, FlareIdle, FlarePhase, FlareTelegraph, FlareZonePhase;

/// Dyskretne 1D pole ciepła rusztu `x ∈ [-1, 1]` (§2.2): dryfujący szum
/// węgielków × mnożnik Flare-Upu, próbkowany w środkach `cellCount` komórek.
///
/// Deterministyczne — jedyne źródła zmienności to wstrzyknięty [math.Random]
/// (fazy fal szumu, położenie stref flare) i `dt` podawane do [tick].
final class HeatField {
  HeatField({required HeatConfig config, required math.Random random})
    : _config = config,
      _cells = List<double>.filled(config.cellCount, 0),
      _wavePhases = List<double>.generate(
        _waves.length,
        (_) => random.nextDouble() * 2 * math.pi,
        growable: false,
      ),
      _flare = FlareCycle(
        activeDurationSec: config.flareUpDurationSec,
        heatMultiplier: config.flareUpHeatMultiplier,
        zoneHalfWidth: config.flareUpZoneHalfWidthNorm,
        random: random,
      ) {
    _cellsView = UnmodifiableListView(_cells);
    _recompute();
  }

  /// Kształt szumu (stałe algorytmu, nie balansu): liczba falowa w `x`,
  /// prędkość względna (znak = kierunek dryfu), waga. Siłę i tempo
  /// dryfu ustawiają `noiseAmplitude` z configu i `noiseSpeed` rundy.
  static const _waves = <({double k, double omega, double weight})>[
    (k: 1.7, omega: 1.0, weight: 1.0),
    (k: 3.9, omega: -1.6, weight: 0.6),
    (k: 7.3, omega: 2.3, weight: 0.35),
  ];
  static final double _weightSum = _waves.fold(0, (s, w) => s + w.weight);

  final HeatConfig _config;
  final List<double> _cells;
  late final UnmodifiableListView<double> _cellsView;
  final List<double> _wavePhases;
  final FlareCycle _flare;

  double _noiseTime = 0;
  double _noiseSpeed = 0;

  /// Read-only widok ciepła komórek (od lewej) — dla renderu węgielków.
  List<double> get cells => _cellsView;

  FlarePhase get flarePhase => _flare.phase;

  /// Środek komórki [index] w `x ∈ [-1, 1]`.
  double cellCenterX(int index) => -1 + (index + 0.5) * 2 / _cells.length;

  /// Nowa runda: tempo dryfu i harmonogram flare; szum płynie dalej bez skoku.
  void startRound({required double noiseSpeed, required FlareSchedule flare}) {
    if (!(noiseSpeed >= 0) || noiseSpeed.isInfinite) {
      throw ArgumentError.value(noiseSpeed, 'noiseSpeed', 'must be >= 0');
    }
    _noiseSpeed = noiseSpeed;
    _flare.start(flare);
    _recompute();
  }

  void tick(double dt) {
    if (!(dt >= 0) || dt.isInfinite) {
      throw ArgumentError.value(dt, 'dt', 'must be finite and >= 0');
    }
    _noiseTime += _noiseSpeed * dt;
    _flare.tick(dt);
    _recompute();
  }

  /// Ciepło w [x] — liniowa interpolacja między środkami komórek; poza
  /// skrajnymi środkami (i poza rusztem) wartość skrajnej komórki.
  double heatAt(double x) {
    if (x.isNaN) throw ArgumentError.value(x, 'x', 'must not be NaN');
    final n = _cells.length;
    final u = (x.clamp(-1.0, 1.0) + 1) / 2 * n - 0.5;
    if (u <= 0) return _cells.first;
    if (u >= n - 1) return _cells.last;
    final i = u.floor();
    final f = u - i;
    return _cells[i] + (_cells[i + 1] - _cells[i]) * f;
  }

  /// Średnie ciepło pod parówką: lewy koniec, środek, prawy koniec (§2.2).
  double sampleSausage(double x, double halfWidth) =>
      (heatAt(x - halfWidth) + heatAt(x) + heatAt(x + halfWidth)) / 3;

  void _recompute() {
    for (var i = 0; i < _cells.length; i++) {
      final x = cellCenterX(i);
      _cells[i] = _noiseHeatAt(x) * _flare.heatMultiplierAt(x);
    }
  }

  double _noiseHeatAt(double x) {
    var sum = 0.0;
    for (var i = 0; i < _waves.length; i++) {
      final w = _waves[i];
      sum +=
          w.weight * math.sin(w.k * x + w.omega * _noiseTime + _wavePhases[i]);
    }
    final heat = _config.baseHeat + _config.noiseAmplitude * sum / _weightSum;
    return math.max(0, heat);
  }
}
