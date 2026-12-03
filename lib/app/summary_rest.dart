import 'package:flutter/foundation.dart';

import '../core/state/app_state.dart';

/// Lets the game loop rest on the summary once retry is open: the retry lock
/// counts loop time, so the loop must run until it is over (R-041).
final class SummaryRest {
  SummaryRest({
    required this._flow,
    required this._retryReady,
    required this._onChanged,
  }) {
    _flow.addListener(_update);
    _retryReady.addListener(_update);
    _update();
  }

  final ValueListenable<AppState> _flow;
  final ValueListenable<bool> _retryReady;
  final ValueChanged<bool> _onChanged;
  bool? _resting;

  void _update() {
    final resting = _flow.value is RunSummary && _retryReady.value;
    if (resting == _resting) return;
    _resting = resting;
    _onChanged(resting);
  }

  void dispose() {
    _flow.removeListener(_update);
    _retryReady.removeListener(_update);
  }
}
