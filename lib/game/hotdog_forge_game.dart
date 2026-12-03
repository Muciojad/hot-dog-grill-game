import 'dart:async';
import 'dart:math' as math;

import 'package:flame/components.dart';
import 'package:flame/events.dart';
import 'package:flame_forge2d/flame_forge2d.dart';
import 'package:flutter/foundation.dart' show ValueListenable, ValueNotifier;
import 'package:flutter/services.dart';
import 'package:flutter/widgets.dart' show AppLifecycleState, KeyEventResult;

import '../config/game_config.dart';
import '../core/audio/sfx_port.dart';
import '../core/input/controller_input_source.dart';
import '../core/input/virtual_input_sink.dart';
import '../core/simulation/frame_dt.dart';
import '../core/simulation/round_rules.dart';
import '../core/simulation/run_input_gate.dart';
import '../core/simulation/run_session.dart';
import '../core/state/round_state.dart';
import '../ui/art/ui_art.dart';
import 'components/coal_bed_component.dart';
import 'components/grill_background_component.dart';
import 'components/grill_walls_component.dart';
import 'components/nine_slice_component.dart';
import 'components/run_debug_text.dart';
import 'components/sausage_body_component.dart';
import 'components/sausage_flight_component.dart';
import 'components/streak_counter_component.dart';
import 'components/texture_warm_up.dart';
import 'components/vfx_manager.dart';
import 'field_layout.dart';
import 'game_assets.dart';
import 'grill_world.dart';
import 'juice/sfx_cuer.dart';
import 'juice/vfx_cue.dart';
import 'keyboard_controls.dart';
import 'streak_counter_layout.dart';
import 'view_mapping.dart';

/// Thin Forge2D coordinator and the single place that ticks the game (D-019).
final class HotdogForgeGame extends Forge2DGame with KeyboardEvents {
  /// [inputClocks] are advanced in order before input is read; [host] decides
  /// whether the run advances, [observers] hear every run tick in order.
  HotdogForgeGame({
    required this._config,
    required this._session,
    required this._input,
    required this._inputClocks,
    required this._host,
    required this._observers,
    required VirtualInputSink virtualInput,
    required SfxPort sfx,
    this._showReadout = false,
  }) : _keyboard = KeyboardControls(virtualInput),
       _sfx = SfxCuer(
         port: sfx,
         audio: _config.audio,
         baseHeat: _config.heat.baseHeat,
       ),
       super(world: GrillWorld(gravity: Vector2.zero()));

  static const LogicalKeyboardKey _readoutToggleKey = LogicalKeyboardKey.f3;
  static const LogicalKeyboardKey _debugDrawToggleKey = LogicalKeyboardKey.f4;
  static final Set<LogicalKeyboardKey> _confirmKeys = {
    LogicalKeyboardKey.enter,
    LogicalKeyboardKey.numpadEnter,
  };
  static const SausageLook _sausageLook = SausageLook();

  /// Every sausage lands in the middle of the grill.
  static const double _spawnNormX = 0;

  final GameConfig _config;
  final RunSession _session;
  final InputSnapshotReader _input;
  final List<LoopDriven> _inputClocks;
  final RunHost _host;
  final List<RunObserver> _observers;
  final KeyboardControls _keyboard;
  final SfxCuer _sfx;

  /// The F3 readout from the start (`?fps`), to measure on a phone.
  final bool _showReadout;
  final FpsComponent _fps = FpsComponent();
  final ValueNotifier<String?> _debugReadout = ValueNotifier(null);
  SausageBodyComponent? _sausage;
  late final StreakCounterComponent _counter;
  late final VfxManager _vfx;
  late final double _flightEndScale;
  bool _restRequested = false;

  GrillWorld get _grillWorld => world as GrillWorld;

  /// F3 debug text (FPS and the run), `null` while hidden; the app draws it
  /// above every widget, since Flutter overlays cover the canvas. It does
  /// not enable Flame's [debugMode] (F4), whose per-component boxes and
  /// coordinate text would skew the FPS it shows.
  ValueListenable<String?> get debugReadout => _debugReadout;

  /// Outside the field frame's rounded corners the app background shows.
  @override
  Color backgroundColor() => const Color(0x00000000);

  @override
  Future<void> onLoad() async {
    await super.onLoad();
    final grillWidth = _config.physics.grillWidthM;
    final grate = GrateLayout(grillWidth);
    // The app sizes the game widget to the field's aspect (FieldLayout).
    final field = FieldLayout(grillWidth);
    camera.viewfinder
      ..visibleGameSize = Vector2(field.width, field.height)
      ..position = Vector2(0, field.centerY);
    await images.loadAll(GameAssets.preload);

    final sausage = SausageBodyComponent(
      physics: _config.physics,
      juice: _config.juice,
      linearDamping: _session.params.linearDamping,
    );
    // Effects only; the simulation keeps its own seeded random.
    _vfx = VfxManager(
      juice: _config.juice,
      heat: _config.heat,
      sausage: sausage,
      halfGrillM: grillWidth / 2,
      random: math.Random(),
    );
    final counterLayout = StreakCounterLayout(
      view: field,
      sausageLength: ArtMetrics.sausageLength(
        _config.physics.sausageHalfWidthM,
      ),
    );
    _flightEndScale = counterLayout.flightEndScale;
    _counter = StreakCounterComponent(counterLayout);
    await world.addAll([
      GrillBackgroundComponent(
        grate: grate,
        field: field,
        coalBed: CoalBedComponent(
          session: _session,
          heat: _config.heat,
          grate: grate,
        ),
      ),
      GrillWallsComponent(_config.physics),
      sausage,
      NineSliceComponent(
        slice: UiArt.fieldFrame,
        borderScale: field.frameScale,
        position: Vector2(0, field.centerY),
        size: Vector2(field.width, field.height),
        anchor: Anchor.center,
        // Below the flying sausage (also 1, added later) and the counter.
        priority: 1,
      ),
      _counter,
      _vfx,
    ]);
    _sausage = sausage;
    if (_showReadout) _toggleReadout();
    unawaited(_warmUp());
  }

  /// Frames each warm-up draws behind the loading screen.
  static const int _warmUpFrames = 12;

  final Completer<void> _ready = Completer<void>();

  /// Completes when the game is loaded and its first-use stutters are spent
  /// (R-040); the app keeps the loading screen up until then.
  Future<void> get warmedUp => _ready.future;

  /// A failure reaches the loading screen instead of leaving it waiting.
  Future<void> _warmUp() async {
    try {
      final textures = TextureWarmUpComponent([
        for (final name in GameAssets.preload) images.fromCache(name),
      ], frames: _warmUpFrames);
      await world.add(textures);
      await Future.wait([_vfx.warmUp(_warmUpFrames), textures.done]);
      _ready.complete();
    } on Object catch (error, stack) {
      _ready.completeError(error, stack);
    }
  }

  /// Input and hitstop run on real time; the run and the world on time
  /// slowed by hitstop (D-019).
  @override
  void update(double dt) {
    final dtc = clampFrameDt(dt, _config.physics.maxFrameDtSec);
    for (final clock in _inputClocks) {
      clock.advance(dtc);
    }
    final input = _input.take();
    final sausage = _sausage;
    if (sausage != null && sausage.isLoaded) {
      _vfx.hitstop.advance(dtc);
      final timeScale = _vfx.hitstop.timeScale;
      _grillWorld.timeScale = timeScale;
      final admitted = RunInputGate.admit(_host, input);
      if (admitted != null) _tickRun(dtc * timeScale, admitted, sausage);
    } else {
      _grillWorld.timeScale = 1;
    }
    super.update(dtc);
    if (_fps.isMounted) {
      _debugReadout.value =
          'FPS ${_fps.fps.toStringAsFixed(0)}\n${runDebugText(_session)}';
    }
    if (_restRequested && _vfx.isSettled && !paused) pauseEngine();
  }

  /// While `true`, the loop stops as soon as every effect has died out, so a
  /// still screen (the summary) costs no frames; `false` resumes it (R-041).
  /// Nothing that must keep counting may rely on the loop meanwhile.
  set restWhenSettled(bool value) {
    _restRequested = value;
    if (!value && paused) resumeEngine();
  }

  void _tickRun(double dt, InputSnapshot input, SausageBodyComponent sausage) {
    if (_session.roundState.allowsRolling) sausage.applyTilt(input.tilt);
    final events = _session.tick(dt, sausageX: sausage.normX, push: input.push);
    for (final event in events) {
      _onEvent(event, sausage);
    }
    _vfx.play(JuiceDirector.cuesFor(events));
    _sfx.onTick(
      dt: dt,
      events: events,
      heat: _session.sausageHeat,
      grilling: _session.roundState is Grilling,
    );
    final layers = _currentLayers();
    sausage.showLayers(layers);
    _vfx.emitTrails(
      dt: dt,
      heat: _session.sausageHeat,
      burnt: layers.burnt,
      burning: _session.roundState == const Failed(FailReason.burnt),
    );
    _vfx.emitGreaseFlames(dt: dt, fire: _session.greaseFire);
    for (final observer in _observers) {
      observer.onRunTick(_session, events);
    }
  }

  SausageLayers _currentLayers() {
    final params = _session.params;
    return _sausageLook.layersFor(
      _session.doneness,
      targetMin: params.targetMin,
      targetMax: params.targetMax,
    );
  }

  // Effects are played from the same events by `JuiceDirector`.
  void _onEvent(GameEvent event, SausageBodyComponent sausage) {
    switch (event) {
      case SausageSpawned(:final round):
        if (round == 1) _counter.show(0);
        sausage
          ..setDamping(_session.params.linearDamping)
          ..respawn(_spawnNormX, landSec: _config.round.spawnDurationSec);
      case Packed(:final streak):
        world.add(
          SausageFlightComponent(
            from: sausage.body.position,
            to: _counter.target.clone(),
            spriteSize: sausage.spriteSize,
            layers: _currentLayers(),
            durationSec: _config.round.packAnimationSec,
            endScale: _flightEndScale,
            squashAmount: _config.juice.squashAmount,
            squashSec: _config.juice.squashDurationSec,
            onArrived: () => _onSausageArrived(streak),
          ),
        );
        sausage.pack();
      case EnteredGoldenWindow() ||
          LeftGoldenWindow() ||
          FlareTelegraphStarted() ||
          FlareActiveStarted() ||
          GreaseIgnited() ||
          RunFailed():
        break;
    }
  }

  void _onSausageArrived(int streak) {
    _counter.pop(streak);
    _vfx.packLanded(_counter.target);
    _sfx.packLanded();
  }

  @override
  KeyEventResult onKeyEvent(
    KeyEvent event,
    Set<LogicalKeyboardKey> keysPressed,
  ) {
    if (event is KeyDownEvent) {
      if (event.logicalKey == _readoutToggleKey) {
        _toggleReadout();
        return KeyEventResult.handled;
      }
      if (event.logicalKey == _debugDrawToggleKey) {
        _toggleDebugDraw();
        return KeyEventResult.handled;
      }
      if (_confirmKeys.contains(event.logicalKey)) {
        _host.onConfirmKey();
        return KeyEventResult.handled;
      }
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

  void _toggleReadout() {
    if (_fps.parent != null) {
      _fps.removeFromParent();
      _debugReadout.value = null;
    } else {
      add(_fps);
    }
  }

  // Flame copies debugMode to children only when they are added.
  void _toggleDebugDraw() {
    final enabled = !debugMode;
    for (final component in descendants(includeSelf: true)) {
      component.debugMode = enabled;
    }
  }
}
