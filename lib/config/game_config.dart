import 'dart:convert';

import 'config_error.dart';
import 'json_section.dart';
import 'range.dart';

export 'config_error.dart';
export 'range.dart';

part 'anti_cheat_config.dart';
part 'difficulty_config.dart';
part 'heat_config.dart';
part 'input_config.dart';
part 'physics_config.dart';
part 'round_config.dart';

// Granice walidacji to niezmienniki schematu (poprawność fizyczna / logiczna),
// nie parametry balansu — te żyją wyłącznie w JSON (D-010).
bool _positive(num v) => v > 0;
bool _nonNegative(num v) => v >= 0;
bool _unit(num v) => v >= 0 && v <= 1;

/// Wynik parsowania: poprawny config albo pierwszy napotkany błąd.
sealed class ConfigParseResult {
  const ConfigParseResult();
}

final class ConfigParsed extends ConfigParseResult {
  const ConfigParsed(this.config);

  final GameConfig config;
}

final class ConfigInvalid extends ConfigParseResult {
  const ConfigInvalid(this.error);

  final ConfigError error;
}

/// Niemutowalne parametry gry (spec §4.1). Nieznane sekcje JSON są ignorowane,
/// żeby starszy klient przyjął nowszy config z dodatkowymi polami.
final class GameConfig {
  const GameConfig({
    required this.heat,
    required this.physics,
    required this.difficulty,
    required this.antiCheat,
    required this.round,
    required this.input,
  });

  static const int supportedSchemaVersion = 1;

  final HeatConfig heat;
  final PhysicsConfig physics;
  final DifficultyConfig difficulty;
  final AntiCheatConfig antiCheat;
  final RoundConfig round;
  final InputConfig input;

  /// Parsuje surowy tekst (asset, odpowiedź RuntimeDeck, cache).
  static ConfigParseResult parse(String source) {
    final Object? decoded;
    try {
      decoded = jsonDecode(source);
    } on FormatException catch (e) {
      return ConfigInvalid(MalformedJson(e.message));
    }
    return fromJson(decoded);
  }

  /// Parsuje zdekodowany JSON (mapy muszą być `Map<String, Object?>`, jak
  /// z `jsonDecode`); zatrzymuje się na pierwszym błędzie w kolejności:
  /// `schemaVersion`, `heat`, `physics`, `difficulty`, `antiCheat`, `round`,
  /// `input`, reguły między sekcjami.
  static ConfigParseResult fromJson(Object? json) {
    try {
      final root = JsonSection.root(json);
      _checkSchemaVersion(root.intAt('schemaVersion'));
      final config = GameConfig(
        heat: HeatConfig._read(root.section('heat')),
        physics: PhysicsConfig._read(root.section('physics')),
        difficulty: DifficultyConfig._read(root.section('difficulty')),
        antiCheat: AntiCheatConfig._read(root.section('antiCheat')),
        round: RoundConfig._read(root.section('round')),
        input: InputConfig._read(root.section('input')),
      );
      config.antiCheat._checkAgainst(
        config.difficulty,
        root.section('antiCheat'),
      );
      config.input._checkAgainst(config.antiCheat, root.section('input'));
      return ConfigParsed(config);
    } on ConfigReadFailure catch (failure) {
      return ConfigInvalid(failure.error);
    }
  }

  static void _checkSchemaVersion(int version) {
    if (version == supportedSchemaVersion) return;
    throw ConfigReadFailure(
      UnsupportedSchemaVersion(
        found: version,
        supported: supportedSchemaVersion,
      ),
    );
  }
}
