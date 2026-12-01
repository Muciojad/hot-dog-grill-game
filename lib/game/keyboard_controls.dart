import 'package:flutter/services.dart';
import 'package:flutter/widgets.dart' show KeyEventResult;

import '../core/input/virtual_input_sink.dart';

/// Maps keyboard events onto the virtual controller (FLAME_GUIDELINES §6).
///
/// Only game keys are consumed, so browser shortcuts (F5, F12, Ctrl+R, Tab)
/// keep working. Tilt is rebuilt from the set of held keys, which makes
/// auto-repeat harmless.
final class KeyboardControls {
  KeyboardControls(this._sink);

  static final Set<LogicalKeyboardKey> _left = {
    LogicalKeyboardKey.arrowLeft,
    LogicalKeyboardKey.keyA,
  };
  static final Set<LogicalKeyboardKey> _right = {
    LogicalKeyboardKey.arrowRight,
    LogicalKeyboardKey.keyD,
  };
  static const LogicalKeyboardKey _push = LogicalKeyboardKey.space;
  static final Set<LogicalKeyboardKey> _shortcutModifiers = {
    LogicalKeyboardKey.controlLeft,
    LogicalKeyboardKey.controlRight,
    LogicalKeyboardKey.metaLeft,
    LogicalKeyboardKey.metaRight,
  };

  final VirtualInputSink _sink;

  KeyEventResult onKeyEvent(KeyEvent event, Set<LogicalKeyboardKey> pressed) {
    final key = event.logicalKey;
    final isTiltKey = _left.contains(key) || _right.contains(key);
    if (!isTiltKey && key != _push) return KeyEventResult.ignored;
    // Ctrl/Cmd + A/D are browser shortcuts, not steering.
    if (pressed.any(_shortcutModifiers.contains)) return KeyEventResult.ignored;

    if (key == _push && event is KeyDownEvent) _sink.pressPush();
    syncHeld(pressed);
    return KeyEventResult.handled;
  }

  /// Tilt from the keys currently held, e.g. when focus comes back.
  void syncHeld(Set<LogicalKeyboardKey> pressed) {
    final left = pressed.any(_left.contains);
    final right = pressed.any(_right.contains);
    _sink.setTiltTarget((right ? 1.0 : 0.0) - (left ? 1.0 : 0.0));
  }

  /// Key-up events never arrive once focus is lost — forget held keys.
  void releaseAll() => _sink.releaseTilt();
}
