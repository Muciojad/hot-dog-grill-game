import 'package:flutter/widgets.dart';

import '../../config/config_repository.dart';
import '../../core/input/ble_link_status.dart';
import '../../core/input/input_source_selector.dart';
import '../art/ui_palette.dart';
import '../presenters/menu_presenter.dart';
import '../widgets/bar_button.dart';

/// Discreet status line: active input and where the config came from (§2.6).
String menuStatusLabel(MenuUiState state) {
  final input = switch (state.activeInput) {
    InputKind.bleController => 'CONTROLLER',
    InputKind.phoneGyro => 'PHONE TILT',
    InputKind.virtual => 'KEYS / TOUCH',
  };
  final config = switch (state.configSource) {
    ConfigSource.live => 'LIVE • RuntimeDeck',
    ConfigSource.cachedLive => 'CACHED • RuntimeDeck',
    ConfigSource.bundled => 'LOCAL',
  };
  return '$input  ·  $config';
}

String bestScoreLabel(int best) => 'BEST  $best';

String bleButtonLabel(BleLinkStatus status) => switch (status) {
  BleIdle() => 'CONNECT CONTROLLER',
  BleConnecting() => 'CONNECTING…',
  BleConnected() => 'CONTROLLER CONNECTED',
  BleDisconnected() => 'RECONNECT CONTROLLER',
  BleFailed(reason: BleFailure.permissionDenied) => 'NO PERMISSION · RETRY',
  BleFailed(reason: BleFailure.notFound) => 'NOT FOUND · RETRY',
  BleFailed(reason: BleFailure.connectionFailed) => 'FAILED · RETRY',
};

/// Start menu over the game field: title, PLAY (or Push), BLE connect.
class StartMenuOverlay extends StatelessWidget {
  const StartMenuOverlay({
    required this.state,
    required this.onPlay,
    required this.onConnectBle,
    super.key,
  });

  static const String title = 'HOT-DOG\nGRILL RUSH';
  static const String playLabel = 'PLAY';
  static const String pushHint = 'or Push to start';

  final MenuUiState state;
  final VoidCallback onPlay;
  final VoidCallback onConnectBle;

  @override
  Widget build(BuildContext context) {
    return LayoutBuilder(
      builder: (context, constraints) {
        final w = constraints.maxWidth;
        return ColoredBox(
          color: UiPalette.menuScrim,
          child: Padding(
            padding: EdgeInsets.all(w * 0.08),
            child: Column(
              children: [
                const Spacer(flex: 2),
                Text(
                  title,
                  textAlign: TextAlign.center,
                  style: TextStyle(
                    fontSize: w * 0.12,
                    height: 1.05,
                    fontWeight: FontWeight.w900,
                    color: UiPalette.accent,
                  ),
                ),
                SizedBox(height: w * 0.04),
                Text(
                  bestScoreLabel(state.best),
                  style: TextStyle(
                    fontSize: w * 0.05,
                    fontWeight: FontWeight.w800,
                  ),
                ),
                const Spacer(),
                SizedBox(
                  width: w * 0.55,
                  height: w * 0.16,
                  child: BarButton(label: playLabel, onTap: onPlay),
                ),
                SizedBox(height: w * 0.025),
                Text(pushHint, style: TextStyle(fontSize: w * 0.04)),
                SizedBox(height: w * 0.06),
                if (state.bleOffered)
                  SizedBox(
                    width: w * 0.72,
                    height: w * 0.11,
                    child: BarButton(
                      label: bleButtonLabel(state.bleStatus),
                      onTap: state.bleConnectEnabled ? onConnectBle : null,
                    ),
                  ),
                const Spacer(flex: 2),
                Text(
                  menuStatusLabel(state),
                  style: TextStyle(
                    fontSize: w * 0.032,
                    color: UiPalette.mutedText,
                  ),
                ),
              ],
            ),
          ),
        );
      },
    );
  }
}
