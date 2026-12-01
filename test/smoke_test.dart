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

    test('requires both url and key', () {
      const neither = AppEnv(runtimeDeckBaseUrl: '', runtimeDeckApiKey: '');
      const urlOnly = AppEnv(
        runtimeDeckBaseUrl: 'https://x',
        runtimeDeckApiKey: '',
      );
      const keyOnly = AppEnv(runtimeDeckBaseUrl: '', runtimeDeckApiKey: 'k');
      const both = AppEnv(
        runtimeDeckBaseUrl: 'https://x',
        runtimeDeckApiKey: 'k',
      );

      expect(neither.hasRuntimeDeck, isFalse);
      expect(urlOnly.hasRuntimeDeck, isFalse);
      expect(keyOnly.hasRuntimeDeck, isFalse);
      expect(both.hasRuntimeDeck, isTrue);
    });

    test('treats whitespace-only values as missing', () {
      const blank = AppEnv(runtimeDeckBaseUrl: '  ', runtimeDeckApiKey: ' ');

      expect(blank.hasRuntimeDeck, isFalse);
    });

    test('accepts padded but non-empty values', () {
      const padded = AppEnv(
        runtimeDeckBaseUrl: ' https://x ',
        runtimeDeckApiKey: ' k ',
      );

      expect(padded.hasRuntimeDeck, isTrue);
    });
  });
}
