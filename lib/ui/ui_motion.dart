import 'package:flutter/foundation.dart';

/// UI animation timing from the `feedback` config section.
@immutable
final class UiMotion {
  const UiMotion({
    required this.windowPulseHz,
    required this.dangerPulseHz,
    required this.summaryIntro,
  });

  final double windowPulseHz;
  final double dangerPulseHz;
  final Duration summaryIntro;
}
