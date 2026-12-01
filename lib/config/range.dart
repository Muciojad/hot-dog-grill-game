/// Para wartości `[d0, d1]` sterowana trudnością `d ∈ [0, 1]`.
///
/// `start` obowiązuje dla `d = 0`, `end` dla `d = 1`. Para może maleć
/// (np. czas rundy `[11.0, 5.5]`), więc nie wymagamy `start <= end`.
final class Range<T extends num> {
  const Range(this.start, this.end);

  final T start;
  final T end;

  /// Liniowa interpolacja między końcami; `t` nie jest clampowane —
  /// zakres `d` pilnuje `DifficultyCurve`.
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
