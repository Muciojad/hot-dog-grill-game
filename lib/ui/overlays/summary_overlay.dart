import 'package:flutter/widgets.dart';

import '../../core/simulation/round_rules.dart';
import '../art/ui_palette.dart';
import '../presenters/summary_presenter.dart';

String failReasonLabel(FailReason reason) => switch (reason) {
  FailReason.burnt => 'BURNT!',
  FailReason.undercooked => 'TOO RAW!',
  FailReason.timeout => "TIME'S UP!",
};

/// Run summary over the game field; a tap anywhere retries (§2.6).
class SummaryOverlay extends StatelessWidget {
  const SummaryOverlay({required this.state, required this.onRetry, super.key});

  static const String streakLabel = 'HOT-DOGS PACKED';
  static const String retryLabel = 'TAP / PUSH TO RETRY';

  final SummaryUiState state;
  final VoidCallback onRetry;

  @override
  Widget build(BuildContext context) {
    return Semantics(
      button: true,
      label: retryLabel,
      child: GestureDetector(
        behavior: HitTestBehavior.opaque,
        onTap: onRetry,
        child: LayoutBuilder(
          builder: (context, constraints) {
            final w = constraints.maxWidth;
            return ColoredBox(
              color: UiPalette.summaryScrim,
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Text(
                    failReasonLabel(state.reason),
                    style: TextStyle(
                      fontSize: w * 0.13,
                      fontWeight: FontWeight.w900,
                      color: UiPalette.failure,
                    ),
                  ),
                  SizedBox(height: w * 0.08),
                  Text(
                    '${state.streak}',
                    style: TextStyle(
                      fontSize: w * 0.2,
                      fontWeight: FontWeight.w900,
                      height: 1,
                    ),
                  ),
                  Text(streakLabel, style: TextStyle(fontSize: w * 0.045)),
                  SizedBox(height: w * 0.14),
                  Text(
                    retryLabel,
                    style: TextStyle(
                      fontSize: w * 0.055,
                      fontWeight: FontWeight.w800,
                      color: UiPalette.accent,
                    ),
                  ),
                ],
              ),
            );
          },
        ),
      ),
    );
  }
}
