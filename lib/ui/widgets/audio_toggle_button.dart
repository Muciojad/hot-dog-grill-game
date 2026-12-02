import 'package:flutter/widgets.dart';

import '../art/ui_art.dart';
import '../text/ui_strings.dart';
import 'pressable_image_button.dart';

/// Sound on/off button: full size and colour when on, shrunk and dimmed
/// when off. Shows [enabled] — the owner keeps the state.
class AudioToggleButton extends StatelessWidget {
  const AudioToggleButton({
    required this.enabled,
    required this.onToggle,
    this.offScale = 0.82,
    this.offDim = 0.55,
    this.duration = const Duration(milliseconds: 140),
    super.key,
  });

  final bool enabled;
  final VoidCallback onToggle;
  final double offScale;

  /// Black overlay opacity when off.
  final double offDim;
  final Duration duration;

  @override
  Widget build(BuildContext context) {
    return TweenAnimationBuilder<double>(
      tween: Tween(end: enabled ? 0 : 1),
      duration: duration,
      curve: Curves.easeOut,
      builder: (context, off, child) => Transform.scale(
        scale: 1 - (1 - offScale) * off,
        child: ColorFiltered(
          colorFilter: ColorFilter.mode(
            Color.fromRGBO(0, 0, 0, offDim * off),
            BlendMode.srcATop,
          ),
          child: child,
        ),
      ),
      child: PressableImageButton(
        image: UiArt.audio,
        aspectRatio: UiArt.audioAspect,
        onPressed: onToggle,
        semanticLabel: UiStrings.sound(on: enabled),
      ),
    );
  }
}
