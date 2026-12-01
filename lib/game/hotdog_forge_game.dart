import 'package:flame/components.dart';
import 'package:flame/events.dart';
import 'package:flame_forge2d/flame_forge2d.dart';
import 'package:flutter/services.dart';
import 'package:flutter/widgets.dart' show AppLifecycleState, KeyEventResult;

import '../config/game_config.dart';
import '../core/input/controller_input_source.dart';
import '../core/input/virtual_input_sink.dart';
import '../core/simulation/frame_dt.dart';
import '../core/simulation/run_session.dart';
import 'components/coal_bed_component.dart';
import 'components/grill_background_component.dart';
import 'components/grill_walls_component.dart';
import 'components/run_debug_text_component.dart';
import 'components/sausage_body_component.dart';
import 'game_assets.dart';
import 'keyboard_controls.dart';
import 'view_mapping.dart';

/// Thin Forge2D coordinator and the single place that ticks the game (D-019).
final class HotdogForgeGame extends Forge2DGame with KeyboardEvents {
  /// [inputClocks] are advanced in order before input is read.
  HotdogForgeGame({
    required this._config,
    required this._session,
    required this._input,
    required this._inputClocks,
    required VirtualInputSink virtualInput,
  }) : _keyboard = KeyboardControls(virtualInput),
       _runText = RunDebugTextComponent(_session, position: Vector2(8, 32)),
       super(gravity: Vector2.zero());

  static const LogicalKeyboardKey _debugToggleKey = LogicalKeyboardKey.f3;
  static const SausageLook _sausageLook = SausageLook();

  final GameConfig _config;
  final RunSession _session;
  final InputSnapshotReader _input;
  final List<LoopDriven> _inputClocks;
  final KeyboardControls _keyboard;
  final FpsTextComponent _fps = FpsTextComponent(position: Vector2.all(8));
  final RunDebugTextComponent _runText;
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

    final sausage = SausageBodyComponent(
      physics: _config.physics,
      linearDamping: _session.params.linearDamping,
    );
    await world.addAll([
      GrillBackgroundComponent(
        grillWidth: grillWidth,
        coalGlow: CoalBedComponent(
          session: _session,
          heat: _config.heat,
          grillWidth: grillWidth,
          height: grateSide * ArtMetrics.grateOuterHeight,
        ),
      ),
      GrillWallsComponent(_config.physics),
      sausage,
    ]);
    _sausage = sausage;
  }

  @override
  void update(double dt) {
    final dtc = clampFrameDt(dt, _config.physics.maxFrameDtSec);
    for (final clock in _inputClocks) {
      clock.advance(dtc);
    }
    final input = _input.take();
    final sausage = _sausage;
    if (sausage != null && sausage.isLoaded) {
      sausage.applyTilt(input.tilt);
      final events = _session.tick(
        dtc,
        sausageX: sausage.normX,
        push: input.push,
      );
      for (final event in events) {
        _onEvent(event, sausage);
      }
      final params = _session.params;
      sausage.showLayers(
        _sausageLook.layersFor(
          _session.doneness,
          targetMin: params.targetMin,
          targetMax: params.targetMax,
        ),
      );
    }
    super.update(dtc);
  }

  // Push → bun, spawn and failure reactions arrive in R-018, juice in R-023.
  void _onEvent(GameEvent event, SausageBodyComponent sausage) {
    if (event is SausageSpawned) {
      sausage.setDamping(_session.params.linearDamping);
    }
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
      camera.viewport.addAll([_fps, _runText]);
    } else {
      _fps.removeFromParent();
      _runText.removeFromParent();
    }
  }
}
