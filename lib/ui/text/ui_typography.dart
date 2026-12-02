import 'package:flutter/widgets.dart';

import '../art/ui_palette.dart';

/// Bundled font and the text styles of the menu and summary; sizes are
/// shares of the field width so the layout scales with the screen.
abstract final class UiTypography {
  static const String family = 'Rubik';

  static List<Shadow> dropShadow(double size) => [
    Shadow(
      color: UiPalette.textShadow,
      offset: Offset(0, size * 0.06),
      blurRadius: size * 0.12,
    ),
  ];

  static TextStyle headline(double size) => TextStyle(
    fontSize: size,
    height: 1.02,
    fontWeight: FontWeight.w900,
    letterSpacing: -size * 0.01,
  );

  static TextStyle subtitle(double size) => TextStyle(
    fontSize: size,
    height: 1.2,
    fontWeight: FontWeight.w700,
    color: UiPalette.text,
    shadows: dropShadow(size),
  );

  static TextStyle body(double size, {Color color = UiPalette.text}) =>
      TextStyle(
        fontSize: size,
        height: 1.25,
        fontWeight: FontWeight.w500,
        color: color,
        shadows: dropShadow(size),
      );

  static TextStyle label(double size, {Color color = UiPalette.text}) =>
      TextStyle(
        fontSize: size,
        height: 1.05,
        fontWeight: FontWeight.w700,
        color: color,
        shadows: dropShadow(size),
      );
}
