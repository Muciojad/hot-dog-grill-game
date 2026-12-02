import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:hot_dog_grill/app/game_frame.dart';
import 'package:hot_dog_grill/app/game_screen.dart';
import 'package:hot_dog_grill/config/config_repository.dart';
import 'package:hot_dog_grill/core/input/ble_link_status.dart';
import 'package:hot_dog_grill/core/input/input_source_selector.dart';
import 'package:hot_dog_grill/core/input/virtual_input_sink.dart';
import 'package:hot_dog_grill/core/simulation/round_rules.dart';
import 'package:hot_dog_grill/core/state/app_state.dart';
import 'package:hot_dog_grill/ui/overlays/start_menu_overlay.dart';
import 'package:hot_dog_grill/ui/overlays/summary_overlay.dart';
import 'package:hot_dog_grill/ui/overlays/touch_controls_overlay.dart';
import 'package:hot_dog_grill/ui/presenters/hud_presenter.dart';
import 'package:hot_dog_grill/ui/presenters/summary_presenter.dart';
import 'package:hot_dog_grill/ui/text/ui_strings.dart';

import '../app/fake_bindings.dart';

final class _NullSink implements VirtualInputSink {
  @override
  void pressPush() {}
  @override
  void releaseTilt() {}
  @override
  void setTiltTarget(double target) {}
}

void main() {
  late FakeScreen screen;

  setUp(() => screen = FakeScreen());

  Future<void> pump(
    WidgetTester tester, [
    Size window = const Size(360, 640),
  ]) async {
    tester.view
      ..devicePixelRatio = 1
      ..physicalSize = window;
    addTearDown(tester.view.reset);
    await tester.pumpWidget(
      Directionality(
        textDirection: TextDirection.ltr,
        child: GameFrame(
          child: GameScreen(
            gameView: const SizedBox.expand(),
            touchInput: _NullSink(),
            bindings: screen.bindings,
          ),
        ),
      ),
    );
  }

  void showSummary(
    FailReason reason, {
    int streak = 4,
    int best = 9,
    bool isNewRecord = false,
  }) {
    screen.flow.value = RunSummary(streak: streak, reason: reason);
    screen.summary.value = SummaryUiState(
      streak: streak,
      reason: reason,
      best: best,
      isNewRecord: isNewRecord,
    );
  }

  group('start menu', () {
    testWidgets('PLAY starts the run; the menu leaves once playing', (
      tester,
    ) async {
      await pump(tester);
      await tester.tap(find.text(UiStrings.play));
      expect(screen.plays, 1);

      screen.flow.value = const Playing();
      await tester.pump();
      expect(find.byType(StartMenuOverlay), findsNothing);
    });

    testWidgets('no BLE button when the platform cannot offer it', (
      tester,
    ) async {
      await pump(tester);
      expect(find.text(UiStrings.bleButton(const BleIdle())), findsNothing);
    });

    testWidgets('BLE button connects, but not while connecting', (
      tester,
    ) async {
      screen.menu.value = menuSample(bleOffered: true);
      await pump(tester);
      await tester.tap(find.text(UiStrings.bleButton(const BleIdle())));
      expect(screen.bleConnects, 1);

      screen.menu.value = menuSample(
        bleOffered: true,
        bleStatus: const BleConnecting(),
      );
      await tester.pump();
      await tester.tap(find.text(UiStrings.bleButton(const BleConnecting())));
      expect(screen.bleConnects, 1);
    });

    testWidgets('shows the best score', (tester) async {
      screen.menu.value = menuSample(best: 23);
      await pump(tester);
      expect(find.text(UiStrings.best(23)), findsOneWidget);
    });

    test('status line names the input and the config source', () {
      expect(
        UiStrings.menuStatus(InputKind.phoneGyro, ConfigSource.live),
        allOf(contains('PHONE TILT'), contains('LIVE • RuntimeDeck')),
      );
      expect(
        UiStrings.menuStatus(InputKind.virtual, ConfigSource.bundled),
        contains('LOCAL'),
      );
    });

    test('every BLE status has its own label', () {
      final labels = {
        for (final status in [
          const BleIdle(),
          const BleConnecting(),
          const BleConnected(),
          const BleDisconnected(),
          for (final reason in BleFailure.values) BleFailed(reason),
        ])
          UiStrings.bleButton(status),
      };
      expect(labels, hasLength(4 + BleFailure.values.length));
    });
  });

  group('run summary', () {
    testWidgets('NEW RECORD badge replaces the best line on a record', (
      tester,
    ) async {
      await pump(tester);
      showSummary(FailReason.burnt, streak: 12, best: 12, isNewRecord: true);
      await tester.pump();
      expect(find.text(UiStrings.newRecord), findsOneWidget);
      expect(find.text(UiStrings.best(12)), findsNothing);

      showSummary(FailReason.burnt, streak: 3, best: 12);
      await tester.pump();
      expect(find.text(UiStrings.newRecord), findsNothing);
      expect(find.text(UiStrings.best(12)), findsOneWidget);
    });

    testWidgets('shows the reason and streak; a tap anywhere retries', (
      tester,
    ) async {
      await pump(tester);
      showSummary(FailReason.timeout, streak: 12);
      await tester.pump();

      expect(find.text(UiStrings.failReason(FailReason.timeout)), findsOneWidget);
      expect(find.text('12'), findsOneWidget);
      await tester.tapAt(
        tester.getTopLeft(find.byType(SummaryOverlay)) + const Offset(5, 5),
      );
      expect(screen.retries, 1);
    });

    testWidgets('a tap during the entrance animation is not swallowed', (
      tester,
    ) async {
      await pump(tester);
      showSummary(FailReason.burnt);
      await tester.pump();
      await tester.pump(motionSample.summaryIntro ~/ 10);

      await tester.tapAt(
        tester.getTopLeft(find.byType(SummaryOverlay)) + const Offset(5, 5),
      );
      expect(screen.retries, 1);
    });

    testWidgets('the retry prompt is dimmed until the lock is over', (
      tester,
    ) async {
      double promptOpacity() => tester
          .widget<Opacity>(
            find.ancestor(
              of: find.text(UiStrings.retry),
              matching: find.byType(Opacity),
            ),
          )
          .opacity;

      await pump(tester);
      screen.flow.value = const RunSummary(streak: 1, reason: FailReason.burnt);
      screen.summary.value = const SummaryUiState(
        streak: 1,
        reason: FailReason.burnt,
        best: 1,
        isNewRecord: false,
        retryReady: false,
      );
      await tester.pumpAndSettle();
      expect(promptOpacity(), lessThan(1));

      screen.summary.value = const SummaryUiState(
        streak: 1,
        reason: FailReason.burnt,
        best: 1,
        isNewRecord: false,
      );
      await tester.pump();
      expect(promptOpacity(), 1);
    });

    test('fail reasons are told apart', () {
      expect(
        FailReason.values.map(UiStrings.failReason).toSet(),
        hasLength(3),
      );
    });
  });

  group('touch controls', () {
    for (final input in InputKind.values) {
      final shown = input == InputKind.virtual;
      testWidgets('${shown ? 'shown' : 'hidden'} with $input', (tester) async {
        screen
          ..flow.value = const Playing()
          ..menu.value = menuSample(input: input);
        await pump(tester);
        expect(
          find.byType(TouchControlsOverlay),
          shown ? findsOneWidget : findsNothing,
        );
      });
    }
  });

  testWidgets('HUD follows the presenter state', (tester) async {
    await pump(tester);
    screen.hud.value = const HudUiState(
      secondsLeft: 65.2,
      doneness: 0.1,
      targetMin: 0.7,
      targetMax: 0.8,
    );
    await tester.pump();
    expect(find.text('01:06'), findsOneWidget);
  });

  for (final window in const [Size(360, 640), Size(1600, 900)]) {
    testWidgets('$window: menu and summary lay out without overflow', (
      tester,
    ) async {
      screen.menu.value = menuSample(
        bleOffered: true,
        bleStatus: const BleFailed(BleFailure.permissionDenied),
      );
      await pump(tester, window);
      expect(tester.takeException(), isNull);

      showSummary(FailReason.undercooked, streak: 999);
      await tester.pump();
      expect(tester.takeException(), isNull);

      showSummary(
        FailReason.undercooked,
        streak: 999,
        best: 999,
        isNewRecord: true,
      );
      await tester.pump();
      expect(tester.takeException(), isNull);
    });
  }
}
