import 'package:flutter/widgets.dart';

import '../art/ui_art.dart';
import '../art/ui_palette.dart';
import '../presenters/loading_presenter.dart';
import '../text/ui_strings.dart';
import '../text/ui_typography.dart';
import '../widgets/nine_slice_box.dart';
import '../widgets/stroked_text.dart';

/// Opaque cover over the whole screen until the game is ready: title and a
/// loading bar. Once the bar has reached the end it fades out and calls
/// [onFaded]; taps never reach what is under it, the fade included.
class LoadingOverlay extends StatefulWidget {
  const LoadingOverlay({
    required this.state,
    required this.contentAspectRatio,
    required this.onFaded,
    super.key,
  });

  final LoadingUiState state;

  /// The content is laid out in a centred box of this ratio, as large as the
  /// overlay allows; the background and the glow are not clipped to it.
  final double contentAspectRatio;
  final VoidCallback onFaded;

  @override
  State<LoadingOverlay> createState() => _LoadingOverlayState();
}

class _LoadingOverlayState extends State<LoadingOverlay>
    with SingleTickerProviderStateMixin {
  static const Duration _barCatchUp = Duration(milliseconds: 250);
  static const Duration _fadeOut = Duration(milliseconds: 400);

  double _shownFraction = 0;

  late final AnimationController _opacity = AnimationController(
    vsync: this,
    duration: _fadeOut,
    value: 1,
  )..addStatusListener(_onOpacityStatus);

  void _onOpacityStatus(AnimationStatus status) {
    if (status == AnimationStatus.dismissed) widget.onFaded();
  }

  void _onBarSettled() {
    final state = widget.state;
    if (state is LoadingProgress && state.done && !_opacity.isAnimating) {
      _opacity.reverse();
    }
  }

  @override
  void dispose() {
    _opacity.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final state = widget.state;
    // A failure leaves the bar where loading stopped.
    if (state case LoadingProgress(:final fraction)) _shownFraction = fraction;
    final fraction = _shownFraction;
    return AbsorbPointer(
      child: FadeTransition(
        opacity: _opacity,
        child: ColoredBox(
          color: UiPalette.loadingBackground,
          child: Center(
            child: AspectRatio(
              aspectRatio: widget.contentAspectRatio,
              child: LayoutBuilder(
                builder: (context, constraints) {
                  final w = constraints.maxWidth;
                  return Center(
                    child: Column(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        _title(w),
                        SizedBox(height: w * 0.12),
                        SizedBox(
                          width: w * 0.8,
                          height: w * 0.15,
                          child: _LoadingBar(
                            fraction: fraction,
                            catchUp: _barCatchUp,
                            onSettled: _onBarSettled,
                          ),
                        ),
                        if (state is LoadingFailed) _error(w, state.detail),
                      ],
                    ),
                  );
                },
              ),
            ),
          ),
        ),
      ),
    );
  }

  Widget _title(double w) {
    final style = UiTypography.headline(w * 0.17);
    return FittedBox(
      fit: BoxFit.scaleDown,
      child: Column(
        children: [
          StrokedText(
            UiStrings.titleTop,
            style: style,
            gradient: UiPalette.titleHot,
            glow: UiPalette.headlineGlow,
          ),
          StrokedText(
            UiStrings.titleBottom,
            style: style,
            gradient: UiPalette.titleGold,
            glow: UiPalette.headlineGlow,
          ),
        ],
      ),
    );
  }

  Widget _error(double w, String detail) => Padding(
    padding: EdgeInsets.fromLTRB(w * 0.08, w * 0.06, w * 0.08, 0),
    child: Text(
      '${UiStrings.loadFailed}\n$detail',
      textAlign: TextAlign.center,
      style: UiTypography.label(w * 0.045, color: UiPalette.error),
    ),
  );
}

/// The bar eases towards [fraction] and calls [onSettled] whenever it gets
/// there.
class _LoadingBar extends StatelessWidget {
  const _LoadingBar({
    required this.fraction,
    required this.catchUp,
    required this.onSettled,
  });

  final double fraction;
  final Duration catchUp;
  final VoidCallback onSettled;

  @override
  Widget build(BuildContext context) {
    return LayoutBuilder(
      builder: (context, constraints) {
        final h = constraints.maxHeight;
        final w = constraints.maxWidth;
        final label = UiTypography.label(h * 0.24);
        return NineSliceBox(
          slice: UiArt.bar,
          fit: NineSliceFit.width,
          padding: EdgeInsets.fromLTRB(w * 0.05, h * 0.14, w * 0.05, h * 0.16),
          child: TweenAnimationBuilder<double>(
            tween: Tween(end: fraction),
            duration: catchUp,
            onEnd: onSettled,
            builder: (context, value, _) => Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Row(
                  children: [
                    Text(UiStrings.loading, style: label),
                    const Spacer(),
                    Text(
                      UiStrings.percent((value * 100).round()),
                      style: label,
                    ),
                  ],
                ),
                SizedBox(height: h * 0.08),
                Expanded(
                  child: CustomPaint(painter: _LoadingTrackPainter(value)),
                ),
              ],
            ),
          ),
        );
      },
    );
  }
}

class _LoadingTrackPainter extends CustomPainter {
  _LoadingTrackPainter(this.fill);

  final double fill;

  @override
  void paint(Canvas canvas, Size size) {
    final track = RRect.fromRectAndRadius(
      Offset.zero & size,
      Radius.circular(size.height / 2),
    );
    canvas
      ..drawRRect(track, Paint()..color = UiPalette.barTrack)
      ..drawRRect(
        track,
        Paint()
          ..color = UiPalette.barTrackEdge
          ..style = PaintingStyle.stroke
          ..strokeWidth = size.height * 0.08,
      );
    if (fill <= 0) return;
    final inset = size.height * 0.15;
    final rect = Rect.fromLTWH(
      inset,
      inset,
      (size.width - 2 * inset) * fill.clamp(0, 1),
      size.height - 2 * inset,
    );
    canvas.drawRRect(
      RRect.fromRectAndRadius(rect, Radius.circular(rect.height / 2)),
      Paint()
        ..shader = const LinearGradient(
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
          colors: UiPalette.barFill,
        ).createShader(rect),
    );
  }

  @override
  bool shouldRepaint(_LoadingTrackPainter oldDelegate) =>
      oldDelegate.fill != fill;
}
