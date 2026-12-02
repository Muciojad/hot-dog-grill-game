import 'package:flutter_test/flutter_test.dart';
import 'package:hot_dog_grill/config/config_repository.dart';
import 'package:hot_dog_grill/config/game_config.dart';
import 'package:hot_dog_grill/core/input/ble_link_status.dart';
import 'package:hot_dog_grill/core/input/input_source_selector.dart';
import 'package:hot_dog_grill/ui/presenters/menu_presenter.dart';

const _timeoutMs = 1000;

const _config = InputConfig(
  tiltFullScaleG: 0.5,
  tiltDeadZone: 0.05,
  tiltFilterTimeConstantMs: 80,
  pushThresholdG: 1.2,
  pushCooldownMs: 250,
  virtualTiltRampPerSec: 6,
  gyroSampleTimeoutMs: _timeoutMs,
  bleTiltAxis: ImuAxis.x,
  bleTiltInverted: false,
);

InputSourceSelector _selector({
  bool hasGyro = false,
  bool isMobile = false,
  bool bleAvailable = true,
}) => InputSourceSelector(
  InputCapabilities(
    hasGyro: hasGyro,
    isMobile: isMobile,
    bleAvailable: bleAvailable,
  ),
  _config,
);

void main() {
  late int connects;
  late int plays;

  setUp(() {
    connects = 0;
    plays = 0;
  });

  MenuPresenter menu(
    InputSourceSelector selector, {
    ConfigSource source = ConfigSource.bundled,
    bool withBle = true,
    int best = 0,
  }) {
    final presenter = MenuPresenter(
      configSource: source,
      best: best,
      selector: selector,
      onPlay: () => plays++,
      connectBle: withBle ? () async => connects++ : null,
    );
    addTearDown(presenter.dispose);
    return presenter;
  }

  test('shows every config source as loaded', () {
    for (final source in ConfigSource.values) {
      expect(
        menu(_selector(), source: source).state.value.configSource,
        source,
      );
    }
  });

  test('shows the stored best score and keeps it across refreshes', () {
    final presenter = menu(_selector(), best: 17);
    expect(presenter.state.value.best, 17);

    presenter.onBleStatus(const BleConnecting());
    expect(presenter.state.value.best, 17);
  });

  test('shows the input chosen at startup', () {
    expect(menu(_selector()).state.value.activeInput, InputKind.virtual);
    expect(
      menu(_selector(hasGyro: true, isMobile: true)).state.value.activeInput,
      InputKind.phoneGyro,
    );
  });

  test('BLE button only when the platform and the app both support it', () {
    expect(menu(_selector()).state.value.bleOffered, isTrue);
    expect(
      menu(_selector(bleAvailable: false)).state.value.bleOffered,
      isFalse,
    );
    expect(menu(_selector(), withBle: false).state.value.bleOffered, isFalse);
  });

  test('BLE button disappears once the input choice is locked', () {
    final selector = _selector();
    final presenter = menu(selector);

    selector.lock();
    presenter.advance(0.016);

    expect(presenter.state.value.bleOffered, isFalse);
    expect(presenter.state.value.bleConnectEnabled, isFalse);
  });

  test('a connected controller becomes the active input', () {
    final selector = _selector();
    final presenter = menu(selector);

    selector.onBleConnected();
    presenter.onBleStatus(const BleConnected());

    expect(presenter.state.value.activeInput, InputKind.bleController);
    expect(presenter.state.value.bleStatus, isA<BleConnected>());
  });

  test('a silent gyroscope shows the virtual fallback', () {
    final selector = _selector(hasGyro: true, isMobile: true);
    final presenter = menu(selector);

    selector.advance(_timeoutMs / 1000 + 0.1);
    presenter.advance(0.016);

    expect(presenter.state.value.activeInput, InputKind.virtual);
  });

  test('tapping connect starts one scan, not another while connecting', () {
    final presenter = menu(_selector())..connectBleTapped();
    presenter
      ..onBleStatus(const BleConnecting())
      ..connectBleTapped();

    expect(connects, 1);
  });

  test('connect is offered again after a failure or a lost link', () {
    final presenter = menu(_selector())
      ..onBleStatus(const BleFailed(BleFailure.notFound));
    expect(presenter.state.value.bleConnectEnabled, isTrue);
    presenter.connectBleTapped();

    presenter.onBleStatus(const BleDisconnected());
    expect(presenter.state.value.bleConnectEnabled, isTrue);
    presenter.connectBleTapped();

    expect(connects, 2);
  });

  test('no connect while already connected or without BLE support', () {
    menu(_selector())
      ..onBleStatus(const BleConnected())
      ..connectBleTapped();
    menu(_selector(bleAvailable: false)).connectBleTapped();

    expect(connects, 0);
  });

  test('an unchanged frame does not notify; a new failure reason does', () {
    final presenter = menu(_selector())
      ..onBleStatus(const BleFailed(BleFailure.notFound));
    var notifications = 0;
    presenter.state.addListener(() => notifications++);

    presenter
      ..advance(0.016)
      ..onBleStatus(const BleFailed(BleFailure.notFound));
    expect(notifications, 0);

    presenter.onBleStatus(const BleFailed(BleFailure.permissionDenied));
    expect(notifications, 1);
  });

  test('PLAY is forwarded to the flow', () {
    menu(_selector()).playTapped();

    expect(plays, 1);
  });
}
