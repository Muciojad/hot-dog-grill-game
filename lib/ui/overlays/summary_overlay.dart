import 'package:flutter/widgets.dart';

import '../art/ui_palette.dart';
import '../presenters/summary_presenter.dart';
import '../text/ui_strings.dart';

/// Run summary over the game field; a tap anywhere retries (§2.6).
class SummaryOverlay extends StatelessWidget {
  const SummaryOverlay({required this.state, required this.onRetry, super.key});

  final SummaryUiState state;
  final VoidCallback onRetry;

  @override
  Widget build(BuildContext context) {
    return Semantics(
      button: true,
      label: UiStrings.retry,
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
                    UiStrings.failReason(state.reason),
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
                  Text(
                    UiStrings.hotDogsPacked,
                    style: TextStyle(fontSize: w * 0.045),
                  ),
                  SizedBox(height: w * 0.05),
                  if (state.isNewRecord)
                    _NewRecordBadge(width: w)
                  else
                    Text(
                      UiStrings.best(state.best),
                      style: TextStyle(
                        fontSize: w * 0.05,
                        fontWeight: FontWeight.w800,
                        color: UiPalette.mutedText,
                      ),
                    ),
                  SizedBox(height: w * 0.1),
                  Text(
                    UiStrings.retry,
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

class _NewRecordBadge extends StatelessWidget {
  const _NewRecordBadge({required this.width});

  final double width;

  @override
  Widget build(BuildContext context) {
    return DecoratedBox(
      decoration: BoxDecoration(
        color: UiPalette.accent,
        borderRadius: BorderRadius.circular(width * 0.03),
      ),
      child: Padding(
        padding: EdgeInsets.symmetric(
          horizontal: width * 0.04,
          vertical: width * 0.012,
        ),
        child: Text(
          UiStrings.newRecord,
          style: TextStyle(
            fontSize: width * 0.06,
            fontWeight: FontWeight.w900,
            color: UiPalette.onAccent,
          ),
        ),
      ),
    );
  }
}
