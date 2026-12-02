import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';

import '../../core/feedback/haptics.dart';

/// Phone vibration through [HapticFeedback]; only Android is in scope
/// (D-007), other platforms ignore the cues.
final class PlatformHaptics implements HapticsPort {
  const PlatformHaptics();

  static bool get _supported =>
      !kIsWeb && defaultTargetPlatform == TargetPlatform.android;

  @override
  void play(HapticCue cue) {
    if (!_supported) return;
    unawaited(switch (cue) {
      HapticCue.light => HapticFeedback.lightImpact(),
      HapticCue.medium => HapticFeedback.mediumImpact(),
      HapticCue.heavy => HapticFeedback.heavyImpact(),
    });
  }
}
