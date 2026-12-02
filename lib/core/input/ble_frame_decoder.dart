import 'dart:typed_data';

import '../../config/game_config.dart';
import 'ble_imu_packet_parser.dart';
import 'controller_input_source.dart';
import 'gesture_detector.dart';
import 'imu_sample.dart';

/// Turns Triki notifications into [ControllerFrame]s (D-039).
///
/// The protocol carries no timestamp or sequence number: time is the
/// notification's arrival and `seqNum` a local uint16 counter. Frames batched
/// into one notification share its arrival time. The configured tilt axis
/// becomes `ax`; Push uses the vector magnitude, so it does not depend on
/// the mapping.
final class BleFrameDecoder {
  BleFrameDecoder(InputConfig config)
    : _tiltAxis = config.bleTiltAxis,
      _tiltSign = config.bleTiltInverted ? -1 : 1,
      _detector = ImuGestureDetector(config);

  static const _seqModulus = 0x10000;

  final ImuAxis _tiltAxis;
  final int _tiltSign;
  final ImuGestureDetector _detector;
  final BleImuPacketParser _parser = const BleImuPacketParser();
  int _nextSeq = 0;

  /// Frames for [notification] in order; empty when it holds no valid frame.
  List<ControllerFrame> decode(
    Uint8List notification, {
    required int arrivalMs,
  }) => [
    for (final reading in _parser.parse(notification))
      ?_detector.process(_sample(reading, arrivalMs)),
  ];

  ImuSample _sample(TrikiImuReading r, int arrivalMs) {
    final (tilt, second, third) = switch (_tiltAxis) {
      ImuAxis.x => (r.accelX, r.accelY, r.accelZ),
      ImuAxis.y => (r.accelY, r.accelZ, r.accelX),
      ImuAxis.z => (r.accelZ, r.accelX, r.accelY),
    };
    final seq = _nextSeq;
    _nextSeq = (_nextSeq + 1) % _seqModulus;
    return ImuSample(
      timestampMs: arrivalMs,
      seqNum: seq,
      ax: _tiltSign * tilt,
      ay: second,
      az: third,
      gx: r.gyroX,
    );
  }

  /// Call on every new connection: numbering restarts and Push must be
  /// re-armed.
  void reset() {
    _detector.reset();
    _nextSeq = 0;
  }
}
