import 'dart:async';
import 'dart:math' as math;

import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';
import 'package:http/http.dart' as http;
import 'package:shared_preferences/shared_preferences.dart';

import '../config/config_repository.dart';
import '../config/game_config.dart';
import '../config/layered_config_repository.dart';
import '../core/feedback/feedback_policy.dart';
import '../core/input/active_input_router.dart';
import '../core/input/controller_input_source.dart';
import '../core/input/input_latch.dart';
import '../core/input/input_source_selector.dart';
import '../core/input/virtual_input_sink.dart';
import '../core/input/virtual_tilt_mixer.dart';
import '../core/persistence/best_score_book.dart';
import '../core/simulation/run_session.dart';
import '../game/hotdog_forge_game.dart';
import '../infrastructure/audio/flame_audio_output.dart';
import '../infrastructure/config/asset_config_reader.dart';
import '../infrastructure/config/prefs_config_cache.dart';
import '../infrastructure/config/runtime_deck_config_reader.dart';
import '../infrastructure/feedback/platform_haptics.dart';
import '../infrastructure/input/ble_central.dart';
import '../infrastructure/input/ble_triki_simulator_input.dart';
import '../infrastructure/input/input_capabilities_probe.dart';
import '../infrastructure/input/keyboard_touch_input.dart';
import '../infrastructure/input/phone_gyro_input.dart';
import '../infrastructure/persistence/local_score_repository.dart';
import '../infrastructure/persistence/local_sound_settings_store.dart';
import '../infrastructure/platform/screen_wake_keeper.dart';
import '../ui/presenters/app_flow_presenter.dart';
import '../ui/presenters/controller_feedback_presenter.dart';
import '../ui/presenters/hud_presenter.dart';
import '../ui/presenters/loading_presenter.dart';
import '../ui/presenters/menu_presenter.dart';
import '../ui/presenters/sound_presenter.dart';
import '../ui/presenters/summary_presenter.dart';
import '../ui/ui_motion.dart';
import 'app_env.dart';
import 'screen_bindings.dart';
import 'summary_rest.dart';

/// Composition root: config → input → game, wired by constructor injection.
final class AppBootstrap {
  AppBootstrap._({
    required this.game,
    required this.touchInput,
    required this.flow,
    required this.menu,
    required this.hud,
    required this.summary,
    required this.sound,
    required this._audio,
    required this._motion,
    required this._httpClient,
    required this._router,
    required this._sources,
    required this._screenAwake,
    required this._summaryRest,
    required BleTrikiSimulatorInput? ble,
    required InputSourceSelector selector,
  }) : _bleStatusSub = ble?.statusChanges.listen(
         (status) => _onBleStatus(status, selector, menu),
       );

  static const String _configAssetPath = 'assets/config/grill_config.json';
  static const Duration _liveConfigTimeout = Duration(seconds: 3);
  static const Duration _bleProbeTimeout = Duration(seconds: 2);
  // Generous on purpose: on the Web it also covers the device picker dialog.
  static const Duration _bleScanTimeout = Duration(seconds: 30);
  static const Duration _bleConnectTimeout = Duration(seconds: 10);

  final HotdogForgeGame game;

  /// The virtual controller, driven by the on-screen buttons.
  final VirtualInputSink touchInput;

  final AppFlowPresenter flow;
  final MenuPresenter menu;
  final HudPresenter hud;
  final SummaryPresenter summary;
  final SoundPresenter sound;

  ScreenBindings get screenBindings => ScreenBindings(
    flow: flow.state,
    hud: hud.state,
    menu: menu.state,
    summary: summary.state,
    onPlay: menu.playTapped,
    onConnectBle: menu.connectBleTapped,
    onRetry: summary.retryTapped,
    motion: _motion,
    soundOn: sound.soundOn,
    onSoundToggle: sound.toggleTapped,
    // Some browsers (Safari) grant the wake lock only during a user gesture.
    onUserGesture: () {
      sound.userGestured();
      _screenAwake.keepOn();
    },
    onAppActiveChanged: sound.appActiveChanged,
  );

  final FlameAudioOutput _audio;
  final ScreenWakeKeeper _screenAwake;
  final SummaryRest _summaryRest;
  final UiMotion _motion;

  // Kept open after loading: a late live response is still cached (D-011).
  final http.Client _httpClient;
  final ActiveInputRouter _router;
  final List<ControllerInputSource> _sources;
  final StreamSubscription<BleLinkStatus>? _bleStatusSub;

  /// Whatever was already created is released if startup fails; [onStep]
  /// hears each finished step for the loading bar.
  static Future<AppBootstrap> create(
    AppEnv env, {
    required void Function(LoadStep step) onStep,
  }) async {
    final httpClient = http.Client();
    final sources = <InputKind, ControllerInputSource>{};
    FlameAudioOutput? loadedAudio;
    try {
      final loaded = await _loadConfig(env, httpClient);
      onStep(LoadStep.config);
      final config = loaded.config;
      final bestScores = await BestScoreBook.load(
        LocalScoreRepository(SharedPreferencesAsync()),
        onSaveError: (error, _) => debugPrint('Best score save failed: $error'),
      );
      final audio = loadedAudio = await FlameAudioOutput.load(config.audio);
      final sound = await SoundPresenter.load(
        output: audio,
        store: LocalSoundSettingsStore(SharedPreferencesAsync()),
        onSaveError: (error) => debugPrint('Sound setting save failed: $error'),
      );
      onStep(LoadStep.audio);
      final capabilities = await probeInputCapabilities(
        bleTimeout: _bleProbeTimeout,
      );
      onStep(LoadStep.input);
      final keyboard = KeyboardTouchInput(config.input);
      sources[InputKind.virtual] = keyboard;
      if (capabilities.isMobile && capabilities.hasGyro) {
        sources[InputKind.phoneGyro] = PhoneGyroInput.fromDevice(config.input);
      }
      final ble = capabilities.bleAvailable ? _bleInput(config) : null;
      if (ble != null) sources[InputKind.bleController] = ble;

      final selector = InputSourceSelector(capabilities, config.input);
      final router = ActiveInputRouter(
        selector: selector,
        latch: InputLatch(),
        sources: sources,
      );
      final session = RunSession.fromGameConfig(config, math.Random());
      final policy = FeedbackPolicy.fromGameConfig(config);
      final hud = HudPresenter(session, policy: policy);
      final screenAwake = ScreenWakeKeeper.forPlatform(
        onError: (error) => debugPrint('Screen wake lock failed: $error'),
      );
      // Leaving the menu locks the input choice (D-021).
      final flow = AppFlowPresenter(
        onPlay: selector.lock,
        // The HUD shows the fresh run at once, not after the first tick.
        onRetry: () {
          session.restart();
          hud.refresh(session);
        },
        retryLockSec: config.round.retryLockSec,
        failRevealSec: config.round.failRevealSec,
        bestScores: bestScores,
      );
      final menu = MenuPresenter(
        configSource: loaded.source,
        best: bestScores.best,
        selector: selector,
        onPlay: flow.play,
        connectBle: ble?.connect,
      );
      final virtualControls = VirtualTiltMixer(keyboard);
      final feedback = ControllerFeedbackPresenter(
        flow: flow.state,
        run: session,
        policy: policy,
        sink: router,
        haptics: const PlatformHaptics(),
      );

      final game = HotdogForgeGame(
        config: config,
        session: session,
        input: router,
        inputClocks: [keyboard, selector, menu, flow, feedback],
        host: flow,
        observers: [hud, flow, feedback],
        virtualInput: virtualControls.channel(),
        sfx: audio,
        showReadout: Uri.base.queryParameters.containsKey('fps'),
      );
      // Kept on from the menu on, once nothing can fail any more (R-038).
      screenAwake.keepOn();
      return AppBootstrap._(
        game: game,
        summaryRest: SummaryRest(
          flow: flow.state,
          retryReady: flow.retryReady,
          onChanged: (resting) => game.restWhenSettled = resting,
        ),
        touchInput: virtualControls.channel(),
        flow: flow,
        menu: menu,
        hud: hud,
        summary: SummaryPresenter(
          flow: flow.state,
          retryReady: flow.retryReady,
          lastRecord: () => flow.lastRecord,
          onRetry: flow.retry,
        ),
        sound: sound,
        audio: audio,
        motion: _uiMotion(config.feedback),
        httpClient: httpClient,
        router: router,
        sources: sources.values.toList(),
        ble: ble,
        selector: selector,
        screenAwake: screenAwake,
      );
    } on Object {
      final audio = loadedAudio;
      if (audio != null) await _guard('audio', audio.dispose);
      await _release(sources.values, httpClient);
      rethrow;
    }
  }

  /// One failing source must not keep the others or the client open.
  static Future<void> _release(
    Iterable<ControllerInputSource> sources,
    http.Client httpClient,
  ) async {
    await Future.wait([
      for (final source in sources) _guard('input source', source.dispose),
    ]);
    httpClient.close();
  }

  /// Runs a cleanup step; a failure (sync or async) is logged, not rethrown,
  /// so the remaining steps still run.
  static Future<void> _guard(String what, Future<void> Function() step) async {
    try {
      await step();
    } on Object catch (e) {
      debugPrint('Dispose of $what failed: $e');
    }
  }

  static Future<ConfigLoadResult> _loadConfig(
    AppEnv env,
    http.Client httpClient,
  ) async {
    final repository = LayeredConfigRepository(
      live: env.hasRuntimeDeck
          ? RuntimeDeckConfigReader(
              client: httpClient,
              baseUrl: env.runtimeDeckBaseUrl,
              apiKey: env.runtimeDeckApiKey,
              configKey: env.runtimeDeckConfigKey,
            )
          : null,
      cache: PrefsConfigCache(SharedPreferencesAsync()),
      bundled: AssetConfigReader(
        bundle: rootBundle,
        assetPath: _configAssetPath,
      ),
      liveTimeout: _liveConfigTimeout,
    );
    final result = await repository.load();
    debugPrint('Config loaded from ${result.source.name}');
    return result;
  }

  static UiMotion _uiMotion(FeedbackConfig feedback) => UiMotion(
    windowPulseHz: feedback.windowPulseHz,
    dangerPulseHz: feedback.dangerPulseHz,
    summaryIntro: Duration(
      microseconds: (feedback.summaryIntroSec * Duration.microsecondsPerSecond)
          .round(),
    ),
  );

  static BleTrikiSimulatorInput _bleInput(GameConfig config) =>
      BleTrikiSimulatorInput(
        config.input,
        central: const UniversalBleCentral(),
        scanTimeout: _bleScanTimeout,
        connectTimeout: _bleConnectTimeout,
      );

  /// The selector learns first, so the menu shows the input it switched to.
  static void _onBleStatus(
    BleLinkStatus status,
    InputSourceSelector selector,
    MenuPresenter menu,
  ) {
    switch (status) {
      case BleConnected():
        selector.onBleConnected();
      case BleDisconnected() || BleFailed():
        selector.onBleDisconnected();
      case BleIdle() || BleConnecting():
        break;
    }
    menu.onBleStatus(status);
  }

  /// Presenters go last: a late BLE status must not reach a disposed menu.
  Future<void> dispose() async {
    final bleStatusSub = _bleStatusSub;
    if (bleStatusSub != null) await _guard('BLE status', bleStatusSub.cancel);
    await _guard('input router', _router.dispose);
    await _release(_sources, _httpClient);
    await _guard('audio', _audio.dispose);
    await _guard('screen wake lock', _screenAwake.dispose);
    _summaryRest.dispose();
    sound.dispose();
    summary.dispose();
    hud.dispose();
    menu.dispose();
    flow.dispose();
  }
}
