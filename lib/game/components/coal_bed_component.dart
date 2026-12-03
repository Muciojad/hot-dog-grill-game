import 'dart:async';
import 'dart:typed_data';
import 'dart:ui';

import 'package:flame/components.dart';
import 'package:flutter/foundation.dart' show debugPrint;

import '../../config/game_config.dart';
import '../../core/simulation/run_session.dart';
import '../coal_bed_uniforms.dart';
import '../coal_halo_baker.dart';
import '../coal_noise_baker.dart';
import '../game_assets.dart';
import '../view_mapping.dart';

/// Coal bed under the grate drawn by `shaders/coal_bed.frag`: the coals
/// glow along their cracks where the heat field is hot, and the Flare-Up
/// zone heats up while telegraphed (§2.2). Only reads the session.
final class CoalBedComponent extends PositionComponent with HasGameReference {
  CoalBedComponent({
    required this._session,
    required HeatConfig heat,
    required GrateLayout grate,
  }) : _uniforms = CoalBedUniforms(
         look: CoalGlowLook.fromHeatConfig(heat),
         openingWidth: ArtMetrics.grateInnerWidth,
         sourceCellCount: heat.cellCount,
       ),
       super(
         position: Vector2(0, grate.centerY),
         size: Vector2(grate.width, grate.height),
         anchor: Anchor.center,
       );

  static const String shaderAsset = 'shaders/coal_bed.frag';

  final RunSession _session;
  final CoalBedUniforms _uniforms;
  final Paint _paint = Paint();
  late final Rect _rect = size.toRect();
  FragmentShader? _shader;
  final List<Image> _baked = [];

  // A shader that fails to compile on some backend leaves the coal bed
  // empty instead of failing the whole game load.
  @override
  Future<void> onLoad() async {
    final FragmentProgram program;
    try {
      program = await FragmentProgram.fromAsset(shaderAsset);
    } on Exception catch (error) {
      debugPrint('Coal shader unavailable: $error');
      return;
    }
    final coals = game.images.fromCache(GameAssets.coals);
    final halo = await _bakedOr(() => _bakeHalo(coals), _noGlow);
    final noise = await _bakedOr(() {
      final tile = CoalNoiseBaker.bake();
      return _imageFrom(tile.rgba, tile.width, tile.height);
    }, _steadyNoise);
    // Baked masks are coarse: linear filtering smooths them back up.
    final shader = program.fragmentShader()
      ..setImageSampler(0, coals)
      ..setImageSampler(1, halo, filterQuality: FilterQuality.low)
      ..setImageSampler(2, noise, filterQuality: FilterQuality.low);
    _paint.shader = shader;
    _shader = shader;
    _refreshUniforms(shader, CoalBedUniforms.length);
  }

  /// Black: no glow around the cracks.
  static const int _noGlow = 0;

  /// Mid grey: noise 0.5 leaves the brightness unflickered.
  static const int _steadyNoise = 128;

  /// A failed bake falls back to one pixel of [grey], so the coals still
  /// draw instead of failing the whole game load.
  Future<Image> _bakedOr(Future<Image> Function() bake, int grey) async {
    Image image;
    try {
      image = await bake();
    } on Exception catch (error) {
      debugPrint('Coal bake failed: $error');
      image = await _imageFrom(
        Uint8List.fromList([grey, grey, grey, 255]),
        1,
        1,
      );
    }
    _baked.add(image);
    return image;
  }

  Future<Image> _bakeHalo(Image coals) async {
    final bytes = await coals.toByteData();
    if (bytes == null) throw const FormatException('no coal pixel data');
    final radius = _uniforms.tuning.glowRadius;
    final halo = CoalHaloBaker.bake(
      rgba: bytes.buffer.asUint8List(bytes.offsetInBytes, bytes.lengthInBytes),
      width: coals.width,
      height: coals.height,
      radiusX: radius * coals.width,
      // The shader's ring is round on screen, not in texture space.
      radiusY: radius * size.x / size.y * coals.height,
    );
    return _imageFrom(halo.rgba, halo.width, halo.height);
  }

  static Future<Image> _imageFrom(Uint8List rgba, int width, int height) {
    final done = Completer<Image>();
    decodeImageFromPixels(
      rgba,
      width,
      height,
      PixelFormat.rgba8888,
      done.complete,
    );
    return done.future;
  }

  @override
  void update(double dt) {
    final shader = _shader;
    if (shader == null) return;
    _refreshUniforms(shader, CoalBedUniforms.staticIndex, dt: dt);
  }

  /// Writes the first [count] uniforms; the rest never change after load.
  void _refreshUniforms(FragmentShader shader, int count, {double dt = 0}) {
    _uniforms.update(
      width: size.x,
      height: size.y,
      dt: dt,
      cells: _session.heatCells,
      flare: _session.flarePhase,
    );
    final values = _uniforms.values;
    for (var i = 0; i < count; i++) {
      shader.setFloat(i, values[i]);
    }
  }

  @override
  void render(Canvas canvas) {
    if (_shader == null) return;
    canvas.drawRect(_rect, _paint);
  }

  @override
  void onRemove() {
    _paint.shader = null;
    _shader?.dispose();
    _shader = null;
    for (final image in _baked) {
      image.dispose();
    }
    _baked.clear();
    super.onRemove();
  }
}
