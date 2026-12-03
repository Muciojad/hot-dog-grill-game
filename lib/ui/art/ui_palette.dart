import 'dart:ui';

/// Colours shared by the overlays.
abstract final class UiPalette {
  static const Color accent = Color(0xFFFFB547);
  static const Color onAccent = Color(0xFF2A1400);
  static const Color failure = Color(0xFFFF6B3D);
  static const Color mutedText = Color(0xB3FFFFFF);
  static const Color text = Color(0xFFFFF6EC);
  static const Color error = Color(0xFFFF3B30);

  /// Same as the letterbox around the 9:16 frame.
  static const Color loadingBackground = Color(0xFF101010);

  // Progress tracks (cook bar, loading bar) and their grill-orange fill.
  static const Color barTrack = Color(0xFF0B0E13);
  static const Color barTrackEdge = Color(0xFF3A3F4A);
  static const List<Color> barFill = [Color(0xFFFFB524), Color(0xFFF08A00)];

  // Headline lettering: gradient fill, dark outline, soft drop shadow.
  static const List<Color> titleHot = [Color(0xFFF2643A), Color(0xFFC8381F)];
  static const List<Color> titleGold = [Color(0xFFFFC23D), Color(0xFFF59A1C)];
  static const List<Color> failHeadline = [
    Color(0xFFFF8A3D),
    Color(0xFFE8431F),
  ];
  static const Color letterOutline = Color(0xFF3A120A);
  static const Color textShadow = Color(0xCC000000);
  static const Color headlineGlow = Color(0x80FF5A1F);

  // Primary (ember) button.
  static const List<Color> emberFace = [Color(0xFFF26A30), Color(0xFFCC2E1B)];
  static const Color emberRim = Color(0xFF7E1C12);
  static const Color emberLip = Color(0xFF5A110B);
  static const Color emberHighlight = Color(0x66FFD2A8);

  // Secondary (outlined) button.
  static const Color outlinedFill = Color(0xE62A2A30);
  static const Color outlinedBorder = Color(0xFFE89A4C);

  // Full-screen scrims; opaque from where the field's bottom edge and the
  // bottom panel begin.
  static const List<Color> menuScrim = [
    Color(0xF0141216),
    Color(0xEB1C1514),
    Color(0xFF201012),
    Color(0xFF240E10),
  ];
  static const List<double> menuScrimStops = [0, 0.35, 0.6, 1];
  static const Color menuGlow = Color(0x40FF5A1F);
  static const List<Color> summaryScrim = [
    Color(0xE6000000),
    Color(0x59000000),
    Color(0x80000000),
    Color(0xEB050304),
    Color(0xFF0A0708),
    Color(0xFF110B0C),
  ];
  static const List<double> summaryScrimStops = [0, 0.1, 0.32, 0.52, 0.62, 1];
}
