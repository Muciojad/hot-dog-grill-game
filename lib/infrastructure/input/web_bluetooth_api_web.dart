import 'dart:js_interop';
import 'dart:js_interop_unsafe';

/// Whether the browser exposes Web Bluetooth (Chrome/Edge yes, Firefox and
/// Safari no). Only the API is checked: adapter state is not, so the browser
/// reports any problem itself once the player opens the device chooser.
bool hasWebBluetoothApi() {
  final navigator = globalContext.getProperty<JSObject?>('navigator'.toJS);
  return navigator != null && navigator.has('bluetooth');
}
