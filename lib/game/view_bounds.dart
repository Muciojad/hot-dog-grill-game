/// Visible world rectangle, horizontally centred on `x = 0`.
abstract interface class ViewBounds {
  double get width;
  double get height;

  /// Top edge (Flame's `y` grows downwards).
  double get top;
}
