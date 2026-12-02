import 'dart:async';

import 'package:flutter/widgets.dart';

import '../art/ui_palette.dart';
import '../presenters/summary_presenter.dart';
import '../text/ui_strings.dart';
import '../text/ui_typography.dart';
import '../widgets/framed_screen.dart';
import '../widgets/grill_button.dart';
import '../widgets/stroked_text.dart';

/// Full-screen run summary over the burning grill; a tap anywhere retries
/// (§2.6). It hides the HUD and touch controls; a controller or key Push
/// still retries.
///
/// Lines pop in one after another over [intro]; taps are passed on from the
/// first frame, so the entrance never delays a retry — only the presenter's
/// lock does, and the retry button stays dimmed until it is over.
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
    return Semantics(
      button: true,
      label: UiStrings.playAgain,
      child: GestureDetector(
        behavior: HitTestBehavior.opaque,
        onTap: widget.onRetry,
        child: FramedScreen(
          scrim: UiPalette.summaryScrim,
          scrimStops: UiPalette.summaryScrimStops,
          builder: (context, w) => Padding(
            padding: EdgeInsets.fromLTRB(w * 0.05, w * 0.12, w * 0.05, w * 0.1),
            child: _content(w),
          ),
        ),
      ),
    );
  }

  Widget _content(double w) {
    final state = widget.state;
    final gap = SizedBox(height: w * 0.05);
    final number = w * 0.3;
    return Column(
      children: [
        Expanded(
          child: Align(
            alignment: const Alignment(0, -0.6),
            child: FittedBox(
              fit: BoxFit.scaleDown,
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  _popIn(
                    0,
                    StrokedText(
                      UiStrings.failReason(state.reason),
                      style: UiTypography.headline(w * 0.18),
                      gradient: UiPalette.failHeadline,
                      glow: UiPalette.headlineGlow,
                    ),
                  ),
                  gap,
                  _popIn(1, _streak(w, number)),
                  gap,
                  _popIn(
                    2,
                    state.isNewRecord
                        ? _NewRecordBadge(width: w)
                        : Text(
                            UiStrings.best(state.best),
                            style: UiTypography.label(
                              w * 0.068,
                              color: UiPalette.accent,
                            ),
                          ),
                  ),
                ],
              ),
            ),
          ),
        ),
        SizedBox(height: w * 0.05),
        _popIn(3, _retry(w)),
      ],
    );
  }

  Widget _streak(double w, double size) => Column(
    children: [
      Text(
        '${widget.state.streak}',
        style: TextStyle(
          fontSize: size,
          height: 1,
          fontWeight: FontWeight.w700,
          color: UiPalette.text,
          shadows: UiTypography.dropShadow(size),
        ),
      ),
      Text(UiStrings.hotDogsPacked, style: UiTypography.label(w * 0.058)),
    ],
  );

  Widget _retry(double w) => Opacity(
    opacity: widget.state.retryReady ? 1 : _lockedOpacity,
    child: SizedBox(
      width: w * 0.74,
      height: w * 0.27,
      child: GrillButton(
        label: UiStrings.playAgain,
        labelSize: w * 0.09,
        onTap: widget.onRetry,
      ),
    ),
  );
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
        boxShadow: const [
          BoxShadow(color: UiPalette.headlineGlow, blurRadius: 16),
        ],
      ),
      child: Padding(
        padding: EdgeInsets.symmetric(
          horizontal: width * 0.04,
          vertical: width * 0.012,
        ),
        child: Text(
          UiStrings.newRecord,
          style: TextStyle(
            fontSize: width * 0.065,
            fontWeight: FontWeight.w900,
            color: UiPalette.onAccent,
          ),
        ),
      ),
    );
  }
}
