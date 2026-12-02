import 'package:flutter/foundation.dart';

import '../../core/simulation/round_rules.dart';
import '../../core/state/app_state.dart';

/// Run summary (§2.6 item 3). Best score and NEW RECORD arrive in R-021.
@immutable
final class SummaryUiState {
  const SummaryUiState({required this.streak, required this.reason});

  final int streak;
  final FailReason reason;

  @override
  bool operator ==(Object other) =>
      other is SummaryUiState &&
      other.streak == streak &&
      other.reason == reason;

  @override
  int get hashCode => Object.hash(streak, reason);

  @override
  String toString() => 'SummaryUiState($streak, $reason)';
}

/// `null` state = the summary is not on screen.
final class SummaryPresenter {
  SummaryPresenter({
    required ValueListenable<AppState> flow,
    required this._onRetry,
  }) : _flow = flow,
       _state = ValueNotifier(_map(flow.value)) {
    _flow.addListener(_onFlowChanged);
  }

  final ValueListenable<AppState> _flow;
  final VoidCallback _onRetry;
  final ValueNotifier<SummaryUiState?> _state;

  ValueListenable<SummaryUiState?> get state => _state;

  void retryTapped() => _onRetry();

  void _onFlowChanged() => _state.value = _map(_flow.value);

  static SummaryUiState? _map(AppState app) => switch (app) {
    RunSummary(:final streak, :final reason) => SummaryUiState(
      streak: streak,
      reason: reason,
    ),
    StartMenu() || Playing() => null,
  };

  void dispose() {
    _flow.removeListener(_onFlowChanged);
    _state.dispose();
  }
}
