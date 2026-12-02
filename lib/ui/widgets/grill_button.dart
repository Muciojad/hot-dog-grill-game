import 'package:flutter/widgets.dart';

import '../art/ui_palette.dart';
import '../text/ui_typography.dart';

enum GrillButtonStyle {
  /// Raised ember-red button with a lip that it sinks into while held.
  ember,

  /// Dark pill with an amber outline.
  outlined,
}

/// Code-drawn menu button sized by its parent; the label scales with the
/// height. A `null` [onTap] shows it dimmed and ignores taps.
class GrillButton extends StatefulWidget {
  const GrillButton({
    required this.label,
    required this.onTap,
    required this.labelSize,
    this.style = GrillButtonStyle.ember,
    super.key,
  });

  final String label;
  final VoidCallback? onTap;
  final double labelSize;
  final GrillButtonStyle style;

  @override
  State<GrillButton> createState() => _GrillButtonState();
}

class _GrillButtonState extends State<GrillButton> {
  static const double _disabledOpacity = 0.45;
  static const double _lipShare = 0.09;
  static const double _outlinedPressScale = 0.96;

  bool _held = false;

  void _hold(bool held) {
    if (_held != held) setState(() => _held = held);
  }

  @override
  Widget build(BuildContext context) {
    final enabled = widget.onTap != null;
    return Semantics(
      button: true,
      enabled: enabled,
      label: widget.label,
      excludeSemantics: true,
      child: GestureDetector(
        behavior: HitTestBehavior.opaque,
        onTap: widget.onTap,
        onTapDown: enabled ? (_) => _hold(true) : null,
        onTapUp: enabled ? (_) => _hold(false) : null,
        onTapCancel: enabled ? () => _hold(false) : null,
        child: Opacity(
          opacity: enabled ? 1 : _disabledOpacity,
          child: LayoutBuilder(
            builder: (context, constraints) => switch (widget.style) {
              GrillButtonStyle.ember => _ember(constraints.maxHeight),
              GrillButtonStyle.outlined => _outlined(constraints.maxHeight),
            },
          ),
        ),
      ),
    );
  }

  Widget _label(Color color) => Center(
    child: FittedBox(
      fit: BoxFit.scaleDown,
      child: Text(
        widget.label,
        textAlign: TextAlign.center,
        style: UiTypography.label(widget.labelSize, color: color),
      ),
    ),
  );

  Widget _ember(double h) {
    final lip = h * _lipShare;
    final radius = BorderRadius.circular(h * 0.32);
    return Stack(
      fit: StackFit.expand,
      children: [
        Padding(
          padding: EdgeInsets.only(top: lip),
          child: DecoratedBox(
            decoration: BoxDecoration(
              color: UiPalette.emberLip,
              borderRadius: radius,
              boxShadow: [
                BoxShadow(
                  color: UiPalette.textShadow,
                  blurRadius: h * 0.18,
                  offset: Offset(0, h * 0.06),
                ),
              ],
            ),
          ),
        ),
        Padding(
          padding: EdgeInsets.only(
            top: _held ? lip : 0,
            bottom: _held ? 0 : lip,
          ),
          child: DecoratedBox(
            decoration: BoxDecoration(
              borderRadius: radius,
              border: Border.all(color: UiPalette.emberRim, width: h * 0.045),
              gradient: const LinearGradient(
                begin: Alignment.topCenter,
                end: Alignment.bottomCenter,
                colors: UiPalette.emberFace,
              ),
            ),
            child: Stack(
              fit: StackFit.expand,
              children: [
                _highlight(h, radius),
                _label(UiPalette.text),
              ],
            ),
          ),
        ),
      ],
    );
  }

  Widget _highlight(double h, BorderRadius radius) => Align(
    alignment: Alignment.topCenter,
    child: FractionallySizedBox(
      widthFactor: 0.9,
      heightFactor: 0.38,
      child: Padding(
        padding: EdgeInsets.only(top: h * 0.05),
        child: DecoratedBox(
          decoration: BoxDecoration(
            borderRadius: radius,
            gradient: const LinearGradient(
              begin: Alignment.topCenter,
              end: Alignment.bottomCenter,
              colors: [UiPalette.emberHighlight, Color(0x00FFD2A8)],
            ),
          ),
        ),
      ),
    ),
  );

  Widget _outlined(double h) => AnimatedScale(
    scale: _held ? _outlinedPressScale : 1,
    duration: const Duration(milliseconds: 80),
    child: DecoratedBox(
      decoration: BoxDecoration(
        color: UiPalette.outlinedFill,
        borderRadius: BorderRadius.circular(h / 2),
        border: Border.all(color: UiPalette.outlinedBorder, width: h * 0.06),
        boxShadow: [
          BoxShadow(color: UiPalette.textShadow, blurRadius: h * 0.2),
        ],
      ),
      child: Padding(
        padding: EdgeInsets.symmetric(horizontal: h * 0.4),
        child: _label(UiPalette.accent),
      ),
    ),
  );
}
