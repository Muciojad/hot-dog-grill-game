import 'package:flutter_test/flutter_test.dart';
import 'package:hot_dog_grill/core/simulation/round_rules.dart';
import 'package:hot_dog_grill/core/state/app_state.dart';
import 'package:hot_dog_grill/core/state/round_state.dart';

void main() {
  group('RoundState — allowed transitions', () {
    test('Spawning + SpawnCompleted -> Grilling', () {
      expect(const Spawning().on(const SpawnCompleted()), const Grilling());
    });

    test('Grilling + PackAccepted -> Packing', () {
      expect(const Grilling().on(const PackAccepted()), const Packing());
    });

    test('Grilling + RoundLost carries every fail reason into Failed', () {
      for (final reason in FailReason.values) {
        expect(const Grilling().on(RoundLost(reason)), Failed(reason));
      }
    });

    test('Packing + PackAnimationCompleted -> Spawning (next sausage)', () {
      expect(
        const Packing().on(const PackAnimationCompleted()),
        const Spawning(),
      );
    });

    test('full run: two sausages packed, third burnt', () {
      RoundState state = const Spawning();
      const events = <RoundEvent>[
        SpawnCompleted(),
        PackAccepted(),
        PackAnimationCompleted(),
        SpawnCompleted(),
        PackAccepted(),
        PackAnimationCompleted(),
        SpawnCompleted(),
        RoundLost(FailReason.burnt),
      ];
      final visited = <RoundState>[];
      for (final event in events) {
        state = state.on(event);
        visited.add(state);
      }
      expect(visited, const <RoundState>[
        Grilling(),
        Packing(),
        Spawning(),
        Grilling(),
        Packing(),
        Spawning(),
        Grilling(),
        Failed(FailReason.burnt),
      ]);
    });
  });

  group('RoundState — disallowed transitions are no-ops', () {
    const allowed = <(Type, Type)>{
      (Spawning, SpawnCompleted),
      (Grilling, PackAccepted),
      (Grilling, RoundLost),
      (Packing, PackAnimationCompleted),
    };
    final states = <RoundState>[
      const Spawning(),
      const Grilling(),
      const Packing(),
      for (final reason in FailReason.values) Failed(reason),
    ];
    final events = <RoundEvent>[
      const SpawnCompleted(),
      const PackAccepted(),
      for (final reason in FailReason.values) RoundLost(reason),
      const PackAnimationCompleted(),
    ];

    for (final state in states) {
      for (final event in events) {
        if (allowed.contains((state.runtimeType, event.runtimeType))) continue;
        test('$state + $event returns the same instance', () {
          expect(identical(state.on(event), state), isTrue);
        });
      }
    }

    test('second Push while Packing cannot pack twice', () {
      expect(const Packing().on(const PackAccepted()), const Packing());
    });

    test('Push during Spawning does not skip grilling', () {
      expect(const Spawning().on(const PackAccepted()), const Spawning());
    });

    test('late timeout during Packing does not turn a pack into a failure', () {
      expect(
        const Packing().on(const RoundLost(FailReason.timeout)),
        const Packing(),
      );
    });

    test('Failed keeps its original reason against a later RoundLost', () {
      const failed = Failed(FailReason.undercooked);
      expect(failed.on(const RoundLost(FailReason.burnt)), failed);
    });
  });

  group('RoundState — equality', () {
    test('Failed differs by reason', () {
      expect(
        const Failed(FailReason.burnt),
        isNot(const Failed(FailReason.timeout)),
      );
      expect(const Failed(FailReason.burnt), const Failed(FailReason.burnt));
    });

    test('payload-free states are not equal to each other', () {
      expect(const Spawning(), isNot(const Grilling()));
      expect(const Grilling(), isNot(const Packing()));
    });
  });

  group('RoundState — allowsRolling', () {
    test('the sausage rolls while landing and grilling', () {
      expect(const Spawning().allowsRolling, isTrue);
      expect(const Grilling().allowsRolling, isTrue);
    });

    test('the sausage is frozen while packing and after a failure', () {
      expect(const Packing().allowsRolling, isFalse);
      for (final reason in FailReason.values) {
        expect(Failed(reason).allowsRolling, isFalse, reason: '$reason');
      }
    });
  });

  group('AppState — allowed transitions', () {
    test('StartMenu + PlayRequested -> Playing', () {
      expect(const StartMenu().on(const PlayRequested()), const Playing());
    });

    test('Playing + RunEnded -> RunSummary with streak and reason', () {
      expect(
        const Playing().on(
          const RunEnded(streak: 7, reason: FailReason.timeout),
        ),
        const RunSummary(streak: 7, reason: FailReason.timeout),
      );
    });

    test(
      'Playing + RunEnded carries every fail reason, also with streak 0',
      () {
        for (final reason in FailReason.values) {
          expect(
            const Playing().on(RunEnded(streak: 0, reason: reason)),
            RunSummary(streak: 0, reason: reason),
          );
        }
      },
    );

    test('RunEnded rejects a negative streak', () {
      expect(
        () => RunEnded(streak: -1, reason: FailReason.burnt),
        throwsA(isA<AssertionError>()),
      );
    });

    test('RunSummary + RetryRequested -> Playing without the old streak', () {
      const summary = RunSummary(streak: 12, reason: FailReason.burnt);
      final next = summary.on(const RetryRequested());
      expect(next, const Playing());
      expect(next, isNot(isA<RunSummary>()));
    });

    test('full flow: menu -> play -> summary -> retry -> summary', () {
      AppState state = const StartMenu();
      state = state.on(const PlayRequested());
      state = state.on(const RunEnded(streak: 3, reason: FailReason.burnt));
      expect(state, const RunSummary(streak: 3, reason: FailReason.burnt));
      state = state.on(const RetryRequested());
      state = state.on(
        const RunEnded(streak: 0, reason: FailReason.undercooked),
      );
      expect(
        state,
        const RunSummary(streak: 0, reason: FailReason.undercooked),
      );
    });
  });

  group('AppState — disallowed transitions are no-ops', () {
    const allowed = <(Type, Type)>{
      (StartMenu, PlayRequested),
      (Playing, RunEnded),
      (RunSummary, RetryRequested),
    };
    const states = <AppState>[
      StartMenu(),
      Playing(),
      RunSummary(streak: 4, reason: FailReason.timeout),
    ];
    const events = <AppEvent>[
      PlayRequested(),
      RunEnded(streak: 9, reason: FailReason.burnt),
      RetryRequested(),
    ];

    for (final state in states) {
      for (final event in events) {
        if (allowed.contains((state.runtimeType, event.runtimeType))) continue;
        test('$state + $event returns the same instance', () {
          expect(identical(state.on(event), state), isTrue);
        });
      }
    }

    test('second RunEnded on summary does not overwrite the result', () {
      const summary = RunSummary(streak: 4, reason: FailReason.timeout);
      expect(
        summary.on(const RunEnded(streak: 0, reason: FailReason.burnt)),
        summary,
      );
    });
  });

  group('AppState — failure reveal', () {
    test('Playing + FailRevealStarted -> RunEnding with streak and reason', () {
      expect(
        const Playing().on(
          const FailRevealStarted(streak: 5, reason: FailReason.burnt),
        ),
        const RunEnding(streak: 5, reason: FailReason.burnt),
      );
    });

    test('RunEnding + FailRevealFinished -> RunSummary with its result', () {
      expect(
        const RunEnding(
          streak: 2,
          reason: FailReason.timeout,
        ).on(const FailRevealFinished()),
        const RunSummary(streak: 2, reason: FailReason.timeout),
      );
    });

    test('FailRevealStarted rejects a negative streak', () {
      expect(
        () => FailRevealStarted(streak: -1, reason: FailReason.burnt),
        throwsA(isA<AssertionError>()),
      );
    });

    const allowed = <(Type, Type)>{
      (StartMenu, PlayRequested),
      (Playing, RunEnded),
      (Playing, FailRevealStarted),
      (RunEnding, FailRevealFinished),
      (RunSummary, RetryRequested),
    };
    const states = <AppState>[
      StartMenu(),
      Playing(),
      RunEnding(streak: 1, reason: FailReason.undercooked),
      RunSummary(streak: 4, reason: FailReason.timeout),
    ];
    const events = <AppEvent>[
      PlayRequested(),
      RunEnded(streak: 9, reason: FailReason.burnt),
      FailRevealStarted(streak: 9, reason: FailReason.burnt),
      FailRevealFinished(),
      RetryRequested(),
    ];
    for (final state in states) {
      for (final event in events) {
        if (allowed.contains((state.runtimeType, event.runtimeType))) continue;
        test('$state + $event returns the same instance', () {
          expect(identical(state.on(event), state), isTrue);
        });
      }
    }

    test('retry during the reveal cannot skip the summary', () {
      const ending = RunEnding(streak: 3, reason: FailReason.burnt);
      expect(identical(ending.on(const RetryRequested()), ending), isTrue);
    });

    test('RunEnding compares streak and reason', () {
      const a = RunEnding(streak: 3, reason: FailReason.burnt);
      expect(a, const RunEnding(streak: 3, reason: FailReason.burnt));
      expect(a, isNot(const RunEnding(streak: 3, reason: FailReason.timeout)));
      expect(a, isNot(const RunSummary(streak: 3, reason: FailReason.burnt)));
    });
  });

  group('AppState — equality', () {
    test('RunSummary compares streak and reason', () {
      const a = RunSummary(streak: 3, reason: FailReason.burnt);
      expect(a, const RunSummary(streak: 3, reason: FailReason.burnt));
      expect(a, isNot(const RunSummary(streak: 4, reason: FailReason.burnt)));
      expect(a, isNot(const RunSummary(streak: 3, reason: FailReason.timeout)));
    });
  });
}
