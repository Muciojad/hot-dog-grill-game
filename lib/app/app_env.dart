/// Zmienne środowiskowe wstrzykiwane w czasie kompilacji
/// (`--dart-define-from-file=env.json`). Brak pliku → puste wartości,
/// a gra startuje z lokalnego configu (D-004).
class AppEnv {
  const AppEnv({
    required this.runtimeDeckBaseUrl,
    required this.runtimeDeckApiKey,
  });

  /// Wartości z `--dart-define`; muszą być `const`, inaczej kompilator ich nie podstawi.
  const AppEnv.fromEnvironment()
    : runtimeDeckBaseUrl = const String.fromEnvironment('RUNTIMEDECK_BASE_URL'),
      runtimeDeckApiKey = const String.fromEnvironment('RUNTIMEDECK_API_KEY');

  final String runtimeDeckBaseUrl;
  final String runtimeDeckApiKey;

  /// Live config jest możliwy tylko przy obu kluczach (D-004: brak → od razu asset).
  bool get hasRuntimeDeck =>
      runtimeDeckBaseUrl.trim().isNotEmpty &&
      runtimeDeckApiKey.trim().isNotEmpty;
}
