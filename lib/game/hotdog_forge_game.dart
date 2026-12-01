import 'dart:math' as math;

import 'package:flame/components.dart';
import 'package:flame/events.dart';
import 'package:flame_forge2d/flame_forge2d.dart';
import 'package:flutter/services.dart';
import 'package:flutter/widgets.dart' show KeyEventResult;

import '../config/game_config.dart';
import '../core/difficulty/difficulty_curve.dart';
import '../core/input/input_latch.dart';
import '../core/input/input_source_selector.dart';
import '../core/input/virtual_input_sink.dart';
import 'components/grill_background_component.dart';
import 'components/grill_walls_component.dart';
import 'components/sausage_body_component.dart';
import 'game_assets.dart';

/// Thin Forge2D coordinator and the single place that ticks the game (D-019).
final class HotdogForgeGame extends Forge2DGame with KeyboardEvents {
  HotdogForgeGame({
    required this._config,
    required this._latch,
    required this._selector,
    required this._virtualInput,
    required this._virtualClock,
  }) : super(gravity: Vector2.zero());

  static const LogicalKeyboardKey _debugToggleKey = LogicalKeyboardKey.f3;
  static final _leftKeys = {
    LogicalKeyboardKey.arrowLeft,
    LogicalKeyboardKey.keyA,
  };
  static final _rightKeys = {
    LogicalKeyboardKey.arrowRight,
    LogicalKeyboardKey.keyD,
  };

  final GameConfig _config;
  final InputLatch _latch;
  final InputSourceSelector _selector;
  final VirtualInputSink _virtualInput;
  final FrameDrivenInput _virtualClock;
  late final SausageBodyComponent _sausage;
  final FpsTextComponent _fps = FpsTextComponent(position: Vector2.all(8));

  @override
  Future<void> onLoad() async {
    await super.onLoad();
    final grillWidth = _config.physics.grillWidthM;
    // The whole grate frame stays visible whatever the screen proportions.
    final grateSide = ArtMetrics.grateSideFor(grillWidth);
    camera.viewfinder.visibleGameSize = Vector2(
      grateSide * ArtMetrics.grateOuterWidth,
      grateSide * ArtMetrics.grateOuterHeight,
    );
    await images.loadAll(GameAssets.preload);

    // R-017 hands per-round damping over to RunSession.
    final firstRound = DifficultyCurve.fromGameConfig(_config).paramsFor(1);
    _sausage = SausageBodyComponent(
      physics: _config.physics,
      linearDamping: firstRound.linearDamping,
    );
    await world.addAll([
      GrillBackgroundComponent(grillWidth: grillWidth),
      GrillWallsComponent(_config.physics),
      _sausage,
    ]);
  }

  @override
  void update(double dt) {
    final dtc = math.min(dt, _config.physics.maxFrameDtSec);
    _virtualClock.advance(dtc);
    _selector.advance(dtc);
    final input = _latch.take();
    if (_sausage.isLoaded) _sausage.applyTilt(input.tilt);
    super.update(dtc);
  }

  @override
  KeyEventResult onKeyEvent(
    KeyEvent event,
    Set<LogicalKeyboardKey> keysPressed,
  ) {
    if (event is KeyDownEvent && event.logicalKey == _debugToggleKey) {
      _toggleDebug();
      return KeyEventResult.handled;
    }
    if (event is KeyDownEvent && event.logicalKey == LogicalKeyboardKey.space) {
      _virtualInput.pressPush();
    }
    final left = keysPressed.any(_leftKeys.contains);
    final right = keysPressed.any(_rightKeys.contains);
    _virtualInput.setTiltTarget((right ? 1.0 : 0.0) - (left ? 1.0 : 0.0));
    return KeyEventResult.handled;
  }

  // Flame copies debugMode to children only when they are added.
  void _toggleDebug() {
    final enabled = !debugMode;
    for (final component in descendants(includeSelf: true)) {
      component.debugMode = enabled;
    }
    if (enabled) {
      camera.viewport.add(_fps);
    } else {
      _fps.removeFromParent();
    }
  }
}
