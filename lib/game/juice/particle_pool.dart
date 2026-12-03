import 'dart:math' as math;
import 'dart:typed_data';

/// How a pooled particle is drawn.
enum ParticleKind { puff, flame, flash, spark }

/// Every live VFX particle in flat typed arrays, capped at `maxParticles`
/// (R-037): spawning and ageing allocate nothing, and a full pool drops new
/// particles. Positions follow from launch data and age: linear when `drag`
/// is `0`, otherwise the exponential slow-down of `SparkMotion`.
final class ParticlePool {
  ParticlePool(this.capacity)
    : assert(capacity > 0),
      kind = Uint8List(capacity),
      layer = Uint8List(capacity),
      style = Uint32List(capacity),
      originX = Float32List(capacity),
      originY = Float32List(capacity),
      vx = Float32List(capacity),
      vy = Float32List(capacity),
      drag = Float32List(capacity),
      age = Float32List(capacity),
      life = Float32List(capacity),
      size = Float32List(capacity),
      seed = Float32List(capacity);

  final int capacity;
  final Uint8List kind;
  final Uint8List layer;

  /// Colour (ARGB) or palette id, read by the renderer per [kind].
  final Uint32List style;
  final Float32List originX;
  final Float32List originY;
  final Float32List vx;
  final Float32List vy;
  final Float32List drag;
  final Float32List age;
  final Float32List life;
  final Float32List size;

  /// Random `[0, 1)` per particle for flicker and spin.
  final Float32List seed;
  int _length = 0;

  /// Live particles occupy indices `[0, length)`.
  int get length => _length;

  /// Whether one more particle fits; with a [share] below 1 only that part
  /// of the pool may be in use, so continuous trails leave room for bursts.
  bool hasRoom({double share = 1}) {
    if (!(share > 0)) return false;
    final s = math.min(share, 1.0);
    // Any positive share keeps at least one slot, even with a tiny pool.
    return _length < math.max(1, (capacity * s).floor());
  }

  /// Adds a particle; returns `false` (nothing added) when there is no
  /// room for [share] or [lifeSec] is not positive.
  bool spawn({
    required ParticleKind kind,
    required double x,
    required double y,
    required double vx,
    required double vy,
    required double lifeSec,
    required double size,
    int layer = 0,
    int style = 0,
    double drag = 0,
    double seed = 0,
    double share = 1,
  }) {
    if (!(lifeSec > 0) || !hasRoom(share: share)) return false;
    final i = _length++;
    this.kind[i] = kind.index;
    this.layer[i] = layer;
    this.style[i] = style;
    originX[i] = x;
    originY[i] = y;
    this.vx[i] = vx;
    this.vy[i] = vy;
    this.drag[i] = drag;
    age[i] = 0;
    life[i] = lifeSec;
    this.size[i] = size;
    this.seed[i] = seed;
    return true;
  }

  /// Ages every particle by [dt] and drops the expired ones.
  void step(double dt) {
    if (!(dt > 0)) return;
    var i = 0;
    while (i < _length) {
      age[i] += dt;
      if (age[i] >= life[i]) {
        _moveLastTo(i);
      } else {
        i++;
      }
    }
  }

  void clear() => _length = 0;

  ParticleKind kindAt(int i) => ParticleKind.values[kind[i]];

  /// Life progress `[0, 1)`.
  double progress(int i) => age[i] / life[i];

  double xAt(int i) => originX[i] + vx[i] * travel(i, age[i]);
  double yAt(int i) => originY[i] + vy[i] * travel(i, age[i]);

  /// Distance factor after [t] seconds: `t`, or `(1 − e^(−drag·t)) / drag`.
  double travel(int i, double t) {
    final d = drag[i];
    return d == 0 ? t : (1 - math.exp(-d * t)) / d;
  }

  void _moveLastTo(int i) {
    final last = --_length;
    if (i == last) return;
    kind[i] = kind[last];
    layer[i] = layer[last];
    style[i] = style[last];
    originX[i] = originX[last];
    originY[i] = originY[last];
    vx[i] = vx[last];
    vy[i] = vy[last];
    drag[i] = drag[last];
    age[i] = age[last];
    life[i] = life[last];
    size[i] = size[last];
    seed[i] = seed[last];
  }
}
