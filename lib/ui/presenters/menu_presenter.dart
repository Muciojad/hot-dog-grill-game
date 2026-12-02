import 'dart:async';

import 'package:flutter/foundation.dart';

import '../../config/config_repository.dart';
import '../../core/input/ble_link_status.dart';
import '../../core/input/input_source_selector.dart';
import '../../core/simulation/frame_dt.dart';

/// Start menu (§2.6 item 1): config source, active input, BLE button.
@immutable
final class MenuUiState {
  const MenuUiState({
    required this.configSource,
    required this.activeInput,
    required this.bleOffered,
    required this.bleStatus,
    required this.best,
  });

  final ConfigSource configSource;

  /// Best score stored before this session (the menu is shown only once).
  final int best;
  final InputKind activeInput;

  /// The "connect controller" button is shown at all.
  final bool bleOffered;
  final BleLinkStatus bleStatus;

  /// Tapping the button starts a connection (not one already underway).
  bool get bleConnectEnabled =>
      bleOffered &&
      switch (bleStatus) {
        BleIdle() || BleDisconnected() || BleFailed() => true,
        BleConnecting() || BleConnected() => false,
      };

  @override
  bool operator ==(Object other) =>
      other is MenuUiState &&
      other.configSource == configSource &&
      other.activeInput == activeInput &&
      other.bleOffered == bleOffered &&
      _statusKey(other.bleStatus) == _statusKey(bleStatus) &&
      other.best == best;

  @override
  int get hashCode => Object.hash(
    configSource,
    activeInput,
    bleOffered,
    _statusKey(bleStatus),
    best,
  );

  /// Payload-free statuses have no `==` of their own.
  static Object _statusKey(BleLinkStatus status) => switch (status) {
    BleFailed(:final reason) => reason,
    BleIdle() ||
    BleConnecting() ||
    BleConnected() ||
    BleDisconnected() => status.runtimeType,
  };

  @override
  String toString() =>
      'MenuUiState($configSource, $activeInput, ble: $bleOffered $bleStatus, '
      'best: $best)';
}

/// Re-reads the input selector every frame ([advance]), because it may fall
/// back (silent gyroscope) without telling anyone.
final class MenuPresenter implements LoopDriven {
  /// [connectBle] is `null` when the platform has no BLE controller support.
  MenuPresenter({
    required ConfigSource configSource,
    required int best,
    required this._selector,
    required this._onPlay,
    this._connectBle,
  }) : _state = ValueNotifier(
         MenuUiState(
           configSource: configSource,
           activeInput: _selector.active,
           bleOffered: _connectBle != null && _selector.canOfferBle,
           bleStatus: const BleIdle(),
           best: best,
         ),
       );

  final InputSourceSelector _selector;
  final Future<void> Function()? _connectBle;
  final VoidCallback _onPlay;
  final ValueNotifier<MenuUiState> _state;

  ValueListenable<MenuUiState> get state => _state;

  void playTapped() => _onPlay();

  void connectBleTapped() {
    final connect = _connectBle;
    if (connect == null || !_state.value.bleConnectEnabled) return;
    unawaited(connect());
  }

  void onBleStatus(BleLinkStatus status) => _refresh(status);

  @override
  void advance(double dtSec) => _refresh(_state.value.bleStatus);

  void _refresh(BleLinkStatus status) {
    final current = _state.value;
    final bleOffered = _connectBle != null && _selector.canOfferBle;
    if (identical(status, current.bleStatus) &&
        _selector.active == current.activeInput &&
        bleOffered == current.bleOffered) {
      return;
    }
    _state.value = MenuUiState(
      configSource: current.configSource,
      activeInput: _selector.active,
      bleOffered: bleOffered,
      bleStatus: status,
      best: current.best,
    );
  }

  void dispose() => _state.dispose();
}
