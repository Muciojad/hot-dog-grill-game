import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:hot_dog_grill/app/game_frame.dart';
import 'package:hot_dog_grill/game/game_assets.dart';

void main() {
  const childKey = Key('game');

  Future<Rect> frameIn(WidgetTester tester, Size window) async {
    tester.view
      ..devicePixelRatio = 1
      ..physicalSize = window;
    addTearDown(tester.view.reset);
    await tester.pumpWidget(
      const GameFrame(child: SizedBox.expand(key: childKey)),
    );
    return tester.getRect(find.byKey(childKey));
  }

  testWidgets('wide window → full height, centred with side bars', (
    tester,
  ) async {
    final rect = await frameIn(tester, const Size(1600, 900));
    expect(rect.height, 900);
    expect(rect.width, closeTo(506.25, 1e-9));
    expect(rect.center.dx, closeTo(800, 1e-9));
    expect(rect.top, 0);
  });

  testWidgets('tall window → full width, centred with top/bottom bars', (
    tester,
  ) async {
    final rect = await frameIn(tester, const Size(400, 1000));
    expect(rect.width, 400);
    expect(rect.height, closeTo(400 * 16 / 9, 1e-9));
    expect(rect.center.dy, closeTo(500, 1e-9));
    expect(rect.left, 0);
  });

  testWidgets('exact 9:16 window → frame fills it', (tester) async {
    final rect = await frameIn(tester, const Size(360, 640));
    expect(rect, const Rect.fromLTWH(0, 0, 360, 640));
  });

  testWidgets('zero-size window lays out without errors', (tester) async {
    final rect = await frameIn(tester, Size.zero);
    expect(rect.size, Size.zero);
    expect(tester.takeException(), isNull);
  });

  test('frame matches the grate art the game fills it with', () {
    expect(GameFrame.aspectRatio, ArtMetrics.grateAspect);
  });
}
