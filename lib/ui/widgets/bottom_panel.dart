import 'package:flutter/widgets.dart';

import '../art/ui_art.dart';

/// Bottom panel under the game field: the full-width cook bar (a
/// `CookProgressBar`) and an optional controls row (`null` keeps the plate
/// empty there). All sizes follow the panel width; the sound toggle lives in
/// the HUD.
class BottomPanel extends StatelessWidget {
  const BottomPanel({required this.cookBar, this.controls, super.key});

  final Widget cookBar;
  final Widget? controls;

  @override
  Widget build(BuildContext context) {
    return LayoutBuilder(
      builder: (context, constraints) {
        final w = constraints.maxWidth;
        return DecoratedBox(
          // The frame is always 9:16, so the plate's aspect always fits.
          decoration: const BoxDecoration(
            image: DecorationImage(
              image: AssetImage(UiArt.panel),
              fit: BoxFit.fill,
            ),
          ),
          child: Padding(
            padding: EdgeInsets.fromLTRB(
              w * 0.06,
              w * 0.045,
              w * 0.06,
              w * 0.045,
            ),
            child: Column(
              children: [
                SizedBox(
                  height: w * 0.17,
                  width: double.infinity,
                  child: cookBar,
                ),
                SizedBox(height: w * 0.03),
                Expanded(child: controls ?? const SizedBox.shrink()),
              ],
            ),
          ),
        );
      },
    );
  }
}
