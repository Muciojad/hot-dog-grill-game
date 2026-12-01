import 'dart:typed_data';

import '../../config/game_config.dart';
import 'ble_imu_packet_parser.dart';
import 'ble_seq_tracker.dart';
import 'controller_input_source.dart';
import 'gesture_detector.dart';

/// Turns raw BLE IMU notifications into [ControllerFrame]s (D-022, D-023).
///
/// Duplicate and stale packets never reach the gesture detector, so a
/// replayed packet cannot produce a second Push. A run of
/// [InputConfig.bleStaleResyncCount] consecutive stale packets is treated as
/// a firmware reboot without disconnect: the decoder resets and accepts the
/// packet that completed the run as the first of a new session.
final class BleFrameDecoder {
  BleFrameDecoder(InputConfig config)
    : _resyncCount = config.bleStaleResyncCount,
      _detector = ImuGestureDetector(config);

  final int _resyncCount;
  final ImuGestureDetector _detector;
  final BleImuPacketParser _parser = const BleImuPacketParser();
  final BleSeqTracker _tracker = BleSeqTracker();
  int _staleRun = 0;

  /// Frame for [packet], or `null` when it is malformed, duplicate or stale.
  ControllerFrame? decode(Uint8List packet) {
    final sample = _parser.parse(packet);
    if (sample == null) return null;
    switch (_tracker.observe(sample.seqNum)) {
      case SeqFirst() || SeqInOrder():
        _staleRun = 0;
      // Neutral for the stale run: a rebooted device may repeat the last seq.
      case SeqDuplicate():
        return null;
      case SeqStale():
        if (++_staleRun < _resyncCount) return null;
        reset();
        _tracker.observe(sample.seqNum);
    }
    return _detector.process(sample);
  }

  /// Call on every new connection — the device restarts its counter and
  /// Push must be re-armed.
  void reset() {
    _tracker.reset();
    _detector.reset();
    _staleRun = 0;
  }
}
