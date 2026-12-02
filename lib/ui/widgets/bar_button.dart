import 'package:flutter/widgets.dart';

import '../art/ui_art.dart';
import 'nine_slice_box.dart';

/// Text label on the dark `bar` plate; scales with its height.
/// A `null` [onTap] shows the button dimmed and ignores taps.
class BarButton extends StatelessWidget {
  const BarButton({required this.label, required this.onTap, super.key});

  static const double _disabledOpacity = 0.45;

  final String label;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    final enabled = onTap != null;
    return Semantics(
      button: true,
      enabled: enabled,
      label: label,
      excludeSemantics: true,
      child: GestureDetector(
        behavior: HitTestBehavior.opaque,
        onTap: onTap,
        child: Opacity(
          opacity: enabled ? 1 : _disabledOpacity,
          child: LayoutBuilder(
            builder: (context, constraints) {
              final h = constraints.maxHeight;
              return NineSliceBox(
                slice: UiArt.bar,
                padding: EdgeInsets.symmetric(horizontal: h * 0.4),
                child: Center(
                  child: FittedBox(
                    fit: BoxFit.scaleDown,
                    child: Text(
                      label,
                      maxLines: 1,
                      style: TextStyle(
                        fontSize: h * 0.42,
                        fontWeight: FontWeight.w800,
                        letterSpacing: h * 0.03,
                      ),
                    ),
                  ),
                ),
              );
            },
          ),
        ),
      ),
    );
  }
}
