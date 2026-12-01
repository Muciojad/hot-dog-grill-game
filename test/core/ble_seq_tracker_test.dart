import 'package:flutter_test/flutter_test.dart';
import 'package:hot_dog_grill/core/input/ble_seq_tracker.dart';

void main() {
  late BleSeqTracker tracker;

  setUp(() => tracker = BleSeqTracker());

  test('first packet after creation is reported as first', () {
    expect(tracker.observe(500), isA<SeqFirst>());
  });

  test('consecutive packet has no losses', () {
    tracker.observe(5);
    expect(tracker.observe(6), const SeqInOrder(0));
  });

  test('gap reports the number of lost packets', () {
    tracker.observe(5);
    expect(tracker.observe(9), const SeqInOrder(3));
  });

  test('wrap from 65535 to 0 is in order without losses', () {
    tracker.observe(65535);
    expect(tracker.observe(0), const SeqInOrder(0));
  });

  test('losses are counted across the wrap', () {
    tracker.observe(65534);
    expect(tracker.observe(1), const SeqInOrder(2));
  });

  test('same seq is a duplicate', () {
    tracker.observe(10);
    expect(tracker.observe(10), isA<SeqDuplicate>());
  });

  test('older seq is stale', () {
    tracker.observe(10);
    expect(tracker.observe(9), isA<SeqStale>());
  });

  test('older seq across the wrap is stale', () {
    tracker.observe(0);
    expect(tracker.observe(65535), isA<SeqStale>());
  });

  test('forward jump of 32767 is in order, 32768 is stale', () {
    tracker.observe(0);
    expect(tracker.observe(32767), const SeqInOrder(32766));

    final other = BleSeqTracker()..observe(0);
    expect(other.observe(32768), isA<SeqStale>());
  });

  test('half-window boundary also holds across the wrap', () {
    tracker.observe(65535);
    expect(tracker.observe(32767), isA<SeqStale>());
    expect(tracker.observe(32766), const SeqInOrder(32766));
  });

  test('out-of-range input is normalised modulo 2^16', () {
    tracker.observe(65536);
    expect(tracker.observe(1), const SeqInOrder(0));
    expect(tracker.observe(-65535), isA<SeqDuplicate>());
  });

  test('stale and duplicate packets do not move the reference', () {
    tracker.observe(100);
    tracker.observe(90);
    tracker.observe(100);
    expect(tracker.observe(101), const SeqInOrder(0));
  });

  test('replayed old packet stays stale after newer ones arrive', () {
    tracker
      ..observe(1)
      ..observe(2)
      ..observe(3);
    expect(tracker.observe(2), isA<SeqStale>());
    expect(tracker.observe(1), isA<SeqStale>());
  });

  test('reset makes the next packet first again', () {
    tracker.observe(100);
    tracker.reset();
    expect(tracker.observe(3), isA<SeqFirst>());
    expect(tracker.observe(4), const SeqInOrder(0));
  });
}
