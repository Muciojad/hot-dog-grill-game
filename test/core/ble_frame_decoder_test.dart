import 'dart:typed_data';

import 'package:flutter_test/flutter_test.dart';
import 'package:hot_dog_grill/config/game_config.dart';
import 'package:hot_dog_grill/core/input/ble_frame_decoder.dart';

const _resyncCount = 3;

/// No cooldown and no filter, so only arming and seq filtering decide Push.
const _config = InputConfig(
  tiltFullScaleG: 0.5,
  tiltDeadZone: 0.05,
  tiltFilterTimeConstantMs: 0,
  pushThresholdG: 1.2,
  pushCooldownMs: 0,
  virtualTiltRampPerSec: 6,
  gyroSampleTimeoutMs: 1000,
  bleStaleResyncCount: _resyncCount,
);

const _restAz = 1000;
const _pushAz = 3000;

Uint8List _packet(int seqNum, {int az = _restAz, int ax = 0, int? t}) {
  final data = ByteData(14)
    ..setInt16(0, ax, Endian.little)
    ..setInt16(4, az, Endian.little)
    ..setUint32(8, t ?? seqNum * 20, Endian.little)
    ..setUint16(12, seqNum, Endian.little);
  return data.buffer.asUint8List();
}

void main() {
  late BleFrameDecoder decoder;

  setUp(() => decoder = BleFrameDecoder(_config));

  group('BleFrameDecoder', () {
    test('valid packet yields a frame with parsed values', () {
      final frame = decoder.decode(_packet(7, ax: 250, t: 1234))!;
      expect(frame.seqNum, 7);
      expect(frame.timestampMs, 1234);
      expect(frame.ax, 0.25);
      expect(frame.az, 1.0);
    });

    test('malformed packet → null and does not move the sequence', () {
      decoder.decode(_packet(10));
      final full = _packet(11);
      expect(decoder.decode(Uint8List.sublistView(full, 0, 13)), isNull);
      expect(decoder.decode(Uint8List(15)), isNull);
      expect(decoder.decode(full), isNotNull);
    });

    test('duplicate seq → null and never reaches the detector', () {
      decoder.decode(_packet(1));
      expect(decoder.decode(_packet(2, az: _pushAz))!.isPushTriggered, isTrue);
      expect(decoder.decode(_packet(2)), isNull);
      // The duplicate's rest reading would have re-armed Push.
      expect(decoder.decode(_packet(3, az: _pushAz))!.isPushTriggered, isFalse);
    });

    test('replayed push packet behind the last one → null, no second Push', () {
      decoder.decode(_packet(1));
      expect(decoder.decode(_packet(2, az: _pushAz))!.isPushTriggered, isTrue);
      decoder.decode(_packet(3));
      expect(decoder.decode(_packet(2, az: _pushAz)), isNull);
    });

    test('gap in seq is accepted', () {
      decoder.decode(_packet(10));
      expect(decoder.decode(_packet(20))?.seqNum, 20);
    });

    test('seq wrap 65535 → 0 is in order', () {
      decoder.decode(_packet(65535));
      expect(decoder.decode(_packet(0))?.seqNum, 0);
    });

    test('stale run shorter than the threshold is reset by an in-order packet', () {
      decoder.decode(_packet(1000));
      for (var i = 0; i < _resyncCount - 1; i++) {
        expect(decoder.decode(_packet(i)), isNull);
      }
      expect(decoder.decode(_packet(1001)), isNotNull);
      for (var i = 0; i < _resyncCount - 1; i++) {
        expect(decoder.decode(_packet(i)), isNull);
      }
    });

    test('threshold of consecutive stale packets resyncs on the last one', () {
      decoder.decode(_packet(1000));
      for (var i = 0; i < _resyncCount - 1; i++) {
        expect(decoder.decode(_packet(i)), isNull);
      }
      final resynced = decoder.decode(_packet(_resyncCount - 1, az: _pushAz));
      expect(resynced?.seqNum, _resyncCount - 1);
      expect(resynced!.isPushTriggered, isFalse, reason: 'Push must re-arm');
      expect(decoder.decode(_packet(_resyncCount))?.seqNum, _resyncCount);
    });

    test('duplicate inside a stale run neither breaks nor extends it', () {
      decoder.decode(_packet(1000));
      for (var i = 0; i < _resyncCount - 1; i++) {
        expect(decoder.decode(_packet(i)), isNull);
      }
      expect(decoder.decode(_packet(1000)), isNull);
      expect(decoder.decode(_packet(_resyncCount - 1)), isNotNull);
    });

    test('reset() accepts a lower seq and requires Push re-arming', () {
      decoder.decode(_packet(1000));
      decoder.reset();
      final first = decoder.decode(_packet(0, az: _pushAz));
      expect(first, isNotNull);
      expect(first!.isPushTriggered, isFalse);
      decoder.decode(_packet(1));
      expect(decoder.decode(_packet(2, az: _pushAz))!.isPushTriggered, isTrue);
    });
  });
}
