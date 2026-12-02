import 'dart:convert';

import 'config_error.dart';
import 'json_section.dart';
import 'range.dart';

export 'config_error.dart';
export 'range.dart';

part 'anti_cheat_config.dart';
part 'audio_config.dart';
part 'difficulty_config.dart';
part 'feedback_config.dart';
part 'grease_config.dart';
part 'heat_config.dart';
part 'input_config.dart';
part 'juice_config.dart';
part 'physics_config.dart';
part 'round_config.dart';

// Validation bounds are schema invariants (physical / logical correctness),
// not balance parameters — those live only in JSON (D-010).
bool _positive(num v) => v > 0;
bool _nonNegative(num v) => v >= 0;
bool _unit(num v) => v >= 0 && v <= 1;

/// Parse result: a valid config or the first error encountered.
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

/// Immutable game parameters (spec §4.1). Unknown JSON sections are ignored
/// so an older client accepts a newer config with extra fields.
final class GameConfig {
  const GameConfig({
    required this.heat,
    required this.physics,
    required this.difficulty,
    required this.antiCheat,
    required this.round,
    required this.input,
    required this.juice,
    required this.grease,
    required this.feedback,
    required this.audio,
  });

  static const int supportedSchemaVersion = 1;

  final HeatConfig heat;
  final PhysicsConfig physics;
  final DifficultyConfig difficulty;
  final AntiCheatConfig antiCheat;
  final RoundConfig round;
  final InputConfig input;
  final JuiceConfig juice;
  final GreaseConfig grease;
  final FeedbackConfig feedback;
  final AudioConfig audio;

  /// Parses raw text (asset, RuntimeDeck response, cache).
  static ConfigParseResult parse(String source) {
    final Object? decoded;
    try {
      decoded = jsonDecode(source);
    } on FormatException catch (e) {
      return ConfigInvalid(MalformedJson(e.message));
    }
    return fromJson(decoded);
  }

  /// Parses decoded JSON (maps must be `Map<String, Object?>`, as produced by
  /// `jsonDecode`); stops at the first error, checking in order:
  /// `schemaVersion`, `heat`, `physics`, `difficulty`, `antiCheat`, `round`,
  /// `input`, `juice`, `grease`, `feedback`, `audio`, cross-section rules.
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
        juice: JuiceConfig._read(root.section('juice')),
        grease: GreaseConfig._read(root.section('grease')),
        feedback: FeedbackConfig._read(root.section('feedback')),
        audio: AudioConfig._read(root.section('audio')),
      );
      config.antiCheat._checkAgainst(
        config.difficulty,
        root.section('antiCheat'),
      );
      config.input._checkAgainst(config.antiCheat, root.section('input'));
      config.grease._checkAgainst(config.heat, root.section('grease'));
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
