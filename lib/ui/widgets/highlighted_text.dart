import 'package:flutter/widgets.dart';

import '../text/ui_strings.dart';

/// Centred paragraph whose highlighted segments use [accent].
class HighlightedText extends StatelessWidget {
  const HighlightedText(
    this.segments, {
    required this.style,
    required this.accent,
    super.key,
  });

  final List<TextSegment> segments;
  final TextStyle style;
  final Color accent;

  @override
  Widget build(BuildContext context) {
    final accentStyle = TextStyle(color: accent);
    return Text.rich(
      TextSpan(
        children: [
          for (final (text, highlighted) in segments)
            TextSpan(text: text, style: highlighted ? accentStyle : null),
        ],
      ),
      textAlign: TextAlign.center,
      style: style,
    );
  }
}
