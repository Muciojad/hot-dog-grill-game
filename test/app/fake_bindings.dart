import 'package:flutter/foundation.dart';
import 'package:hot_dog_grill/app/screen_bindings.dart';
import 'package:hot_dog_grill/config/config_repository.dart';
import 'package:hot_dog_grill/core/input/ble_link_status.dart';
import 'package:hot_dog_grill/core/input/input_source_selector.dart';
import 'package:hot_dog_grill/core/state/app_state.dart';
import 'package:hot_dog_grill/ui/presenters/hud_presenter.dart';
import 'package:hot_dog_grill/ui/presenters/menu_presenter.dart';
import 'package:hot_dog_grill/ui/presenters/summary_presenter.dart';
import 'package:hot_dog_grill/ui/ui_motion.dart';

const HudUiState hudSample = HudUiState(
  secondsLeft: 7,
  doneness: 0.64,
  targetMin: 0.78,
  targetMax: 0.9,
);

const UiMotion motionSample = UiMotion(
  windowPulseHz: 2.5,
  dangerPulseHz: 5,
  summaryIntro: Duration(milliseconds: 250),
);

MenuUiState menuSample({
  InputKind input = InputKind.virtual,
  bool bleOffered = false,
  BleLinkStatus bleStatus = const BleIdle(),
  ConfigSource source = ConfigSource.bundled,
  int best = 0,
}) => MenuUiState(
  configSource: source,
  activeInput: input,
  bleOffered: bleOffered,
  bleStatus: bleStatus,
  best: best,
);

/// Screen inputs as plain notifiers; intents are counted.
final class FakeScreen {
  final ValueNotifier<AppState> flow = ValueNotifier(const StartMenu());
  final ValueNotifier<HudUiState> hud = ValueNotifier(hudSample);
  final ValueNotifier<MenuUiState> menu = ValueNotifier(menuSample());
  final ValueNotifier<SummaryUiState?> summary = ValueNotifier(null);
  int plays = 0;
  int bleConnects = 0;
  int retries = 0;
  final ValueNotifier<bool> soundOn = ValueNotifier(true);
  int soundToggles = 0;
  int gestures = 0;

  ScreenBindings get bindings => ScreenBindings(
    flow: flow,
    hud: hud,
    menu: menu,
    summary: summary,
    onPlay: () => plays++,
    onConnectBle: () => bleConnects++,
    onRetry: () => retries++,
    motion: motionSample,
    soundOn: soundOn,
    onSoundToggle: () => soundToggles++,
    onUserGesture: () => gestures++,
    onAppActiveChanged: ({required bool active}) {},
  );
}

ScreenBindings fakeBindings() => FakeScreen().bindings;
