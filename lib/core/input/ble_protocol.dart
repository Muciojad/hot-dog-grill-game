import 'dart:typed_data';

import 'controller_input_source.dart';

/// Żabka Triki BLE protocol (§3, D-039), also spoken by the M5Stack
/// Triki-mimic firmware — change both sides together.
abstract final class BleProtocol {
  /// Nordic UART Service.
  static const serviceUuid = '6e400001-b5a3-f393-e0a9-e50e24dcca9e';

  /// Commands to the device (write).
  static const rxCharUuid = '6e400002-b5a3-f393-e0a9-e50e24dcca9e';

  /// IMU frames from the device (notify).
  static const txCharUuid = '6e400003-b5a3-f393-e0a9-e50e24dcca9e';

  /// The original Triki may not advertise the service, so devices are
  /// found by name.
  static const deviceNamePrefix = 'Triki';

  /// Only our firmware understands the LED extension.
  static const ledCapableNamePrefix = 'Triki-M5';

  /// Written to RX after subscribing; the device streams nothing before it.
  /// A fresh copy each time, so no caller can corrupt it.
  static Uint8List get startStreamingCommand => Uint8List.fromList(const [
    0x20, 0x10, 0x00, 0xD0, 0x07, 0x68, 0x00, 0x03, //
  ]);

  /// `22 00` + int16 LE gyroX, gyroY, gyroZ, accelX, accelY, accelZ.
  static const frameLength = 14;
  static const _frameHeader0 = 0x22;
  static const _frameHeader1 = 0x00;

  static bool hasFrameHeaderAt(Uint8List bytes, int offset) =>
      bytes[offset] == _frameHeader0 && bytes[offset + 1] == _frameHeader1;

  static const accelLsbPerG = 2048.0;
  static const gyroLsbPerDegPerSec = 131.0;

  static const _ledOpcode = 0xF0;

  static bool supportsLed(String? deviceName) =>
      deviceName?.startsWith(ledCapableNamePrefix) ?? false;

  /// Two-byte LED payload. Explicit codes, so reordering the enum cannot
  /// silently change the wire format.
  static Uint8List encodeLedState(ControllerFeedbackState state) =>
      Uint8List.fromList([
        _ledOpcode,
        switch (state) {
          ControllerFeedbackState.idle => 0,
          ControllerFeedbackState.cooking => 1,
          ControllerFeedbackState.sweetSpot => 2,
          ControllerFeedbackState.dangerOrBurnt => 3,
        },
      ]);
}
