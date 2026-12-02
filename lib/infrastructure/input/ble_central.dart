import 'dart:async';
import 'dart:typed_data';

import 'package:universal_ble/universal_ble.dart';

/// A device found by a scan; [name] may be missing from the advertisement.
final class BleScanHit {
  const BleScanHit(this.deviceId, this.name);

  final String deviceId;
  final String? name;
}

/// Minimal BLE central operations used by the controller input — a seam over
/// the static `UniversalBle` API so the connection flow can be tested.
abstract interface class BleCentral {
  /// Throws when the user denies the Bluetooth permissions.
  Future<void> requestPermissions();

  /// Devices whose name starts with [namePrefix]; cancelling the subscription
  /// stops the scan. [services] must list every service opened later — Web
  /// Bluetooth refuses access to services left out of the request. On Web
  /// this opens the browser's device chooser; dismissing it surfaces as a
  /// stream error.
  Stream<BleScanHit> scanByNamePrefix(
    String namePrefix, {
    required List<String> services,
  });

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

  Future<void> write(
    String deviceId,
    String serviceUuid,
    String characteristicUuid,
    Uint8List value, {
    required bool withResponse,
  });

  Future<void> disconnect(String deviceId);
}

final class UniversalBleCentral implements BleCentral {
  const UniversalBleCentral();

  @override
  Future<void> requestPermissions() => UniversalBle.requestPermissions();

  @override
  Stream<BleScanHit> scanByNamePrefix(
    String namePrefix, {
    required List<String> services,
  }) {
    late final StreamController<BleScanHit> controller;
    controller = StreamController<BleScanHit>(
      onListen: () {
        // A duplicate hit may land after `.first` already closed the stream.
        UniversalBle.onScanResult = (device) {
          if (!controller.isClosed) {
            controller.add(BleScanHit(device.deviceId, device.name));
          }
        };
        // On Web the chooser may reject after the scan was already cancelled.
        UniversalBle.startScan(
          scanFilter: ScanFilter(withNamePrefix: [namePrefix]),
          platformConfig: PlatformConfig(
            web: WebOptions(optionalServices: services),
          ),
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
  Future<void> write(
    String deviceId,
    String serviceUuid,
    String characteristicUuid,
    Uint8List value, {
    required bool withResponse,
  }) => UniversalBle.write(
    deviceId,
    serviceUuid,
    characteristicUuid,
    value,
    withoutResponse: !withResponse,
  );

  @override
  Future<void> disconnect(String deviceId) =>
      UniversalBle.disconnect(deviceId);
}
