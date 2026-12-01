/// Value pair `[d0, d1]` driven by difficulty `d ∈ [0, 1]`.
///
/// `start` applies at `d = 0`, `end` at `d = 1`. The pair may decrease
/// (e.g. round time `[11.0, 5.5]`), so `start <= end` is not required.
final class Range<T extends num> {
  const Range(this.start, this.end);

  final T start;
  final T end;

  /// Linear interpolation between the ends; `t` is not clamped —
  /// `DifficultyCurve` guards the range of `d`.
  double lerp(double t) {
    final from = start.toDouble();
    return from + (end.toDouble() - from) * t;
  }

  @override
  bool operator ==(Object other) =>
      other is Range<T> && other.start == start && other.end == end;

  @override
  int get hashCode => Object.hash(start, end);

  @override
  String toString() => '[$start, $end]';
}
