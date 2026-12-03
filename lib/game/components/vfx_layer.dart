import 'dart:async';
import 'dart:math' as math;
import 'dart:typed_data';
import 'dart:ui';

import 'package:flame/components.dart';

import '../../config/game_config.dart';
import '../juice/particle_pool.dart';
import 'spark_particles.dart';
import 'vfx_particles.dart';
import 'vfx_sprites.dart';

/// Draws one layer of the [ParticlePool] in three batched calls (R-037):
/// puffs, then flames and flashes, then spark streaks. Buffers are sized to
/// the pool once, so a frame allocates only the spark `Vertices`.
final class VfxLayer extends Component {
  VfxLayer({
    required this._pool,
    required this._layer,
    required this._juice,
    required this._puff,
    required this._glow,
    super.priority,
  }) : _puffBatch = _AtlasBatch(_pool.capacity + 1),
       _glowBatch = _AtlasBatch(_pool.capacity + 2),
       _sparkXy = Float32List((_pool.capacity + 1) * _sparkVertices * 2),
       _sparkColors = Int32List((_pool.capacity + 1) * _sparkVertices),
       _puffRect = [0, 0, _puff.width.toDouble(), _puff.height.toDouble()];

  /// Two quads (glow, core) of two triangles each.
  static const int _sparkVertices = 12;

  /// Outer glow is this many times wider than the core.
  static const double _glowWidth = 3.2;

  static const Color _warmUpColor = Color(0x01FFFFFF);

  final ParticlePool _pool;
  final int _layer;
  final JuiceConfig _juice;
  final Image _puff;
  final List<double> _puffRect;
  final VfxSprites _glow;
  final _AtlasBatch _puffBatch;
  final _AtlasBatch _glowBatch;
  final Float32List _sparkXy;
  final Int32List _sparkColors;
  int _sparkCount = 0;
  int _warmUpLeft = 0;
  Completer<void>? _warmedUp;
  final Paint _normal = Paint();
  final Paint _additive = Paint()..blendMode = BlendMode.plus;

  /// Draws one barely visible sprite of every kind for the next [frames]
  /// rendered frames, so the browser compiles the draw pipelines and
  /// optimises this code behind the loading screen instead of stuttering at
  /// the first fire of a run; completes after the last of them.
  Future<void> warmUp(int frames) {
    _warmedUp?.complete();
    final done = _warmedUp = Completer<void>();
    _warmUpLeft = frames;
    if (frames <= 0) _finishWarmUp();
    return done.future;
  }

  void _finishWarmUp() {
    _warmedUp?.complete();
    _warmedUp = null;
  }

  @override
  void render(Canvas canvas) {
    _puffBatch.clear();
    _glowBatch.clear();
    _sparkCount = 0;
    for (var i = 0; i < _pool.length; i++) {
      if (_pool.layer[i] != _layer) continue;
      switch (_pool.kindAt(i)) {
        case ParticleKind.puff:
          _addPuff(i);
        case ParticleKind.flame:
          _addFlame(i);
        case ParticleKind.flash:
          _addFlash(i);
        case ParticleKind.spark:
          _addSpark(i);
      }
    }
    final warming = _warmUpLeft > 0;
    if (warming) _addWarmUp();
    _puffBatch.draw(canvas, _puff, _normal);
    _glowBatch.draw(canvas, _glow.image, _additive);
    _drawSparks(canvas);
    if (warming && --_warmUpLeft == 0) _finishWarmUp();
  }

  @override
  void onRemove() {
    _warmUpLeft = 0;
    _finishWarmUp();
    super.onRemove();
  }

  /// Buffers have one spare slot per kind for these.
  void _addWarmUp() {
    _puffBatch.add(
      x: 0,
      y: 0,
      scale: 1 / _puff.width,
      rect: _puffRect,
      color: _warmUpColor,
    );
    for (final rect in [VfxSprites.flameRect, VfxSprites.flashRect]) {
      _glowBatch.add(
        x: 0,
        y: 0,
        scale: 1 / VfxSprites.cell,
        rect: rect,
        color: _warmUpColor,
      );
    }
    final v = _sparkCount * _sparkVertices;
    _writeQuad(v, 0, 0, 0.1, 0, 1, 0, 0.1);
    _writeQuad(v + 6, 0, 0, 0.1, 0, 1, 0, 0.05);
    _sparkColors.fillRange(v, v + 12, _warmUpColor.toARGB32());
    _sparkCount++;
  }

  void _addPuff(int i) {
    final t = _pool.progress(i);
    final size =
        VfxLook.puffStartSize +
        (VfxLook.puffEndSize - VfxLook.puffStartSize) * t;
    final tint = Color(_pool.style[i]);
    _puffBatch.add(
      x: _pool.xAt(i),
      y: _pool.yAt(i),
      scale: size / _puff.width,
      angle: _pool.seed[i] * math.pi + t,
      rect: _puffRect,
      color: tint.withValues(alpha: tint.a * (1 - t)),
    );
  }

  void _addFlame(int i) {
    final t = _pool.progress(i);
    final radius = _pool.size[i] / 2 * (1 - 0.7 * t);
    final flicker = _pool.seed[i] * 2 * math.pi;
    final alpha = (1 - t) * (0.75 + 0.25 * math.sin(flicker + t * 20));
    _glowBatch.add(
      x: _pool.xAt(i),
      y: _pool.yAt(i),
      scale: radius / VfxSprites.flameRadiusPx,
      rect: VfxSprites.flameRect,
      color: _white(alpha),
    );
  }

  void _addFlash(int i) {
    final t = _pool.progress(i);
    _glowBatch.add(
      x: _pool.xAt(i),
      y: _pool.yAt(i),
      scale: _pool.size[i] / 2 * (0.6 + 0.6 * t) / VfxSprites.flashRadiusPx,
      rect: VfxSprites.flashRect,
      color: _white(0.9 * (1 - t)),
    );
  }

  void _addSpark(int i) {
    final t = _pool.progress(i);
    final sec = _pool.age[i];
    final head = _pool.travel(i, sec);
    final tail = _pool.travel(i, math.max(0, sec - _juice.sparkStreakSec));
    final vx = _pool.vx[i];
    final vy = _pool.vy[i];
    final x = _pool.originX[i];
    final y = _pool.originY[i];
    final tone = SparkTone.values[_pool.style[i]];
    final fade = 1 - t * t;
    final width = _pool.size[i] * (1 - 0.6 * t);
    final x0 = x + vx * tail;
    final y0 = y + vy * tail;
    final x1 = x + vx * head;
    final y1 = y + vy * head;
    // Streak direction; a spark that has not moved yet points right.
    var dx = x1 - x0;
    var dy = y1 - y0;
    final length = math.sqrt(dx * dx + dy * dy);
    if (length > 1e-6) {
      dx /= length;
      dy /= length;
    } else {
      (dx, dy) = (1, 0);
    }
    final v = _sparkCount * _sparkVertices;
    final glow = Color.lerp(tone.hot, tone.cool, t)!;
    final core = Color.lerp(tone.core, tone.hot, t)!;
    _writeQuad(v, x0, y0, x1, y1, dx, dy, width * _glowWidth);
    _sparkColors.fillRange(v, v + 6, _argb(glow, 0.45 * fade));
    _writeQuad(v + 6, x0, y0, x1, y1, dx, dy, width);
    _sparkColors.fillRange(v + 6, v + 12, _argb(core, fade));
    _sparkCount++;
  }

  /// Six vertices from vertex [v]: the segment as two triangles of [width],
  /// its ends pushed out by half the width in place of round caps.
  void _writeQuad(
    int v,
    double x0,
    double y0,
    double x1,
    double y1,
    double dx,
    double dy,
    double width,
  ) {
    final h = width / 2;
    final ax = x0 - dx * h;
    final ay = y0 - dy * h;
    final bx = x1 + dx * h;
    final by = y1 + dy * h;
    final nx = -dy * h;
    final ny = dx * h;
    final o = v * 2;
    _sparkXy
      ..[o] = ax + nx
      ..[o + 1] = ay + ny
      ..[o + 2] = bx + nx
      ..[o + 3] = by + ny
      ..[o + 4] = bx - nx
      ..[o + 5] = by - ny
      ..[o + 6] = ax + nx
      ..[o + 7] = ay + ny
      ..[o + 8] = bx - nx
      ..[o + 9] = by - ny
      ..[o + 10] = ax - nx
      ..[o + 11] = ay - ny;
  }

  static int _argb(Color c, double alpha) =>
      c.withValues(alpha: alpha.clamp(0, 1)).toARGB32();

  void _drawSparks(Canvas canvas) {
    if (_sparkCount == 0) return;
    final n = _sparkCount * _sparkVertices;
    final vertices = Vertices.raw(
      VertexMode.triangles,
      Float32List.sublistView(_sparkXy, 0, n * 2),
      colors: Int32List.sublistView(_sparkColors, 0, n),
    );
    canvas.drawVertices(vertices, BlendMode.modulate, _additive);
    vertices.dispose();
  }

  static Color _white(double alpha) =>
      Color.from(alpha: alpha.clamp(0, 1), red: 1, green: 1, blue: 1);
}

/// Preallocated `drawRawAtlas` buffers for up to `capacity` sprites drawn
/// centred, rotated and uniformly scaled.
final class _AtlasBatch {
  _AtlasBatch(int capacity)
    : _transforms = Float32List(capacity * 4),
      _rects = Float32List(capacity * 4),
      _colors = Int32List(capacity);

  final Float32List _transforms;
  final Float32List _rects;
  final Int32List _colors;
  int _count = 0;

  void clear() => _count = 0;

  void add({
    required double x,
    required double y,
    required double scale,
    required List<double> rect,
    required Color color,
    double angle = 0,
  }) {
    final scos = math.cos(angle) * scale;
    final ssin = math.sin(angle) * scale;
    final ax = (rect[2] - rect[0]) / 2;
    final ay = (rect[3] - rect[1]) / 2;
    final o = _count * 4;
    _transforms
      ..[o] = scos
      ..[o + 1] = ssin
      ..[o + 2] = x - scos * ax + ssin * ay
      ..[o + 3] = y - ssin * ax - scos * ay;
    _rects.setAll(o, rect);
    _colors[_count++] = color.toARGB32();
  }

  void draw(Canvas canvas, Image image, Paint paint) {
    if (_count == 0) return;
    canvas.drawRawAtlas(
      image,
      Float32List.sublistView(_transforms, 0, _count * 4),
      Float32List.sublistView(_rects, 0, _count * 4),
      Int32List.sublistView(_colors, 0, _count),
      BlendMode.modulate,
      null,
      paint,
    );
  }
}
