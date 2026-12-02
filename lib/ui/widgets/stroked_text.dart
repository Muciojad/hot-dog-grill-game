import 'package:flutter/widgets.dart';

import '../art/ui_palette.dart';
import '../text/ui_typography.dart';

/// Headline lettering: vertical [gradient] fill over a dark outline, with a
/// drop shadow and an optional [glow] behind. Never wraps; fit it with a
/// `FittedBox` where it may be too wide.
class StrokedText extends StatelessWidget {
  const StrokedText(
    this.text, {
    required this.style,
    required this.gradient,
    this.glow,
    super.key,
  });

  static const double _strokeShare = 0.07;

  final String text;
  final TextStyle style;
  final List<Color> gradient;
  final Color? glow;

  @override
  Widget build(BuildContext context) {
    final size = style.fontSize ?? DefaultTextStyle.of(context).style.fontSize!;
    final base = DefaultTextStyle.of(context).style.merge(style);
    final outline = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = size * _strokeShare
      ..strokeJoin = StrokeJoin.round
      ..color = UiPalette.letterOutline;
    return Stack(
      alignment: Alignment.center,
      children: [
        // A RichText, not a Text: finders and semantics see the text once.
        ExcludeSemantics(
          child: RichText(
            textAlign: TextAlign.center,
            softWrap: false,
            textScaler:
                MediaQuery.maybeTextScalerOf(context) ?? TextScaler.noScaling,
            text: TextSpan(
              text: text,
              style: base.copyWith(
                foreground: outline,
                shadows: [
                  ...UiTypography.dropShadow(size),
                  if (glow != null)
                    Shadow(color: glow!, blurRadius: size * 0.35),
                ],
              ),
            ),
          ),
        ),
        ShaderMask(
          blendMode: BlendMode.srcIn,
          shaderCallback: (bounds) => LinearGradient(
            begin: Alignment.topCenter,
            end: Alignment.bottomCenter,
            colors: gradient,
          ).createShader(bounds),
          child: Text(
            text,
            textAlign: TextAlign.center,
            softWrap: false,
            style: style,
          ),
        ),
      ],
    );
  }
}
