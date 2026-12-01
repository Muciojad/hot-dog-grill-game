import 'config_error.dart';
import 'range.dart';

/// Przerywa parsowanie przy pierwszym błędzie; łapane w `GameConfig.fromJson`.
final class ConfigReadFailure implements Exception {
  const ConfigReadFailure(this.error);

  final ConfigError error;
}

/// Widok na obiekt JSON, który zna swoją ścieżkę — każdy błąd niesie pełny path.
/// Wszystkie odczyty rzucają [ConfigReadFailure] zamiast zwracać `null`.
final class JsonSection {
  JsonSection.root(Object? json) : this._(_asMap(json, r'$'), '');

  JsonSection._(this._map, this._prefix);

  final Map<String, Object?> _map;
  final String _prefix;

  String pathOf(String key) => _prefix.isEmpty ? key : '$_prefix.$key';

  JsonSection section(String key) =>
      JsonSection._(_asMap(_required(key), pathOf(key)), pathOf(key));

  int intAt(String key) => _toInt(_required(key), pathOf(key));

  int intWhere(String key, bool Function(int) isValid, String constraint) {
    final value = _toInt(_required(key), pathOf(key));
    return _ensure(isValid(value), pathOf(key), value, constraint);
  }

  double doubleWhere(
    String key,
    bool Function(double) isValid,
    String constraint,
  ) {
    final value = _toDouble(_required(key), pathOf(key));
    return _ensure(isValid(value), pathOf(key), value, constraint);
  }

  /// Para `[d0, d1]`; [isValid] musi być spełnione dla obu końców.
  Range<double> rangeWhere(
    String key,
    bool Function(double) isValid,
    String constraint,
  ) {
    final path = pathOf(key);
    final raw = _required(key);
    if (raw is! List<Object?> || raw.length != 2) {
      throw ConfigReadFailure(
        WrongType(path, expected: '[number, number]', actual: _describe(raw)),
      );
    }
    final ends = <double>[];
    for (var i = 0; i < 2; i++) {
      final value = _toDouble(raw[i], '$path[$i]');
      ends.add(_ensure(isValid(value), '$path[$i]', value, constraint));
    }
    return Range(ends[0], ends[1]);
  }

  /// Reguła łącząca kilka pól (np. `targetMin < targetMax`), raportowana na [key].
  void requireThat(bool isValid, String key, Object value, String constraint) =>
      _ensure(isValid, pathOf(key), value, constraint);

  Object _required(String key) {
    if (!_map.containsKey(key)) {
      throw ConfigReadFailure(MissingField(pathOf(key)));
    }
    final value = _map[key];
    if (value == null) {
      throw ConfigReadFailure(
        WrongType(pathOf(key), expected: 'a value', actual: 'null'),
      );
    }
    return value;
  }

  static T _ensure<T extends Object>(
    bool isValid,
    String path,
    T value,
    String constraint,
  ) {
    if (isValid) return value;
    throw ConfigReadFailure(
      OutOfDomain(path, value: value, constraint: constraint),
    );
  }

  static Map<String, Object?> _asMap(Object? value, String path) {
    if (value is Map<String, Object?>) return value;
    throw ConfigReadFailure(
      WrongType(path, expected: 'object', actual: _describe(value)),
    );
  }

  static double _toDouble(Object? value, String path) {
    if (value is! num) {
      throw ConfigReadFailure(
        WrongType(path, expected: 'number', actual: _describe(value)),
      );
    }
    return _ensure(value.isFinite, path, value, 'finite number').toDouble();
  }

  /// Największa liczba całkowita dokładnie reprezentowalna na Webie (2^53 − 1).
  static const int _maxSafeInt = 9007199254740991;

  /// Na Webie `3.0` z JSON-a bywa `int`, a na VM `double` — akceptujemy
  /// każdą liczbę o wartości całkowitej, żeby platformy zachowywały się tak samo.
  /// Wartości poza ±(2^53 − 1) odrzucamy: na Webie byłyby nieprecyzyjne.
  static int _toInt(Object? value, String path) {
    if (value is num &&
        value.isFinite &&
        value == value.truncateToDouble() &&
        value.abs() <= _maxSafeInt) {
      return value.toInt();
    }
    throw ConfigReadFailure(
      WrongType(path, expected: 'integer', actual: _describe(value)),
    );
  }

  /// Nazwa typu JSON (nie `runtimeType`, który różni się między VM a Webem).
  static String _describe(Object? value) => switch (value) {
    null => 'null',
    bool() => 'bool',
    num() => 'number $value',
    String() => 'string',
    List<Object?>() => 'array(${value.length})',
    Map<Object?, Object?>() => 'object',
    _ => 'unknown',
  };
}
