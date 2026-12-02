import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:hot_dog_grill/ui/art/ui_art.dart';
import 'package:hot_dog_grill/ui/widgets/audio_toggle_button.dart';
import 'package:hot_dog_grill/ui/widgets/pressable_image_button.dart';

Widget _host(Widget child) => Directionality(
  textDirection: TextDirection.ltr,
  child: Center(child: SizedBox(width: 100, height: 100, child: child)),
);

double _sink(WidgetTester tester) => tester
    .widget<FractionalTranslation>(find.byType(FractionalTranslation))
    .translation
    .dy;

/// Outermost black overlay equals one of the given [opacity].
Matcher _dimmedBy(double opacity) => equals(
  ColorFilter.mode(Color.fromRGBO(0, 0, 0, opacity), BlendMode.srcATop),
);

ColorFilter _filter(WidgetTester tester) => tester
    .widgetList<ColorFiltered>(find.byType(ColorFiltered))
    .first
    .colorFilter;

void main() {
  group('PressableImageButton', () {
    late int presses;
    late List<bool> holds;

    Future<void> pumpButton(WidgetTester tester) => tester.pumpWidget(
      _host(
        PressableImageButton(
          image: UiArt.buttonPush,
          aspectRatio: UiArt.buttonPushAspect,
          onPressed: () => presses++,
          onPressedChanged: holds.add,
        ),
      ),
    );

    setUp(() {
      presses = 0;
      holds = [];
    });

    testWidgets('sinks and darkens while held, then springs back', (
      tester,
    ) async {
      await pumpButton(tester);
      expect(_sink(tester), 0);

      final gesture = await tester.startGesture(
        tester.getCenter(find.byType(PressableImageButton)),
      );
      await tester.pumpAndSettle();
      expect(_sink(tester), greaterThan(0));
      expect(_filter(tester), _dimmedBy(0.12));

      await gesture.up();
      await tester.pumpAndSettle();
      expect(_sink(tester), 0);
      expect(_filter(tester), _dimmedBy(0));
    });

    testWidgets('fires on touch down, once per press', (tester) async {
      await pumpButton(tester);
      final gesture = await tester.startGesture(
        tester.getCenter(find.byType(PressableImageButton)),
      );
      expect(presses, 1);
      expect(holds, [true]);
      await gesture.up();
      expect(presses, 1);
      expect(holds, [true, false]);
    });

    testWidgets('two fingers: one press, released only after both lift', (
      tester,
    ) async {
      await pumpButton(tester);
      final center = tester.getCenter(find.byType(PressableImageButton));
      final first = await tester.startGesture(center, pointer: 1);
      final second = await tester.startGesture(center, pointer: 2);
      await first.up();
      expect(holds, [true]);
      await second.up();
      expect(presses, 1);
      expect(holds, [true, false]);
    });

    testWidgets('a cancelled touch releases the hold', (tester) async {
      await pumpButton(tester);
      final gesture = await tester.startGesture(
        tester.getCenter(find.byType(PressableImageButton)),
      );
      await gesture.cancel();
      expect(holds, [true, false]);
    });

    testWidgets('removed while held → hold is released', (tester) async {
      await pumpButton(tester);
      await tester.startGesture(
        tester.getCenter(find.byType(PressableImageButton)),
      );
      await tester.pumpWidget(_host(const SizedBox()));
      expect(holds, [true, false]);
    });
  });

  group('AudioToggleButton', () {
    Future<void> pumpToggle(WidgetTester tester, {required bool on}) => tester
        .pumpWidget(_host(AudioToggleButton(enabled: on, onToggle: () {})));

    double scale(WidgetTester tester) => tester
        .widget<Transform>(
          find
              .descendant(
                of: find.byType(AudioToggleButton),
                matching: find.byType(Transform),
              )
              .first,
        )
        .transform
        // x scale; getMaxScaleOnAxis would also see the unscaled z axis.
        .entry(0, 0);

    testWidgets('on: full size and colour', (tester) async {
      await pumpToggle(tester, on: true);
      await tester.pumpAndSettle();
      expect(scale(tester), closeTo(1, 1e-9));
      expect(_filter(tester), _dimmedBy(0));
    });

    testWidgets('off: smaller and dimmed', (tester) async {
      await pumpToggle(tester, on: true);
      await pumpToggle(tester, on: false);
      await tester.pumpAndSettle();
      expect(scale(tester), lessThan(0.9));
      expect(_filter(tester), _dimmedBy(0.55));
    });

    testWidgets('tap asks the owner to toggle', (tester) async {
      var toggles = 0;
      await tester.pumpWidget(
        _host(AudioToggleButton(enabled: true, onToggle: () => toggles++)),
      );
      await tester.tap(find.byType(AudioToggleButton));
      expect(toggles, 1);
    });
  });
}
