import 'dart:typed_data';

import 'ble_protocol.dart';
import 'imu_sample.dart';

/// Decodes a single IMU notification packet (§3) into an [ImuSample].
final class BleImuPacketParser {
  const BleImuPacketParser();

  /// Returns `null` for packets that are not exactly
  /// [BleProtocol.imuPacketLength] bytes long.
  ImuSample? parse(Uint8List packet) {
    if (packet.length != BleProtocol.imuPacketLength) return null;
    final data = ByteData.sublistView(packet);
    double fixed(int offset) =>
        data.getInt16(offset, Endian.little) / BleProtocol.fixedPointScale;
    return ImuSample(
      ax: fixed(0),
      ay: fixed(2),
      az: fixed(4),
      gx: fixed(6),
      timestampMs: data.getUint32(8, Endian.little),
      seqNum: data.getUint16(12, Endian.little),
    );
  }
}
