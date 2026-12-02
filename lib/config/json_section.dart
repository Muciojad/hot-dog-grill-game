import 'config_error.dart';
import 'range.dart';

/// Aborts parsing at the first error; caught in `GameConfig.fromJson`.
final class ConfigReadFailure implements Exception {
  const ConfigReadFailure(this.error);

  final ConfigError error;
}

/// View of a JSON object that knows its path — every error carries the full path.
/// All reads throw [ConfigReadFailure] instead of returning `null`.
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

  bool boolAt(String key) {
    final value = _required(key);
    if (value is bool) return value;
    throw ConfigReadFailure(
      WrongType(pathOf(key), expected: 'bool', actual: _describe(value)),
    );
  }

  /// String value that must be one of the keys of [options].
  T oneOf<T>(String key, Map<String, T> options) {
    final path = pathOf(key);
    final value = _required(key);
    if (value is! String) {
      throw ConfigReadFailure(
        WrongType(path, expected: 'string', actual: _describe(value)),
      );
    }
    final option = options[value];
    if (option != null) return option;
    throw ConfigReadFailure(
      OutOfDomain(
        path,
        value: value,
        constraint: 'one of ${options.keys.join(', ')}',
      ),
    );
  }

  /// Pair `[d0, d1]`; [isValid] must hold for both ends.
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

  /// Rule spanning several fields (e.g. `targetMin < targetMax`), reported at [key].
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

  /// Largest integer exactly representable on the Web (2^53 − 1).
  static const int _maxSafeInt = 9007199254740991;

  /// On the Web `3.0` from JSON may be an `int`, on the VM a `double` — we accept
  /// any integral number so all platforms behave the same.
  /// Values beyond ±(2^53 − 1) are rejected: they would be imprecise on the Web.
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

  /// JSON type name (not `runtimeType`, which differs between VM and Web).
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
