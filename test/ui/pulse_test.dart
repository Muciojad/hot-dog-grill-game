import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:hot_dog_grill/ui/widgets/pulse.dart';

void main() {
  group('pulseGlow', () {
    test('dark at the period edges, full at mid-period', () {
      expect(pulseGlow(0), closeTo(0, 1e-12));
      expect(pulseGlow(0.5), closeTo(1, 1e-12));
      expect(pulseGlow(1), closeTo(0, 1e-12));
    });

    test('stays within [0, 1] over a period', () {
      for (var i = 0; i <= 100; i++) {
        expect(pulseGlow(i / 100), inInclusiveRange(0, 1));
      }
    });
  });

  group('pulsePeriod', () {
    test('is the inverse of the frequency', () {
      expect(pulsePeriod(2.5), const Duration(milliseconds: 400));
    });

    test('zero, negative and non-finite frequencies give no period', () {
      for (final hz in [0.0, -1.0, double.nan, double.infinity]) {
        expect(pulsePeriod(hz), isNull, reason: '$hz');
      }
    });
  });

  group('Pulse widget', () {
    late List<double> glows;

    Future<void> pumpPulse(WidgetTester tester, {required bool active}) =>
        tester.pumpWidget(
          Pulse(
            active: active,
            hz: 2,
            builder: (context, glow, _) {
              glows.add(glow);
              return const SizedBox();
            },
          ),
        );

    setUp(() => glows = []);

    testWidgets('inactive stays dark and schedules no frames', (tester) async {
      await pumpPulse(tester, active: false);

      expect(glows, [0]);
      expect(tester.binding.hasScheduledFrame, isFalse);
    });

    testWidgets('active glows up, then settles dark when switched off', (
      tester,
    ) async {
      await pumpPulse(tester, active: true);
      await tester.pump(const Duration(milliseconds: 250));
      expect(glows.last, closeTo(1, 1e-6));

      await pumpPulse(tester, active: false);
      expect(glows.last, 0);
      await tester.pump();
      expect(tester.binding.hasScheduledFrame, isFalse);
    });
  });
}
