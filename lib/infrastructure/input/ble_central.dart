import 'dart:async';
import 'dart:typed_data';

import 'package:universal_ble/universal_ble.dart';

/// Minimal BLE central operations used by the controller input — a seam over
/// the static `UniversalBle` API so the connection flow can be tested.
abstract interface class BleCentral {
  /// Throws when the user denies the Bluetooth permissions.
  Future<void> requestPermissions();

  /// Device ids advertising [serviceUuid]; cancelling the subscription stops
  /// the scan. On Web this opens the browser's device chooser — dismissing it
  /// surfaces as a stream error.
  Stream<String> scanForService(String serviceUuid);

  Future<void> connect(String deviceId, {required Duration timeout});

  /// Discovers services and enables notifications of [characteristicUuid].
  Future<void> subscribe(
    String deviceId,
    String serviceUuid,
    String characteristicUuid,
  );

  Stream<Uint8List> values(String deviceId, String characteristicUuid);

  /// `false` when the link drops.
  Stream<bool> connection(String deviceId);

  Future<void> writeWithoutResponse(
    String deviceId,
    String serviceUuid,
    String characteristicUuid,
    Uint8List value,
  );

  Future<void> disconnect(String deviceId);
}

final class UniversalBleCentral implements BleCentral {
  const UniversalBleCentral();

  @override
  Future<void> requestPermissions() => UniversalBle.requestPermissions();

  @override
  Stream<String> scanForService(String serviceUuid) {
    late final StreamController<String> controller;
    controller = StreamController<String>(
      onListen: () {
        UniversalBle.onScanResult = (device) => controller.add(device.deviceId);
        // On Web the chooser may reject after the scan was already cancelled.
        UniversalBle.startScan(
          scanFilter: ScanFilter(withServices: [serviceUuid]),
        ).catchError((Object e) {
          if (!controller.isClosed) controller.addError(e);
        });
      },
      onCancel: () async {
        UniversalBle.onScanResult = null;
        try {
          await UniversalBle.stopScan();
        } on Object catch (_) {
          // The scan is abandoned either way.
        }
        // Awaiting close() inside its own cancel would deadlock.
        unawaited(controller.close());
      },
    );
    return controller.stream;
  }

  @override
  Future<void> connect(String deviceId, {required Duration timeout}) =>
      UniversalBle.connect(deviceId, timeout: timeout);

  @override
  Future<void> subscribe(
    String deviceId,
    String serviceUuid,
    String characteristicUuid,
  ) async {
    await UniversalBle.discoverServices(deviceId);
    await UniversalBle.subscribeNotifications(
      deviceId,
      serviceUuid,
      characteristicUuid,
    );
  }

  @override
  Stream<Uint8List> values(String deviceId, String characteristicUuid) =>
      UniversalBle.characteristicValueStream(deviceId, characteristicUuid);

  @override
  Stream<bool> connection(String deviceId) =>
      UniversalBle.connectionStream(deviceId);

  @override
  Future<void> writeWithoutResponse(
    String deviceId,
    String serviceUuid,
    String characteristicUuid,
    Uint8List value,
  ) => UniversalBle.write(
    deviceId,
    serviceUuid,
    characteristicUuid,
    value,
    withoutResponse: true,
  );

  @override
  Future<void> disconnect(String deviceId) =>
      UniversalBle.disconnect(deviceId);
}
