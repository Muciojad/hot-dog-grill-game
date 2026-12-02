import 'package:flutter/widgets.dart';

/// Image button that sinks and darkens slightly while held.
///
/// Reacts on pointer down (no tap delay): [onPressed] fires once per press,
/// [onPressedChanged] reports holding — also with several fingers on it.
class PressableImageButton extends StatefulWidget {
  const PressableImageButton({
    required this.image,
    required this.aspectRatio,
    this.onPressed,
    this.onPressedChanged,
    this.pressDepth = 0.05,
    this.pressDim = 0.12,
    this.duration = const Duration(milliseconds: 70),
    this.semanticLabel,
    super.key,
  });

  /// Asset path of the button image.
  final String image;

  /// Image width / height.
  final double aspectRatio;
  final VoidCallback? onPressed;
  final ValueChanged<bool>? onPressedChanged;

  /// Sink while held, as a fraction of the button height.
  final double pressDepth;

  /// Black overlay opacity while held.
  final double pressDim;
  final Duration duration;
  final String? semanticLabel;

  @override
  State<PressableImageButton> createState() => _PressableImageButtonState();
}

class _PressableImageButtonState extends State<PressableImageButton> {
  int _pointers = 0;

  bool get _pressed => _pointers > 0;

  void _onDown(PointerDownEvent event) {
    final first = !_pressed;
    setState(() => _pointers++);
    if (!first) return;
    widget.onPressedChanged?.call(true);
    widget.onPressed?.call();
  }

  void _onUp(PointerEvent event) {
    if (!_pressed) return;
    setState(() => _pointers--);
    if (!_pressed) widget.onPressedChanged?.call(false);
  }

  @override
  void dispose() {
    // A held control must not stay held after the button is gone.
    if (_pressed) widget.onPressedChanged?.call(false);
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Semantics(
      button: true,
      label: widget.semanticLabel,
      child: Listener(
        behavior: HitTestBehavior.opaque,
        onPointerDown: _onDown,
        onPointerUp: _onUp,
        onPointerCancel: _onUp,
        child: TweenAnimationBuilder<double>(
          tween: Tween(end: _pressed ? 1 : 0),
          duration: widget.duration,
          curve: Curves.easeOut,
          builder: (context, t, child) => FractionalTranslation(
            translation: Offset(0, widget.pressDepth * t),
            child: ColorFiltered(
              colorFilter: ColorFilter.mode(
                Color.fromRGBO(0, 0, 0, widget.pressDim * t),
                BlendMode.srcATop,
              ),
              child: child,
            ),
          ),
          child: AspectRatio(
            aspectRatio: widget.aspectRatio,
            child: Image.asset(widget.image, fit: BoxFit.contain),
          ),
        ),
      ),
    );
  }
}
