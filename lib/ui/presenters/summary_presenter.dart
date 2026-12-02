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
  });

  final int streak;
  final FailReason reason;

  /// Best score including this run.
  final int best;
  final bool isNewRecord;

  @override
  bool operator ==(Object other) =>
      other is SummaryUiState &&
      other.streak == streak &&
      other.reason == reason &&
      other.best == best &&
      other.isNewRecord == isNewRecord;

  @override
  int get hashCode => Object.hash(streak, reason, best, isNewRecord);

  @override
  String toString() =>
      'SummaryUiState($streak, $reason, best: $best, new: $isNewRecord)';
}

/// `null` state = the summary is not on screen. Each entry into the summary
/// counts the run against the best score exactly once.
final class SummaryPresenter {
  SummaryPresenter({
    required ValueListenable<AppState> flow,
    required this._bestScores,
    required this._onRetry,
  }) : _flow = flow,
       _state = ValueNotifier(null) {
    _state.value = _map(flow.value);
    _flow.addListener(_onFlowChanged);
  }

  final ValueListenable<AppState> _flow;
  final BestScoreBook _bestScores;
  final VoidCallback _onRetry;
  final ValueNotifier<SummaryUiState?> _state;

  ValueListenable<SummaryUiState?> get state => _state;

  void retryTapped() => _onRetry();

  void _onFlowChanged() => _state.value = _map(_flow.value);

  SummaryUiState? _map(AppState app) => switch (app) {
    RunSummary(:final streak, :final reason) => _summary(streak, reason),
    StartMenu() || Playing() => null,
  };

  SummaryUiState _summary(int streak, FailReason reason) {
    final result = _bestScores.record(streak);
    return SummaryUiState(
      streak: streak,
      reason: reason,
      best: result.best,
      isNewRecord: result.isNewRecord,
    );
  }

  void dispose() {
    _flow.removeListener(_onFlowChanged);
    _state.dispose();
  }
}
