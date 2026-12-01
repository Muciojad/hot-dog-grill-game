import 'dart:typed_data';

import 'controller_input_source.dart';

/// GATT contract shared with the M5Stack firmware (§3) — change both sides together.
abstract final class BleProtocol {
  static const serviceUuid = '4b74e95b-123f-48e5-966d-56184d5df9c7';
  static const imuNotifyCharUuid = '0f473ccd-f19b-42ca-9e10-aaa9b707db9c';
  static const ledWriteCharUuid = '3804e106-459e-4e90-8df5-660d9a3af90c';

  /// int16 ax, ay, az, gx · uint32 timestampMs · uint16 seqNum, little-endian.
  static const imuPacketLength = 14;

  /// Fixed-point scale of the int16 fields: raw / 1000 = g or rad/s.
  static const fixedPointScale = 1000.0;

  /// One-byte LED payload. Explicit codes, so reordering the enum cannot
  /// silently change the wire format.
  static Uint8List encodeLedState(ControllerFeedbackState state) =>
      Uint8List.fromList([
        switch (state) {
          ControllerFeedbackState.idle => 0,
          ControllerFeedbackState.cooking => 1,
          ControllerFeedbackState.sweetSpot => 2,
          ControllerFeedbackState.dangerOrBurnt => 3,
        },
      ]);
}
