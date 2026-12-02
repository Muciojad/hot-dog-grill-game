import '../../config/config_repository.dart';
import '../../core/input/ble_link_status.dart';
import '../../core/input/input_source_selector.dart';
import '../../core/simulation/round_rules.dart';

/// Every text shown by the UI; widgets only look strings up here.
abstract final class UiStrings {
  // Start menu.
  static const String title = 'HOT-DOG\nGRILL RUSH';
  static const String play = 'PLAY';
  static const String pushToStart = 'or Push to start';

  static String best(int best) => 'BEST  $best';

  static String inputKind(InputKind kind) => switch (kind) {
    InputKind.bleController => 'CONTROLLER',
    InputKind.phoneGyro => 'PHONE TILT',
    InputKind.virtual => 'KEYS / TOUCH',
  };

  static String configSource(ConfigSource source) => switch (source) {
    ConfigSource.live => 'LIVE • RuntimeDeck',
    ConfigSource.cachedLive => 'CACHED • RuntimeDeck',
    ConfigSource.bundled => 'LOCAL',
  };

  static String menuStatus(InputKind input, ConfigSource source) =>
      '${inputKind(input)}  ·  ${configSource(source)}';

  static String bleButton(BleLinkStatus status) => switch (status) {
    BleIdle() => 'CONNECT CONTROLLER',
    BleConnecting() => 'CONNECTING…',
    BleConnected() => 'CONTROLLER CONNECTED',
    BleDisconnected() => 'RECONNECT CONTROLLER',
    BleFailed(reason: BleFailure.permissionDenied) => 'NO PERMISSION · RETRY',
    BleFailed(reason: BleFailure.notFound) => 'NOT FOUND · RETRY',
    BleFailed(reason: BleFailure.connectionFailed) => 'FAILED · RETRY',
  };

  // Run summary.
  static const String hotDogsPacked = 'HOT-DOGS PACKED';
  static const String retry = 'TAP / PUSH TO RETRY';
  static const String newRecord = 'NEW RECORD!';

  static String failReason(FailReason reason) => switch (reason) {
    FailReason.burnt => 'BURNT!',
    FailReason.undercooked => 'TOO RAW!',
    FailReason.timeout => "TIME'S UP!",
  };

  // HUD.
  static const String cookProgress = 'Wysmażenie';

  static String percent(int value) => '$value%';

  static String cookWindow(int minPercent, int maxPercent) =>
      '$minPercent% - $maxPercent%';

  // Accessibility labels.
  static const String tiltLeft = 'Tilt left';
  static const String tiltRight = 'Tilt right';
  static const String push = 'Push';

  static String sound({required bool on}) => on ? 'Sound on' : 'Sound off';
}
