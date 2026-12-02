import 'package:flutter/foundation.dart';
import 'package:universal_ble/universal_ble.dart';

import '../../core/input/input_source_selector.dart';
import 'web_bluetooth_api_stub.dart'
    if (dart.library.js_interop) 'web_bluetooth_api_web.dart';

/// Probes the platform once at startup (D-005, D-021).
///
/// Whether a gyroscope really works cannot be known up front (mobile browsers
/// may block DeviceMotion), so `hasGyro` is optimistic on Android and the
/// selector's watchdog corrects it. iOS is out of scope (D-007).
/// Querying BLE availability does not trigger a permission prompt — that
/// happens only when the player taps "connect controller" (R-015).
/// `defaultTargetPlatform` is also Android in Chrome on an Android phone —
/// mobile web uses the gyroscope too.
///
/// On Web, BLE is offered whenever `navigator.bluetooth` exists: the adapter
/// query (`getAvailability`) may stall or report `unknown` in Chrome, which
/// used to hide the button for the whole session (R-034). Elsewhere a query
/// that fails or exceeds [bleTimeout] counts as unsupported, so startup
/// never hangs.
Future<InputCapabilities> probeInputCapabilities({
  required Duration bleTimeout,
}) async {
  final isMobile = defaultTargetPlatform == TargetPlatform.android;
  return InputCapabilities(
    hasGyro: isMobile,
    isMobile: isMobile,
    bleAvailable: kIsWeb
        ? hasWebBluetoothApi()
        : await _isBleSupported(bleTimeout),
  );
}

Future<bool> _isBleSupported(Duration timeout) async {
  try {
    final state = await UniversalBle.getBluetoothAvailabilityState().timeout(
      timeout,
    );
    return state != AvailabilityState.unsupported;
  } on Object catch (e) {
    debugPrint('BLE availability probe failed: $e');
    return false;
  }
}
