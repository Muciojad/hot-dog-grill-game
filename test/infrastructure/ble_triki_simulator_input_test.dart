import 'dart:async';
import 'dart:typed_data';

import 'package:flutter_test/flutter_test.dart';
import 'package:hot_dog_grill/config/game_config.dart';
import 'package:hot_dog_grill/core/input/ble_protocol.dart';
import 'package:hot_dog_grill/core/input/controller_input_source.dart';
import 'package:hot_dog_grill/infrastructure/input/ble_central.dart';
import 'package:hot_dog_grill/infrastructure/input/ble_triki_simulator_input.dart';

/// No cooldown, so only arming decides Push.
const _config = InputConfig(
  tiltFullScaleG: 0.5,
  tiltDeadZone: 0.05,
  tiltFilterTimeConstantMs: 0,
  pushThresholdG: 1.2,
  pushCooldownMs: 0,
  virtualTiltRampPerSec: 6,
  gyroSampleTimeoutMs: 1000,
  bleTiltAxis: ImuAxis.x,
  bleTiltInverted: false,
);

const _device = 'triki-1';
const _oneG = 2048;
const _pushG = 3 * _oneG;

/// One Triki frame, optionally repeated in a single notification.
Uint8List _packet({int az = _oneG, int frames = 1}) {
  final data = ByteData(14)
    ..setUint8(0, 0x22)
    ..setInt16(12, az, Endian.little);
  final frame = data.buffer.asUint8List();
  return Uint8List.fromList([for (var i = 0; i < frames; i++) ...frame]);
}

/// Payload as hex, e.g. `F0 02` — records compare lists by identity.
typedef _Write = (String service, String char, String hex, bool response);

String _hex(List<int> bytes) => bytes
    .map((b) => b.toRadixString(16).padLeft(2, '0').toUpperCase())
    .join(' ');

final class _FakeCentral implements BleCentral {
  bool denyPermissions = false;
  List<BleScanHit> advertised = [const BleScanHit(_device, 'Triki-M5')];
  Object? connectError;
  Object? startError;
  Object? ledError;
  String? scannedPrefix;
  List<String>? scannedServices;
  bool scanCancelled = false;
  int connectCalls = 0;
  final calls = <String>[];
  final subscriptions = <(String, String, String)>[];
  final disconnects = <String>[];
  final writes = <_Write>[];
  final packets = StreamController<Uint8List>.broadcast();
  final link = StreamController<bool>.broadcast();
  Completer<void>? connectGate;
  Completer<void>? disconnectGate;
  bool dropLinkOnSubscribe = false;

  List<_Write> get startWrites => [
    for (final w in writes)
      if (w.$3.startsWith('20')) w,
  ];

  List<_Write> get ledWrites => [
    for (final w in writes)
      if (w.$3.startsWith('F0')) w,
  ];

  Future<void> close() => Future.wait([packets.close(), link.close()]);

  @override
  Future<void> requestPermissions() async {
    if (denyPermissions) throw StateError('denied');
  }

  @override
  Stream<BleScanHit> scanByNamePrefix(
    String namePrefix, {
    required List<String> services,
  }) {
    scannedPrefix = namePrefix;
    scannedServices = services;
    late final StreamController<BleScanHit> c;
    c = StreamController<BleScanHit>(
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
    calls.add('connect');
    await connectGate?.future;
    if (connectError case final e?) throw e;
  }

  @override
  Future<void> subscribe(String deviceId, String service, String char) async {
    calls.add('subscribe');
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
  Future<void> write(
    String deviceId,
    String service,
    String char,
    Uint8List value, {
    required bool withResponse,
  }) async {
    final isLed = value.length == 2;
    calls.add(isLed ? 'led' : 'start');
    final error = isLed ? ledError : startError;
    if (error != null) throw error;
    writes.add((service, char, _hex(value), withResponse));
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
  late int nowMs;

  setUp(() {
    central = _FakeCentral();
    nowMs = 0;
    input = BleTrikiSimulatorInput(
      _config,
      central: central,
      scanTimeout: const Duration(milliseconds: 20),
      connectTimeout: const Duration(seconds: 1),
      nowMs: () => nowMs,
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
    test(
      'scans by the Triki name prefix with NUS as an optional service',
      () async {
        expect(await input.connect(), isA<BleConnected>());
        expect(input.status, isA<BleConnected>());
        expect(central.scannedPrefix, 'Triki');
        expect(central.scannedServices, [BleProtocol.serviceUuid]);
        expect(central.scanCancelled, isTrue, reason: 'scan stops on a match');
      },
    );

    test('subscribes to TX, then writes the start command to RX', () async {
      await input.connect();
      expect(central.calls, ['connect', 'subscribe', 'start']);
      expect(central.subscriptions.single, (
        _device,
        BleProtocol.serviceUuid,
        BleProtocol.txCharUuid,
      ));
      expect(central.startWrites.single, (
        BleProtocol.serviceUuid,
        BleProtocol.rxCharUuid,
        '20 10 00 D0 07 68 00 03',
        true,
      ));
    });

    test(
      'rejected start command → connectionFailed and the link is released',
      () async {
        central.startError = StateError('write not permitted');
        expect(
          await input.connect(),
          const BleFailed(BleFailure.connectionFailed),
        );
        expect(central.disconnects, [_device]);
        await send(_packet());
        expect(frames, isEmpty);
      },
    );

    test('denied permissions → permissionDenied, no scan', () async {
      central.denyPermissions = true;
      expect(
        await input.connect(),
        const BleFailed(BleFailure.permissionDenied),
      );
      expect(central.scannedPrefix, isNull);
    });

    test(
      'no device before the scan timeout → notFound, scan stopped',
      () async {
        central.advertised = [];
        expect(await input.connect(), const BleFailed(BleFailure.notFound));
        expect(central.scanCancelled, isTrue);
        expect(central.connectCalls, 0);
      },
    );

    test(
      'connection error → connectionFailed and the link is released',
      () async {
        central.connectError = StateError('gatt 133');
        expect(
          await input.connect(),
          const BleFailed(BleFailure.connectionFailed),
        );
        expect(central.disconnects, [_device]);
        expect(central.startWrites, isEmpty);
      },
    );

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

    test(
      'dispose during connect releases the link and emits nothing',
      () async {
        central.connectGate = Completer<void>();
        final attempt = input.connect();
        await pumpEventQueue();
        await input.dispose();
        central.connectGate!.complete();
        expect(await attempt, isA<BleFailed>());
        expect(central.disconnects, contains(_device));
        expect(central.packets.hasListener, isFalse);
        expect(central.link.hasListener, isFalse);
      },
    );

    test(
      'link drop during setup fails the attempt, not BleConnected',
      () async {
        central.dropLinkOnSubscribe = true;
        expect(
          await input.connect(),
          const BleFailed(BleFailure.connectionFailed),
        );
        expect(central.packets.hasListener, isFalse);
      },
    );
  });

  group('frames', () {
    setUp(() => input.connect());

    test(
      'notification becomes a frame stamped with its arrival time',
      () async {
        nowMs = 1500;
        await send(_packet());
        expect(frames.single.timestampMs, 1500);
        expect(frames.single.az, 1.0);
      },
    );

    test('two frames in one notification become two frames', () async {
      await send(_packet(frames: 2));
      expect(frames.map((f) => f.seqNum), [0, 1]);
    });

    test('link loss → Disconnected, later packets ignored', () async {
      central.link.add(false);
      await pumpEventQueue();
      expect(input.status, isA<BleDisconnected>());
      await send(_packet());
      expect(frames, isEmpty);
    });

    test(
      'reconnect resends the start command and resets numbering and Push',
      () async {
        await send(_packet(frames: 2));
        central.link.add(false);
        await pumpEventQueue();
        expect(await input.connect(), isA<BleConnected>());
        expect(central.startWrites, hasLength(2));
        await send(_packet(az: _pushG));
        expect(frames.last.seqNum, 0);
        expect(frames.last.isPushTriggered, isFalse);
      },
    );

    test('reconnect waits for a slow close and keeps its own link', () async {
      central.disconnectGate = Completer<void>();
      central.link.add(false);
      await pumpEventQueue();
      final reconnect = input.connect();
      await pumpEventQueue();
      expect(central.connectCalls, 1, reason: 'waits for the old close');
      central.disconnectGate!.complete();
      expect(await reconnect, isA<BleConnected>());
      await send(_packet());
      expect(frames, hasLength(1));
    });
  });

  group('LED', () {
    test('ignored when not connected', () async {
      await input.sendHapticOrLedState(ControllerFeedbackState.cooking);
      expect(central.writes, isEmpty);
    });

    test(
      'Triki-M5 gets F0+state on RX without response, skipping repeats',
      () async {
        await input.connect();
        await input.sendHapticOrLedState(ControllerFeedbackState.cooking);
        await input.sendHapticOrLedState(ControllerFeedbackState.cooking);
        await input.sendHapticOrLedState(ControllerFeedbackState.sweetSpot);
        expect(central.ledWrites, [
          (BleProtocol.serviceUuid, BleProtocol.rxCharUuid, 'F0 01', false),
          (BleProtocol.serviceUuid, BleProtocol.rxCharUuid, 'F0 02', false),
        ]);
      },
    );

    for (final name in ['Triki', 'Triki-1A2B', null]) {
      test(
        'original Triki ("$name") gets nothing but the start command',
        () async {
          central.advertised = [BleScanHit(_device, name)];
          await input.connect();
          for (final state in ControllerFeedbackState.values) {
            await input.sendHapticOrLedState(state);
          }
          expect(central.writes, hasLength(1));
          expect(central.startWrites, hasLength(1));
        },
      );
    }

    test('a failed write is swallowed and retried on the next call', () async {
      await input.connect();
      central.ledError = StateError('busy');
      await input.sendHapticOrLedState(ControllerFeedbackState.dangerOrBurnt);
      central.ledError = null;
      await input.sendHapticOrLedState(ControllerFeedbackState.dangerOrBurnt);
      expect(central.ledWrites.single.$3, 'F0 03');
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
