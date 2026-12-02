import 'package:flutter/foundation.dart';

import '../../core/persistence/best_score_book.dart';
import '../../core/simulation/round_rules.dart';
import '../../core/state/app_state.dart';

/// Run summary (§2.6 item 3).
@immutable
final class SummaryUiState {
  const SummaryUiState({
    required this.streak,
    required this.reason,
    required this.best,
    required this.isNewRecord,
    this.retryReady = true,
  });

  final int streak;
  final FailReason reason;

  /// Best score including this run.
  final int best;
  final bool isNewRecord;

  /// `false` while retry is still locked (the prompt is dimmed).
  final bool retryReady;

  @override
  bool operator ==(Object other) =>
      other is SummaryUiState &&
      other.streak == streak &&
      other.reason == reason &&
      other.best == best &&
      other.isNewRecord == isNewRecord &&
      other.retryReady == retryReady;

  @override
  int get hashCode =>
      Object.hash(streak, reason, best, isNewRecord, retryReady);

  @override
  String toString() =>
      'SummaryUiState($streak, $reason, best: $best, new: $isNewRecord, '
      'ready: $retryReady)';
}

/// `null` state = the summary is not on screen. Pure mapping: the record
/// verdict is read from [lastRecord], which the flow sets before the summary.
final class SummaryPresenter {
  SummaryPresenter({
    required ValueListenable<AppState> flow,
    required this._retryReady,
    required this._lastRecord,
    required this._onRetry,
  }) : _flow = flow,
       _state = ValueNotifier(null) {
    _state.value = _map(flow.value);
    _flow.addListener(_onChanged);
    _retryReady.addListener(_onChanged);
  }

  final ValueListenable<AppState> _flow;
  final ValueListenable<bool> _retryReady;
  final RecordResult Function() _lastRecord;
  final VoidCallback _onRetry;
  final ValueNotifier<SummaryUiState?> _state;

  ValueListenable<SummaryUiState?> get state => _state;

  void retryTapped() => _onRetry();

  void _onChanged() => _state.value = _map(_flow.value);

  SummaryUiState? _map(AppState app) => switch (app) {
    RunSummary(:final streak, :final reason) => _summary(streak, reason),
    StartMenu() || Playing() || RunEnding() => null,
  };

  SummaryUiState _summary(int streak, FailReason reason) {
    final result = _lastRecord();
    return SummaryUiState(
      streak: streak,
      reason: reason,
      best: result.best,
      isNewRecord: result.isNewRecord,
      retryReady: _retryReady.value,
    );
  }

  void dispose() {
    _flow.removeListener(_onChanged);
    _retryReady.removeListener(_onChanged);
    _state.dispose();
  }
}
