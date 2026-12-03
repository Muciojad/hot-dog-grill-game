import 'package:flutter/scheduler.dart';
import 'package:flutter/widgets.dart';

import '../core/simulation/round_rules.dart';
import '../ui/overlays/summary_overlay.dart';
import '../ui/presenters/summary_presenter.dart';

/// Paints a sample summary (a burnt run with a new record) under the
/// loading screen for [frames] frames, then calls [onDone]: its first
/// entrance in a run no longer stutters on text layout and shader setup.
class UiWarmUp extends StatefulWidget {
  const UiWarmUp({required this.onDone, this.frames = 6, super.key});

  final VoidCallback onDone;
  final int frames;

  static const SummaryUiState _sample = SummaryUiState(
    streak: 12,
    reason: FailReason.burnt,
    best: 12,
    isNewRecord: true,
  );

  @override
  State<UiWarmUp> createState() => _UiWarmUpState();
}

class _UiWarmUpState extends State<UiWarmUp> {
  late int _framesLeft = widget.frames;

  @override
  void initState() {
    super.initState();
    _afterFrame();
  }

  void _afterFrame() {
    SchedulerBinding.instance
      ..addPostFrameCallback((_) {
        if (!mounted) return;
        if (--_framesLeft <= 0) {
          widget.onDone();
        } else {
          _afterFrame();
        }
      })
      ..scheduleFrame();
  }

  @override
  Widget build(BuildContext context) => SummaryOverlay(
    state: UiWarmUp._sample,
    onRetry: () {},
    intro: Duration.zero,
  );
}
