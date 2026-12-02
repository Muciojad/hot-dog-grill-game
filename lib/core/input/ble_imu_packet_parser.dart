import 'dart:math' as math;
import 'dart:typed_data';

import 'ble_protocol.dart';

/// One Triki IMU frame in physical units: gyro in rad/s, accel in `g`,
/// on the device's own axes.
final class TrikiImuReading {
  const TrikiImuReading({
    required this.gyroX,
    required this.gyroY,
    required this.gyroZ,
    required this.accelX,
    required this.accelY,
    required this.accelZ,
  });

  final double gyroX;
  final double gyroY;
  final double gyroZ;
  final double accelX;
  final double accelY;
  final double accelZ;
}

/// Decodes a Triki TX notification (§3) into its frames.
final class BleImuPacketParser {
  const BleImuPacketParser();

  static const _radPerLsb = math.pi / 180 / BleProtocol.gyroLsbPerDegPerSec;

  /// Splits [notification] into [BleProtocol.frameLength]-byte frames; frames
  /// with another header and a trailing partial frame are skipped silently.
  List<TrikiImuReading> parse(Uint8List notification) {
    final data = ByteData.sublistView(notification);
    return [
      for (
        var offset = 0;
        offset + BleProtocol.frameLength <= notification.length;
        offset += BleProtocol.frameLength
      )
        if (BleProtocol.hasFrameHeaderAt(notification, offset))
          _read(data, offset),
    ];
  }

  static TrikiImuReading _read(ByteData data, int offset) {
    int raw(int field) => data.getInt16(offset + 2 + field * 2, Endian.little);
    double gyro(int field) => raw(field) * _radPerLsb;
    double accel(int field) => raw(field) / BleProtocol.accelLsbPerG;
    return TrikiImuReading(
      gyroX: gyro(0),
      gyroY: gyro(1),
      gyroZ: gyro(2),
      accelX: accel(3),
      accelY: accel(4),
      accelZ: accel(5),
    );
  }
}
