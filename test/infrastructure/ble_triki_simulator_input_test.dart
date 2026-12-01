import 'dart:async';
import 'dart:typed_data';

import 'package:flutter_test/flutter_test.dart';
import 'package:hot_dog_grill/config/game_config.dart';
import 'package:hot_dog_grill/core/input/ble_protocol.dart';
import 'package:hot_dog_grill/core/input/controller_input_source.dart';
import 'package:hot_dog_grill/infrastructure/input/ble_central.dart';
import 'package:hot_dog_grill/infrastructure/input/ble_triki_simulator_input.dart';

/// No cooldown, so only arming and seq filtering decide Push.
const _config = InputConfig(
  tiltFullScaleG: 0.5,
  tiltDeadZone: 0.05,
  tiltFilterTimeConstantMs: 0,
  pushThresholdG: 1.2,
  pushCooldownMs: 0,
  virtualTiltRampPerSec: 6,
  gyroSampleTimeoutMs: 1000,
  bleStaleResyncCount: 25,
);

const _device = 'm5-atom';
const _pushAz = 3000;

Uint8List _packet(int seqNum, {int az = 1000}) {
  final data = ByteData(14)
    ..setInt16(4, az, Endian.little)
    ..setUint32(8, seqNum * 20, Endian.little)
    ..setUint16(12, seqNum, Endian.little);
  return data.buffer.asUint8List();
}

final class _FakeCentral implements BleCentral {
  bool denyPermissions = false;
  List<String> advertised = [_device];
  Object? connectError;
  Object? writeError;
  String? scannedService;
  bool scanCancelled = false;
  int connectCalls = 0;
  final subscriptions = <(String, String, String)>[];
  final disconnects = <String>[];
  /// The LED payload is exactly one byte; `single` fails otherwise.
  final writes = <(String, String, int)>[];
  final packets = StreamController<Uint8List>.broadcast();
  final link = StreamController<bool>.broadcast();
  Completer<void>? connectGate;
  Completer<void>? disconnectGate;
  bool dropLinkOnSubscribe = false;

  Future<void> close() => Future.wait([packets.close(), link.close()]);

  @override
  Future<void> requestPermissions() async {
    if (denyPermissions) throw StateError('denied');
  }

  @override
  Stream<String> scanForService(String serviceUuid) {
    scannedService = serviceUuid;
    late final StreamController<String> c;
    c = StreamController<String>(
      onListen: () => advertised.forEach(c.add),
      onCancel: () {
        scanCancelled = true;
        return c.close();
      },
    );
    return c.stream;
  }

  @override
  Future<void> connect(String deviceId, {required Duration timeout}) async {
    connectCalls++;
    await connectGate?.future;
    if (connectError case final e?) throw e;
  }

  @override
  Future<void> subscribe(String deviceId, String service, String char) async {
    subscriptions.add((deviceId, service, char));
    if (dropLinkOnSubscribe) {
      link.add(false);
      await pumpEventQueue();
    }
  }

  @override
  Stream<Uint8List> values(String deviceId, String char) => packets.stream;

  @override
  Stream<bool> connection(String deviceId) => link.stream;

  @override
  Future<void> writeWithoutResponse(
    String deviceId,
    String service,
    String char,
    Uint8List value,
  ) async {
    if (writeError case final e?) throw e;
    writes.add((service, char, value.single));
  }

  @override
  Future<void> disconnect(String deviceId) async {
    disconnects.add(deviceId);
    await disconnectGate?.future;
  }
}

void main() {
  late _FakeCentral central;
  late BleTrikiSimulatorInput input;
  late List<ControllerFrame> frames;

  setUp(() {
    central = _FakeCentral();
    input = BleTrikiSimulatorInput(
      _config,
      central: central,
      scanTimeout: const Duration(milliseconds: 20),
      connectTimeout: const Duration(seconds: 1),
    );
    frames = [];
    input.frames.listen(frames.add);
  });

  tearDown(() async {
    await input.dispose();
    await central.close();
  });

  Future<void> send(Uint8List packet) async {
    central.packets.add(packet);
    await pumpEventQueue();
  }

  group('connect', () {
    test('scans for our service, connects and subscribes to IMU notify', () async {
      expect(await input.connect(), isA<BleConnected>());
      expect(input.status, isA<BleConnected>());
      expect(central.scannedService, BleProtocol.serviceUuid);
      expect(central.scanCancelled, isTrue, reason: 'scan stops on a match');
      expect(central.subscriptions.single, (
        _device,
        BleProtocol.serviceUuid,
        BleProtocol.imuNotifyCharUuid,
      ));
    });

    test('denied permissions → permissionDenied, no scan', () async {
      central.denyPermissions = true;
      expect(await input.connect(), const BleFailed(BleFailure.permissionDenied));
      expect(central.scannedService, isNull);
    });

    test('no device before the scan timeout → notFound, scan stopped', () async {
      central.advertised = [];
      expect(await input.connect(), const BleFailed(BleFailure.notFound));
      expect(central.scanCancelled, isTrue);
      expect(central.connectCalls, 0);
    });

    test('connection error → connectionFailed and the link is released', () async {
      central.connectError = StateError('gatt 133');
      expect(await input.connect(), const BleFailed(BleFailure.connectionFailed));
      expect(central.disconnects, [_device]);
      await send(_packet(1));
      expect(frames, isEmpty);
    });

    test('concurrent connect calls share one attempt', () async {
      central.connectGate = Completer<void>();
      final first = input.connect();
      final second = input.connect();
      expect(input.status, isA<BleConnecting>());
      central.connectGate!.complete();
      expect(await first, isA<BleConnected>());
      expect(await second, isA<BleConnected>());
      expect(central.connectCalls, 1);
    });

    test('dispose during connect releases the link and emits nothing', () async {
      central.connectGate = Completer<void>();
      final attempt = input.connect();
      await pumpEventQueue();
      await input.dispose();
      central.connectGate!.complete();
      expect(await attempt, isA<BleFailed>());
      expect(central.disconnects, contains(_device));
      expect(central.packets.hasListener, isFalse);
      expect(central.link.hasListener, isFalse);
    });

    test('link drop during setup fails the attempt, not BleConnected', () async {
      central.dropLinkOnSubscribe = true;
      expect(await input.connect(), const BleFailed(BleFailure.connectionFailed));
      expect(central.packets.hasListener, isFalse);
    });
  });

  group('frames', () {
    setUp(() => input.connect());

    test('notify packet becomes a frame', () async {
      await send(_packet(5));
      expect(frames.single.seqNum, 5);
    });

    test('duplicate packet does not produce a second Push', () async {
      await send(_packet(1));
      await send(_packet(2, az: _pushAz));
      await send(_packet(2));
      await send(_packet(3, az: _pushAz));
      expect(frames.map((f) => f.isPushTriggered), [false, true, false]);
    });

    test('link loss → Disconnected, later packets ignored', () async {
      central.link.add(false);
      await pumpEventQueue();
      expect(input.status, isA<BleDisconnected>());
      await send(_packet(1));
      expect(frames, isEmpty);
    });

    test('reconnect resets seq tracking and Push arming', () async {
      await send(_packet(1000));
      central.link.add(false);
      await pumpEventQueue();
      expect(await input.connect(), isA<BleConnected>());
      await send(_packet(0, az: _pushAz));
      expect(frames.last.seqNum, 0);
      expect(frames.last.isPushTriggered, isFalse);
    });

    test('reconnect waits for a slow close and keeps its own link', () async {
      central.disconnectGate = Completer<void>();
      central.link.add(false);
      await pumpEventQueue();
      final reconnect = input.connect();
      await pumpEventQueue();
      expect(central.connectCalls, 1, reason: 'waits for the old close');
      central.disconnectGate!.complete();
      expect(await reconnect, isA<BleConnected>());
      await send(_packet(7));
      expect(frames.single.seqNum, 7);
    });
  });

  group('LED', () {
    test('ignored when not connected', () async {
      await input.sendHapticOrLedState(ControllerFeedbackState.cooking);
      expect(central.writes, isEmpty);
    });

    test('writes the encoded state, skipping repeats', () async {
      await input.connect();
      await input.sendHapticOrLedState(ControllerFeedbackState.cooking);
      await input.sendHapticOrLedState(ControllerFeedbackState.cooking);
      await input.sendHapticOrLedState(ControllerFeedbackState.sweetSpot);
      expect(central.writes, [
        (BleProtocol.serviceUuid, BleProtocol.ledWriteCharUuid, 1),
        (BleProtocol.serviceUuid, BleProtocol.ledWriteCharUuid, 2),
      ]);
    });

    test('a failed write is swallowed and retried on the next call', () async {
      await input.connect();
      central.writeError = StateError('busy');
      await input.sendHapticOrLedState(ControllerFeedbackState.dangerOrBurnt);
      central.writeError = null;
      await input.sendHapticOrLedState(ControllerFeedbackState.dangerOrBurnt);
      expect(central.writes.single.$3, 3);
    });
  });

  test('dispose disconnects once and closes the frame stream', () async {
    await input.connect();
    final done = expectLater(input.frames, emitsDone);
    await input.dispose();
    await input.dispose();
    await done;
    expect(central.disconnects, [_device]);
  });
}
