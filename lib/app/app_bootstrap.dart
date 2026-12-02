import 'dart:async';
import 'dart:math' as math;

import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';
import 'package:http/http.dart' as http;
import 'package:shared_preferences/shared_preferences.dart';

import '../config/game_config.dart';
import '../config/layered_config_repository.dart';
import '../core/input/active_input_router.dart';
import '../core/input/controller_input_source.dart';
import '../core/input/input_latch.dart';
import '../core/input/input_source_selector.dart';
import '../core/input/virtual_input_sink.dart';
import '../core/simulation/run_session.dart';
import '../game/hotdog_forge_game.dart';
import '../infrastructure/config/asset_config_reader.dart';
import '../infrastructure/config/prefs_config_cache.dart';
import '../infrastructure/config/runtime_deck_config_reader.dart';
import '../infrastructure/input/ble_central.dart';
import '../infrastructure/input/ble_triki_simulator_input.dart';
import '../infrastructure/input/input_capabilities_probe.dart';
import '../infrastructure/input/keyboard_touch_input.dart';
import '../infrastructure/input/phone_gyro_input.dart';
import 'app_env.dart';

/// Composition root: config → input → game, wired by constructor injection.
final class AppBootstrap {
  AppBootstrap._({
    required this.game,
    required this.touchInput,
    required this._httpClient,
    required this._router,
    required this._sources,
    required BleTrikiSimulatorInput? ble,
    required InputSourceSelector selector,
  }) : _bleStatusSub = ble?.statusChanges.listen(
         (status) => _onBleStatus(status, selector),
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

  // Kept open after loading: a late live response is still cached (D-011).
  final http.Client _httpClient;
  final ActiveInputRouter _router;
  final List<ControllerInputSource> _sources;
  final StreamSubscription<BleLinkStatus>? _bleStatusSub;

  /// Whatever was already created is released if startup fails.
  static Future<AppBootstrap> create(AppEnv env) async {
    final httpClient = http.Client();
    final sources = <InputKind, ControllerInputSource>{};
    try {
      final config = await _loadConfig(env, httpClient);
      final capabilities = await probeInputCapabilities(
        bleTimeout: _bleProbeTimeout,
      );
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
      // No start menu until R-019: the game starts at once.
      selector.lock();

      return AppBootstrap._(
        game: HotdogForgeGame(
          config: config,
          session: RunSession.fromGameConfig(config, math.Random()),
          input: router,
          inputClocks: [keyboard, selector],
          virtualInput: keyboard,
        ),
        touchInput: keyboard,
        httpClient: httpClient,
        router: router,
        sources: sources.values.toList(),
        ble: ble,
        selector: selector,
      );
    } on Object {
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

  static Future<GameConfig> _loadConfig(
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
    return result.config;
  }

  static BleTrikiSimulatorInput _bleInput(GameConfig config) =>
      BleTrikiSimulatorInput(
        config.input,
        central: const UniversalBleCentral(),
        scanTimeout: _bleScanTimeout,
        connectTimeout: _bleConnectTimeout,
      );

  static void _onBleStatus(BleLinkStatus status, InputSourceSelector selector) {
    switch (status) {
      case BleConnected():
        selector.onBleConnected();
      case BleDisconnected() || BleFailed():
        selector.onBleDisconnected();
      case BleIdle() || BleConnecting():
        break;
    }
  }

  Future<void> dispose() async {
    final bleStatusSub = _bleStatusSub;
    if (bleStatusSub != null) await _guard('BLE status', bleStatusSub.cancel);
    await _guard('input router', _router.dispose);
    await _release(_sources, _httpClient);
  }
}
