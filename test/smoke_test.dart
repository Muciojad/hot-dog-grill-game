import 'package:flutter_test/flutter_test.dart';
import 'package:hot_dog_grill/app/app_env.dart';
import 'package:hot_dog_grill/main.dart';

void main() {
  testWidgets('placeholder app renders the game title', (tester) async {
    await tester.pumpWidget(const PlaceholderApp());

    expect(find.text('Hot-Dog Grill Rush'), findsOneWidget);
  });

  group('AppEnv.hasRuntimeDeck', () {
    // Zakłada `flutter test` BEZ `--dart-define-from-file=env.json` (tak jak CI).
    test('is false when no dart-defines are passed', () {
      expect(const AppEnv.fromEnvironment().hasRuntimeDeck, isFalse);
    });

    test('requires url, api key and config key', () {
      const none = AppEnv(
        runtimeDeckBaseUrl: '',
        runtimeDeckApiKey: '',
        runtimeDeckConfigKey: '',
      );
      const noUrl = AppEnv(
        runtimeDeckBaseUrl: '',
        runtimeDeckApiKey: 'k',
        runtimeDeckConfigKey: 'c',
      );
      const noApiKey = AppEnv(
        runtimeDeckBaseUrl: 'https://x',
        runtimeDeckApiKey: '',
        runtimeDeckConfigKey: 'c',
      );
      const noConfigKey = AppEnv(
        runtimeDeckBaseUrl: 'https://x',
        runtimeDeckApiKey: 'k',
        runtimeDeckConfigKey: '',
      );
      const all = AppEnv(
        runtimeDeckBaseUrl: 'https://x',
        runtimeDeckApiKey: 'k',
        runtimeDeckConfigKey: 'c',
      );

      expect(none.hasRuntimeDeck, isFalse);
      expect(noUrl.hasRuntimeDeck, isFalse);
      expect(noApiKey.hasRuntimeDeck, isFalse);
      expect(noConfigKey.hasRuntimeDeck, isFalse);
      expect(all.hasRuntimeDeck, isTrue);
    });

    test('treats whitespace-only values as missing', () {
      const blank = AppEnv(
        runtimeDeckBaseUrl: '  ',
        runtimeDeckApiKey: ' ',
        runtimeDeckConfigKey: '\t',
      );

      expect(blank.hasRuntimeDeck, isFalse);
    });

    test('accepts padded but non-empty values', () {
      const padded = AppEnv(
        runtimeDeckBaseUrl: ' https://x ',
        runtimeDeckApiKey: ' k ',
        runtimeDeckConfigKey: ' c ',
      );

      expect(padded.hasRuntimeDeck, isTrue);
    });
  });
}
