import 'package:flutter/foundation.dart' show ValueListenable;
import 'package:flutter/widgets.dart';

import '../core/input/input_source_selector.dart';
import '../core/input/virtual_input_sink.dart';
import '../core/state/app_state.dart';
import '../game/field_layout.dart';
import '../ui/art/ui_art.dart';
import '../ui/overlays/hud_overlay.dart';
import '../ui/overlays/start_menu_overlay.dart';
import '../ui/overlays/summary_overlay.dart';
import '../ui/overlays/touch_controls_overlay.dart';
import '../ui/presenters/hud_presenter.dart';
import '../ui/presenters/menu_presenter.dart';
import '../ui/presenters/summary_presenter.dart';
import '../ui/text/ui_typography.dart';
import '../ui/touch_controls.dart';
import '../ui/widgets/bottom_panel.dart';
import '../ui/widgets/cook_progress_bar.dart';
import 'audio_activity_scope.dart';
import 'screen_bindings.dart';

/// Inside the 9:16 frame: the game field on top (its aspect is
/// [FieldLayout.aspect]) with the HUD, menu and summary over it, and the
/// bottom panel under it.
class GameScreen extends StatefulWidget {
  const GameScreen({
    required this.gameView,
    required this.touchInput,
    required this.bindings,
    this.debugReadout,
    super.key,
  });

  final Widget gameView;
  final VirtualInputSink touchInput;
  final ScreenBindings bindings;

  /// Debug text drawn above everything; `null` value hides it.
  final ValueListenable<String?>? debugReadout;

  @override
  State<GameScreen> createState() => _GameScreenState();
}

class _GameScreenState extends State<GameScreen> {
  late final TouchControls _controls = TouchControls(widget.touchInput);

  static const TextStyle _textStyle = TextStyle(
    fontFamily: UiTypography.family,
    color: Color(0xFFFFFFFF),
    decoration: TextDecoration.none,
  );

  static const List<String> _uiImages = [
    UiArt.panel,
    UiArt.buttonPush,
    UiArt.buttonTiltLeft,
    UiArt.buttonTiltRight,
    UiArt.audio,
    UiArt.timeIcon,
  ];

  bool _precached = false;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (_precached) return;
    _precached = true;
    // Without it the first frames show the panel and bars without art.
    for (final path in [
      ..._uiImages,
      UiArt.bar.assetPath,
      UiArt.fieldFrame.assetPath,
    ]) {
      precacheImage(AssetImage(path), context);
    }
  }

  @override
  Widget build(BuildContext context) {
    final b = widget.bindings;
    return AudioActivityScope(
      onUserGesture: b.onUserGesture,
      onActiveChanged: b.onAppActiveChanged,
      child: LayoutBuilder(
        builder: (context, constraints) {
          final panelHeight =
              constraints.maxHeight * FieldLayout.panelFraction;
          // No Material ancestor: without this, text gets debug underlines.
          return DefaultTextStyle(
            style: _textStyle,
            child: Stack(
              fit: StackFit.expand,
              children: [
                Column(
                  children: [
                    SizedBox(
                      width: constraints.maxWidth,
                      height: constraints.maxHeight - panelHeight,
                      child: _field(),
                    ),
                    SizedBox(
                      height: panelHeight,
                      width: constraints.maxWidth,
                      child: _panel(),
                    ),
                  ],
                ),
                _screens(),
                ?_debug(),
              ],
            ),
          );
        },
      ),
    );
  }

  Widget _field() {
    final b = widget.bindings;
    return Stack(
      fit: StackFit.expand,
      children: [
        widget.gameView,
        ValueListenableBuilder<AppState>(
          valueListenable: b.flow,
          builder: (context, flow, _) => switch (flow) {
            Playing() || RunEnding() => ValueListenableBuilder<HudUiState>(
              valueListenable: b.hud,
              builder: (context, hud, _) => ValueListenableBuilder<bool>(
                valueListenable: b.soundOn,
                builder: (context, soundOn, _) => HudOverlay(
                  state: hud,
                  dangerPulseHz: b.motion.dangerPulseHz,
                  soundOn: soundOn,
                  onSoundToggle: b.onSoundToggle,
                ),
              ),
            ),
            StartMenu() || RunSummary() => const SizedBox.shrink(),
          },
        ),
      ],
    );
  }

  /// Menu and summary cover the whole screen, bottom panel included.
  Widget _screens() {
    final b = widget.bindings;
    return Stack(
      fit: StackFit.expand,
      children: [
        ValueListenableBuilder<AppState>(
          valueListenable: b.flow,
          builder: (context, flow, _) => switch (flow) {
            StartMenu() => ValueListenableBuilder<MenuUiState>(
              valueListenable: b.menu,
              builder: (context, menu, _) => StartMenuOverlay(
                state: menu,
                onPlay: b.onPlay,
                onConnectBle: b.onConnectBle,
              ),
            ),
            Playing() || RunEnding() || RunSummary() => const SizedBox.shrink(),
          },
        ),
        ValueListenableBuilder<SummaryUiState?>(
          valueListenable: b.summary,
          builder: (context, summary, _) => summary == null
              ? const SizedBox.shrink()
              : SummaryOverlay(
                  state: summary,
                  onRetry: b.onRetry,
                  intro: b.motion.summaryIntro,
                ),
        ),
      ],
    );
  }

  Widget? _debug() {
    final readout = widget.debugReadout;
    if (readout == null) return null;
    return IgnorePointer(
      child: ValueListenableBuilder<String?>(
        valueListenable: readout,
        builder: (context, text, _) => text == null
            ? const SizedBox.shrink()
            : Align(
                alignment: Alignment.topLeft,
                child: Container(
                  margin: const EdgeInsets.all(4),
                  padding: const EdgeInsets.all(4),
                  color: const Color(0xB3000000),
                  child: Text(text, style: _debugStyle),
                ),
              ),
      ),
    );
  }

  static const TextStyle _debugStyle = TextStyle(
    fontFamily: 'monospace',
    fontSize: 12,
    color: Color(0xFFFFFFFF),
  );

  Widget _panel() {
    final b = widget.bindings;
    return ValueListenableBuilder<HudUiState>(
      valueListenable: b.hud,
      builder: (context, hud, _) => ValueListenableBuilder<MenuUiState>(
        valueListenable: b.menu,
        builder: (context, menu, _) => BottomPanel(
          cookBar: CookProgressBar(
            doneness: hud.doneness,
            targetMin: hud.targetMin,
            targetMax: hud.targetMax,
            inWindow: hud.inWindow,
            overheating: hud.overheating,
            windowPulseHz: b.motion.windowPulseHz,
            dangerPulseHz: b.motion.dangerPulseHz,
          ),
          controls: menu.activeInput == InputKind.virtual
              ? TouchControlsOverlay(_controls)
              : null,
        ),
      ),
    );
  }
}
