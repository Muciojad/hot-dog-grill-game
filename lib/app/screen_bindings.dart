import 'package:flutter/foundation.dart';

import '../core/state/app_state.dart';
import '../ui/presenters/hud_presenter.dart';
import '../ui/presenters/menu_presenter.dart';
import '../ui/presenters/summary_presenter.dart';
import '../ui/ui_motion.dart';

/// What [GameScreen] reads and calls: presenter states and intents only,
/// so the screen is testable without the presenters' dependencies.
@immutable
final class ScreenBindings {
  const ScreenBindings({
    required this.flow,
    required this.hud,
    required this.menu,
    required this.summary,
    required this.onPlay,
    required this.onConnectBle,
    required this.onRetry,
    required this.motion,
    required this.soundOn,
    required this.onSoundToggle,
    required this.onUserGesture,
    required this.onAppActiveChanged,
  });

  final ValueListenable<AppState> flow;
  final ValueListenable<HudUiState> hud;
  final ValueListenable<MenuUiState> menu;
  final ValueListenable<SummaryUiState?> summary;
  final VoidCallback onPlay;
  final VoidCallback onConnectBle;
  final VoidCallback onRetry;
  final UiMotion motion;
  final ValueListenable<bool> soundOn;
  final VoidCallback onSoundToggle;
  final VoidCallback onUserGesture;
  final void Function({required bool active}) onAppActiveChanged;
}
