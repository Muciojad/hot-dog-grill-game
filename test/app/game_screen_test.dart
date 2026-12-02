import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:hot_dog_grill/app/game_frame.dart';
import 'package:hot_dog_grill/app/game_screen.dart';
import 'package:hot_dog_grill/app/screen_bindings.dart';
import 'package:hot_dog_grill/core/input/virtual_input_sink.dart';
import 'package:hot_dog_grill/core/state/app_state.dart';
import 'package:hot_dog_grill/game/field_layout.dart';
import 'package:hot_dog_grill/ui/widgets/bottom_panel.dart';
import 'package:hot_dog_grill/ui/widgets/timer_badge.dart';

import 'fake_bindings.dart';

final class _NullSink implements VirtualInputSink {
  @override
  void pressPush() {}
  @override
  void releaseTilt() {}
  @override
  void setTiltTarget(double target) {}
}

void main() {
  const gameKey = Key('game');

  Future<void> pumpScreen(
    WidgetTester tester,
    Size window, {
    ScreenBindings? bindings,
  }) async {
    tester.view
      ..devicePixelRatio = 1
      ..physicalSize = window;
    addTearDown(tester.view.reset);
    await tester.pumpWidget(
      Directionality(
        textDirection: TextDirection.ltr,
        child: GameFrame(
          child: GameScreen(
            gameView: const SizedBox.expand(key: gameKey),
            touchInput: _NullSink(),
            bindings: bindings ?? fakeBindings(),
          ),
        ),
      ),
    );
  }

  for (final window in const [Size(360, 640), Size(1600, 900)]) {
    testWidgets('$window: field on top at the field aspect, panel below', (
      tester,
    ) async {
      await pumpScreen(tester, window);
      final field = tester.getRect(find.byKey(gameKey));
      final panel = tester.getRect(find.byType(BottomPanel));
      expect(field.width / field.height, closeTo(FieldLayout.aspect, 1e-9));
      expect(panel.top, closeTo(field.bottom, 1e-9));
      expect(panel.width, closeTo(field.width, 1e-9));
      expect(
        panel.height / (field.height + panel.height),
        closeTo(FieldLayout.panelFraction, 1e-9),
      );
      expect(tester.takeException(), isNull);
    });
  }

  testWidgets('timer badge sits in the field top-left corner', (tester) async {
    final screen = FakeScreen()..flow.value = const Playing();
    await pumpScreen(tester, const Size(360, 640), bindings: screen.bindings);
    final field = tester.getRect(find.byKey(gameKey));
    final badge = tester.getRect(find.byType(TimerBadge));
    expect(field.contains(badge.topLeft), isTrue);
    expect(badge.center.dx, lessThan(field.center.dx));
    expect(badge.bottom, lessThan(field.top + field.height / 8));
  });
}
