import 'package:flutter/widgets.dart';

/// Letterboxes [child] to a centred 9:16 frame as large as the window
/// allows; the rest of the window is plain [background].
class GameFrame extends StatelessWidget {
  const GameFrame({required this.child, super.key});

  static const double aspectRatio = 9 / 16;
  static const Color background = Color(0xFF101010);

  final Widget child;

  @override
  Widget build(BuildContext context) {
    return ColoredBox(
      color: background,
      child: Center(
        child: AspectRatio(
          aspectRatio: aspectRatio,
          child: ClipRect(child: child),
        ),
      ),
    );
  }
}
