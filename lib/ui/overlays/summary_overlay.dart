import 'dart:async';

import 'package:flutter/widgets.dart';

import '../art/ui_palette.dart';
import '../presenters/summary_presenter.dart';
import '../text/ui_strings.dart';

/// Run summary over the game field; a tap anywhere retries (§2.6).
///
/// Lines pop in one after another over [intro]; taps are passed on from the
/// first frame, so the entrance never delays a retry — only the presenter's
/// lock does, and the prompt stays dimmed until it is over.
class SummaryOverlay extends StatefulWidget {
  const SummaryOverlay({
    required this.state,
    required this.onRetry,
    required this.intro,
    super.key,
  });

  final SummaryUiState state;
  final VoidCallback onRetry;
  final Duration intro;

  @override
  State<SummaryOverlay> createState() => _SummaryOverlayState();
}

class _SummaryOverlayState extends State<SummaryOverlay>
    with SingleTickerProviderStateMixin {
  late final AnimationController _intro = AnimationController(
    vsync: this,
    duration: widget.intro,
  );

  static const int _lines = 4;
  static const double _lockedOpacity = 0.35;
  static const double _popFrom = 0.8;
  // Share of the intro after which the next line starts.
  static const double _stagger = 0.15;

  late final List<CurvedAnimation> _fades;
  late final List<CurvedAnimation> _pops;

  @override
  void initState() {
    super.initState();
    _fades = [for (var i = 0; i < _lines; i++) _curve(i, Curves.linear)];
    _pops = [for (var i = 0; i < _lines; i++) _curve(i, Curves.easeOutBack)];
    if (widget.intro > Duration.zero) {
      unawaited(_intro.forward());
    } else {
      _intro.value = 1;
    }
  }

  CurvedAnimation _curve(int line, Curve curve) {
    final start = line * _stagger;
    final end = 1 - (_lines - 1 - line) * _stagger;
    return CurvedAnimation(
      parent: _intro,
      curve: Interval(start, end, curve: curve),
    );
  }

  @override
  void dispose() {
    for (final curve in [..._fades, ..._pops]) {
      curve.dispose();
    }
    _intro.dispose();
    super.dispose();
  }

  Widget _popIn(int line, Widget child) => FadeTransition(
    opacity: _fades[line],
    child: ScaleTransition(
      scale: Tween(begin: _popFrom, end: 1.0).animate(_pops[line]),
      child: child,
    ),
  );

  @override
  Widget build(BuildContext context) {
    final state = widget.state;
    return Semantics(
      button: true,
      label: UiStrings.retry,
      child: GestureDetector(
        behavior: HitTestBehavior.opaque,
        onTap: widget.onRetry,
        child: LayoutBuilder(
          builder: (context, constraints) {
            final w = constraints.maxWidth;
            final lines = [
              Text(
                UiStrings.failReason(state.reason),
                style: TextStyle(
                  fontSize: w * 0.13,
                  fontWeight: FontWeight.w900,
                  color: UiPalette.failure,
                ),
              ),
              Column(
                children: [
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
                ],
              ),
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
              Opacity(
                opacity: state.retryReady ? 1 : _lockedOpacity,
                child: Text(
                  UiStrings.retry,
                  style: TextStyle(
                    fontSize: w * 0.055,
                    fontWeight: FontWeight.w800,
                    color: UiPalette.accent,
                  ),
                ),
              ),
            ];
            final gaps = [w * 0.08, w * 0.05, w * 0.1];
            return ColoredBox(
              color: UiPalette.summaryScrim,
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  for (var i = 0; i < _lines; i++) ...[
                    if (i > 0) SizedBox(height: gaps[i - 1]),
                    _popIn(i, lines[i]),
                  ],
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
