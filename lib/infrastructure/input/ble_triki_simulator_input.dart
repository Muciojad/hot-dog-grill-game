import 'dart:async';

import 'package:flutter/foundation.dart';

import '../../config/game_config.dart';
import '../../core/input/ble_frame_decoder.dart';
import '../../core/input/ble_link_status.dart';
import '../../core/input/ble_protocol.dart';
import '../../core/input/controller_input_source.dart';
import 'ble_central.dart';

export '../../core/input/ble_link_status.dart';

/// Żabka Triki, or the M5Stack Triki-mimic, as a controller (§3 item 1).
///
/// [connect] scans for names starting with [BleProtocol.deviceNamePrefix]
/// and takes the first match. [scanTimeout] also bounds the Web device
/// chooser, so it must leave the player time to pick. [nowMs] is a monotonic
/// clock stamping notifications, as the protocol carries no time.
final class BleTrikiSimulatorInput implements ControllerInputSource {
  BleTrikiSimulatorInput(
    InputConfig config, {
    required this._central,
    required this._scanTimeout,
    required this._connectTimeout,
    int Function()? nowMs,
  }) : _decoder = BleFrameDecoder(config),
       _nowMs = nowMs ?? _stopwatchClock();

  static int Function() _stopwatchClock() {
    final stopwatch = Stopwatch()..start();
    return () => stopwatch.elapsedMilliseconds;
  }

  final BleCentral _central;
  final Duration _scanTimeout;
  final Duration _connectTimeout;
  final int Function() _nowMs;
  final BleFrameDecoder _decoder;
  final StreamController<ControllerFrame> _frames =
      StreamController<ControllerFrame>.broadcast();
  final StreamController<BleLinkStatus> _statuses =
      StreamController<BleLinkStatus>.broadcast();

  BleLinkStatus _status = const BleIdle();
  Future<BleLinkStatus>? _pendingConnect;
  String? _deviceId;
  bool _ledCapable = false;
  StreamSubscription<Uint8List>? _valueSub;
  StreamSubscription<bool>? _linkSub;
  ControllerFeedbackState? _lastLed;
  Future<void> _closing = Future.value();
  bool _linkDropped = false;
  bool _disposed = false;

  @override
  Stream<ControllerFrame> get frames => _frames.stream;

  BleLinkStatus get status => _status;

  Stream<BleLinkStatus> get statusChanges => _statuses.stream;

  /// Concurrent calls share one attempt; resolves to [BleConnected] or
  /// [BleFailed].
  Future<BleLinkStatus> connect() => _pendingConnect ??= _connect()
      .whenComplete(() => _pendingConnect = null);

  Future<BleLinkStatus> _connect() async {
    if (_disposed || _status is BleConnected) return _status;
    _setStatus(const BleConnecting());
    await _closing;
    try {
      await _central.requestPermissions();
    } on Object catch (e) {
      return _fail(BleFailure.permissionDenied, e);
    }
    final device = await _findDevice();
    if (device == null) return _fail(BleFailure.notFound, 'no device');
    try {
      await _open(device);
    } on Object catch (e) {
      await _close(device.deviceId);
      return _fail(BleFailure.connectionFailed, e);
    }
    return _setStatus(const BleConnected());
  }

  Future<BleScanHit?> _findDevice() async {
    try {
      return await _central
          .scanByNamePrefix(
            BleProtocol.deviceNamePrefix,
            services: const [BleProtocol.serviceUuid],
          )
          .timeout(_scanTimeout)
          .first;
    } on Object catch (e) {
      debugPrint('BLE scan ended without a device: $e');
      return null;
    }
  }

  /// The link is watched before connecting, so a drop during setup fails the
  /// attempt instead of reporting a dead link as connected. The start command
  /// is written with a response, so a device that rejects it fails the
  /// attempt instead of staying connected and silent.
  Future<void> _open(BleScanHit device) async {
    final deviceId = device.deviceId;
    _linkDropped = false;
    _ensureAlive();
    _deviceId = deviceId;
    _ledCapable = BleProtocol.supportsLed(device.name);
    _linkSub = _central.connection(deviceId).listen((up) {
      if (!up) _onLinkDown();
    });
    await _central.connect(deviceId, timeout: _connectTimeout);
    _ensureAlive();
    _decoder.reset();
    _lastLed = null;
    _valueSub = _central
        .values(deviceId, BleProtocol.txCharUuid)
        .listen(_onPacket);
    await _central.subscribe(
      deviceId,
      BleProtocol.serviceUuid,
      BleProtocol.txCharUuid,
    );
    _ensureAlive();
    await _central.write(
      deviceId,
      BleProtocol.serviceUuid,
      BleProtocol.rxCharUuid,
      BleProtocol.startStreamingCommand,
      withResponse: true,
    );
    _ensureAlive();
  }

  void _ensureAlive() {
    if (_disposed) throw StateError('disposed while connecting');
    if (_linkDropped) throw StateError('link dropped while connecting');
  }

  void _onPacket(Uint8List packet) {
    if (_disposed) return;
    _decoder.decode(packet, arrivalMs: _nowMs()).forEach(_frames.add);
  }

  void _onLinkDown() {
    _linkDropped = true;
    if (_status is! BleConnected) return;
    _setStatus(const BleDisconnected());
    _closing = _close();
  }

  /// Cancels the link subscriptions and disconnects [deviceId] (default: the
  /// current one); errors are irrelevant because the link is abandoned anyway.
  /// Fields are cleared before awaiting, so a reconnect cannot lose its own.
  Future<void> _close([String? deviceId]) async {
    deviceId ??= _deviceId;
    final cancels = [?_valueSub?.cancel(), ?_linkSub?.cancel()];
    _deviceId = null;
    _valueSub = null;
    _linkSub = null;
    await Future.wait(cancels);
    if (deviceId == null) return;
    try {
      await _central.disconnect(deviceId);
    } on Object catch (e) {
      debugPrint('BLE disconnect failed: $e');
    }
  }

  BleLinkStatus _fail(BleFailure reason, Object cause) {
    debugPrint('BLE connect failed ($reason): $cause');
    return _setStatus(BleFailed(reason));
  }

  BleLinkStatus _setStatus(BleLinkStatus status) {
    _status = status;
    if (!_disposed) _statuses.add(status);
    return status;
  }

  /// Only the Triki-mimic gets LED commands — the original Triki's command
  /// set beyond the start command is unknown (D-039). Skips repeated states
  /// so the game can call this every tick without flooding the GATT queue. A
  /// failed write is retried on the next call.
  @override
  Future<void> sendHapticOrLedState(ControllerFeedbackState state) async {
    final deviceId = _deviceId;
    if (deviceId == null ||
        !_ledCapable ||
        _status is! BleConnected ||
        state == _lastLed) {
      return;
    }
    _lastLed = state;
    try {
      await _central.write(
        deviceId,
        BleProtocol.serviceUuid,
        BleProtocol.rxCharUuid,
        BleProtocol.encodeLedState(state),
        withResponse: false,
      );
    } on Object catch (e) {
      if (_lastLed == state) _lastLed = null;
      debugPrint('BLE LED write failed: $e');
    }
  }

  @override
  Future<void> dispose() async {
    if (_disposed) return;
    _disposed = true;
    await _close();
    await Future.wait([_frames.close(), _statuses.close()]);
  }
}
