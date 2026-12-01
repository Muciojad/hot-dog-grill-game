/// Result of observing one packet sequence number.
sealed class SeqObservation {
  const SeqObservation();
}

final class SeqFirst extends SeqObservation {
  const SeqFirst();
}

final class SeqInOrder extends SeqObservation {
  const SeqInOrder(this.lost);

  /// Packets skipped between the previous accepted one and this one.
  final int lost;

  @override
  bool operator ==(Object other) => other is SeqInOrder && other.lost == lost;

  @override
  int get hashCode => lost.hashCode;

  @override
  String toString() => 'SeqInOrder(lost: $lost)';
}

final class SeqDuplicate extends SeqObservation {
  const SeqDuplicate();
}

/// Late, reordered or replayed packet (behind the last accepted one).
final class SeqStale extends SeqObservation {
  const SeqStale();
}

/// Tracks uint16 `seqNum` with serial-number arithmetic (wrap-safe):
/// a forward distance of 1..32767 is in order, 32768..65535 is stale.
/// Duplicate and stale packets do not move the tracker.
final class BleSeqTracker {
  static const _modulus = 0x10000;
  static const _halfWindow = 0x8000;

  int? _last;

  SeqObservation observe(int seqNum) {
    final seq = seqNum % _modulus;
    final last = _last;
    if (last == null) {
      _last = seq;
      return const SeqFirst();
    }
    final distance = (seq - last) % _modulus;
    if (distance == 0) return const SeqDuplicate();
    if (distance >= _halfWindow) return const SeqStale();
    _last = seq;
    return SeqInOrder(distance - 1);
  }

  /// Call on every new connection — the device restarts its counter.
  void reset() => _last = null;
}
