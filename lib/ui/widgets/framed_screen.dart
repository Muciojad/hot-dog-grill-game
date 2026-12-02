import 'package:flutter/widgets.dart';

import '../art/ui_art.dart';
import 'nine_slice_box.dart';

/// Full-screen plate: the field frame stretched over the whole screen, a
/// vertical [scrim] in its opening (opaque where it must hide the bottom
/// panel) and [builder]'s content laid inside the opening.
class FramedScreen extends StatelessWidget {
  const FramedScreen({
    required this.scrim,
    required this.scrimStops,
    required this.builder,
    super.key,
  });

  // Frame image pixels the scrim reaches under the frame, so the soft inner
  // edge of the opening never lets the game or panel show through.
  static const double _bleedPx = 14;

  final List<Color> scrim;
  final List<double> scrimStops;

  /// Gets the opening's width, the unit of the overlays' sizes.
  final Widget Function(BuildContext context, double width) builder;

  @override
  Widget build(BuildContext context) {
    return LayoutBuilder(
      builder: (context, constraints) {
        final scale = constraints.maxWidth / UiArt.fieldFrameWidth;
        final bleed = _bleedPx * scale;
        return Stack(
          fit: StackFit.expand,
          children: [
            Padding(
              padding: EdgeInsets.fromLTRB(
                UiArt.fieldOpeningLeft * scale - bleed,
                UiArt.fieldOpeningTop * scale - bleed,
                UiArt.fieldOpeningRight * scale - bleed,
                UiArt.fieldOpeningBottom * scale - bleed,
              ),
              child: ClipRRect(
                borderRadius: BorderRadius.circular(
                  UiArt.fieldOpeningCornerRadius * scale + bleed,
                ),
                child: DecoratedBox(
                  decoration: BoxDecoration(
                    gradient: LinearGradient(
                      begin: Alignment.topCenter,
                      end: Alignment.bottomCenter,
                      colors: scrim,
                      stops: scrimStops,
                    ),
                  ),
                  child: Padding(
                    padding: EdgeInsets.all(bleed),
                    child: builder(context, UiArt.fieldOpeningWidth * scale),
                  ),
                ),
              ),
            ),
            const IgnorePointer(
              child: NineSliceBox(
                slice: UiArt.fieldFrame,
                fit: NineSliceFit.width,
              ),
            ),
          ],
        );
      },
    );
  }
}
