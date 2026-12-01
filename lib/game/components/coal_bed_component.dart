import 'dart:ui';

import 'package:flame/components.dart';

import '../../config/game_config.dart';
import '../../core/simulation/heat_field.dart';
import '../../core/simulation/run_session.dart';
import '../game_assets.dart';
import '../view_mapping.dart';

/// Glowing coals under the grate: one additive `flame_glow` per heat cell,
/// brightness from the cell's heat, the Flare-Up zone blinking while
/// telegraphed and burning hot while active (§2.2). Only reads the session.
final class CoalBedComponent extends Component with HasGameReference {
  CoalBedComponent({
    required this._session,
    required HeatConfig heat,
    required this._grillWidth,
    required this._height,
  }) : _look = CoalGlowLook.fromHeatConfig(heat);

  static const Color _telegraphTint = Color(0xFFFF6A00);
  static const Color _activeTint = Color(0xFFFFF0C0);
  static const double _tintStrength = 0.8;

  /// Neighbouring glows overlap so the bed reads as one continuous band.
  static const double _cellOverlap = 2.5;

  final RunSession _session;
  final CoalGlowLook _look;
  final double _grillWidth;
  final double _height;
  final List<SpriteComponent> _glows = [];
  final List<double> _cellX = [];

  @override
  Future<void> onLoad() async {
    final sprite = Sprite(game.images.fromCache(GameAssets.flameGlow));
    final count = _session.heatCells.length;
    final halfGrill = _grillWidth / 2;
    final size = Vector2(_grillWidth / count * _cellOverlap, _height);
    for (var i = 0; i < count; i++) {
      final x = HeatField.cellCenterXOf(i, count);
      _cellX.add(x);
      _glows.add(
        SpriteComponent(
          sprite: sprite,
          size: size,
          position: Vector2(x * halfGrill, 0),
          anchor: Anchor.center,
          paint: Paint()..blendMode = BlendMode.plus,
        ),
      );
    }
    await addAll(_glows);
  }

  @override
  void update(double dt) {
    final cells = _session.heatCells;
    final phase = _session.flarePhase;
    for (var i = 0; i < _glows.length; i++) {
      final glow = _glows[i];
      final heatOpacity = _look.opacityFor(cells[i]);
      switch (phase) {
        // The telegraph does not heat the cells yet, so its blink also lifts
        // brightness; an active flare is already bright from its heat.
        case FlareTelegraph(:final zoneCenter, :final progress):
          final w =
              _look.zoneWeight(_cellX[i], zoneCenter) *
              _look.telegraphPulse(progress);
          _paintGlow(
            glow,
            heatOpacity + (1 - heatOpacity) * w,
            _telegraphTint,
            w,
          );
        case FlareActive(:final zoneCenter):
          final w = _look.zoneWeight(_cellX[i], zoneCenter);
          _paintGlow(glow, heatOpacity, _activeTint, w);
        case FlareIdle():
          _paintGlow(glow, heatOpacity, _activeTint, 0);
      }
    }
  }

  static void _paintGlow(
    SpriteComponent glow,
    double opacity,
    Color tint,
    double tintWeight,
  ) {
    glow
      ..opacity = opacity
      ..paint.colorFilter = tintWeight > 0
          ? ColorFilter.mode(
              tint.withValues(alpha: tintWeight * _tintStrength),
              BlendMode.srcATop,
            )
          : null;
  }
}
