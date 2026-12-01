/// Powód odrzucenia configu. `path` wskazuje miejsce w JSON
/// (np. `difficulty.targetMinRange[1]`; `$` = cały dokument).
sealed class ConfigError {
  const ConfigError(this.path);

  final String path;

  /// Czytelny opis do logów i ekranu debug.
  String get message;

  @override
  String toString() => '$path: $message';
}

/// Tekst nie jest poprawnym JSON-em.
final class MalformedJson extends ConfigError {
  const MalformedJson(this.details) : super(r'$');

  final String details;

  @override
  String get message => 'malformed JSON ($details)';
}

/// Brak wymaganego klucza.
final class MissingField extends ConfigError {
  const MissingField(super.path);

  @override
  String get message => 'missing field';
}

/// Wartość ma inny typ niż oczekiwany.
final class WrongType extends ConfigError {
  const WrongType(super.path, {required this.expected, required this.actual});

  final String expected;
  final String actual;

  @override
  String get message => 'expected $expected, got $actual';
}

/// Typ się zgadza, ale wartość łamie regułę dziedziny.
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

/// Config w wersji schematu, której ten klient nie zna.
final class UnsupportedSchemaVersion extends ConfigError {
  const UnsupportedSchemaVersion({required this.found, required this.supported})
    : super('schemaVersion');

  final int found;
  final int supported;

  @override
  String get message => 'unsupported version $found (supported: $supported)';
}
