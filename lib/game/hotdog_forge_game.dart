import 'package:flame/components.dart';
import 'package:flame/events.dart';
import 'package:flame_forge2d/flame_forge2d.dart';
import 'package:flutter/services.dart';
import 'package:flutter/widgets.dart' show AppLifecycleState, KeyEventResult;

import '../config/game_config.dart';
import '../core/difficulty/difficulty_curve.dart';
import '../core/input/active_input_router.dart';
import '../core/input/input_source_selector.dart';
import '../core/input/virtual_input_sink.dart';
import '../core/simulation/frame_dt.dart';
import 'components/grill_background_component.dart';
import 'components/grill_walls_component.dart';
import 'components/sausage_body_component.dart';
import 'game_assets.dart';
import 'keyboard_controls.dart';

/// Thin Forge2D coordinator and the single place that ticks the game (D-019).
final class HotdogForgeGame extends Forge2DGame with KeyboardEvents {
  HotdogForgeGame({
    required this._config,
    required this._input,
    required this._selector,
    required VirtualInputSink virtualInput,
    required this._virtualClock,
  }) : _keyboard = KeyboardControls(virtualInput),
       super(gravity: Vector2.zero());

  static const LogicalKeyboardKey _debugToggleKey = LogicalKeyboardKey.f3;

  final GameConfig _config;
  final ActiveInputRouter _input;
  final InputSourceSelector _selector;
  final FrameDrivenInput _virtualClock;
  final KeyboardControls _keyboard;
  final FpsTextComponent _fps = FpsTextComponent(position: Vector2.all(8));
  SausageBodyComponent? _sausage;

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
    final sausage = SausageBodyComponent(
      physics: _config.physics,
      linearDamping: firstRound.linearDamping,
    );
    await world.addAll([
      GrillBackgroundComponent(grillWidth: grillWidth),
      GrillWallsComponent(_config.physics),
      sausage,
    ]);
    _sausage = sausage;
  }

  @override
  void update(double dt) {
    final dtc = clampFrameDt(dt, _config.physics.maxFrameDtSec);
    _virtualClock.advance(dtc);
    _selector.advance(dtc);
    final input = _input.take();
    final sausage = _sausage;
    if (sausage != null && sausage.isLoaded) sausage.applyTilt(input.tilt);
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
    return _keyboard.onKeyEvent(event, keysPressed);
  }

  /// The game widget lost keyboard focus.
  void onFocusLost() => _keyboard.releaseAll();

  /// Keys may already be held when focus returns.
  void onFocusGained() =>
      _keyboard.syncHeld(HardwareKeyboard.instance.logicalKeysPressed);

  @override
  void lifecycleStateChange(AppLifecycleState state) {
    super.lifecycleStateChange(state);
    if (state != AppLifecycleState.resumed) _keyboard.releaseAll();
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
