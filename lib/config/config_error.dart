/// Reason a config was rejected. `path` points into the JSON
/// (e.g. `difficulty.targetMinRange[1]`; `$` = whole document).
sealed class ConfigError {
  const ConfigError(this.path);

  final String path;

  /// Human-readable description for logs and the debug screen.
  String get message;

  @override
  String toString() => '$path: $message';
}

/// Text is not valid JSON.
final class MalformedJson extends ConfigError {
  const MalformedJson(this.details) : super(r'$');

  final String details;

  @override
  String get message => 'malformed JSON ($details)';
}

/// Required key is missing.
final class MissingField extends ConfigError {
  const MissingField(super.path);

  @override
  String get message => 'missing field';
}

/// Value has an unexpected type.
final class WrongType extends ConfigError {
  const WrongType(super.path, {required this.expected, required this.actual});

  final String expected;
  final String actual;

  @override
  String get message => 'expected $expected, got $actual';
}

/// Type matches, but the value violates a domain rule.
final class OutOfDomain extends ConfigError {
  const OutOfDomain(
    super.path, {
    required this.value,
    required this.constraint,
  });

  final Object value;
  final String constraint;

  @override
  String get message => 'value $value violates: $constraint';
}

/// Config uses a schema version this client does not know.
final class UnsupportedSchemaVersion extends ConfigError {
  const UnsupportedSchemaVersion({required this.found, required this.supported})
    : super('schemaVersion');

  final int found;
  final int supported;

  @override
  String get message => 'unsupported version $found (supported: $supported)';
}
