/// Compile-time environment variables
/// (`--dart-define-from-file=env.json`). No file → empty values,
/// and the game starts from the local config (D-004).
class AppEnv {
  const AppEnv({
    required this.runtimeDeckBaseUrl,
    required this.runtimeDeckApiKey,
    required this.runtimeDeckConfigKey,
  });

  /// Values from `--dart-define`; must be `const` or the compiler won't inline them.
  const AppEnv.fromEnvironment()
    : runtimeDeckBaseUrl = const String.fromEnvironment('RUNTIMEDECK_BASE_URL'),
      runtimeDeckApiKey = const String.fromEnvironment('RUNTIMEDECK_API_KEY'),
      runtimeDeckConfigKey = const String.fromEnvironment(
        'RUNTIMEDECK_CONFIG_KEY',
      );

  final String runtimeDeckBaseUrl;
  final String runtimeDeckApiKey;

  /// Config name in RuntimeDeck (`/runtime/configuration/{configKey}`).
  final String runtimeDeckConfigKey;

  /// Live config requires all three keys
  /// (D-004: any missing → straight to the asset).
  bool get hasRuntimeDeck =>
      runtimeDeckBaseUrl.trim().isNotEmpty &&
      runtimeDeckApiKey.trim().isNotEmpty &&
      runtimeDeckConfigKey.trim().isNotEmpty;
}
