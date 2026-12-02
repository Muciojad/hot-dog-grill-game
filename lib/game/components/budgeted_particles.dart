import 'package:flame/components.dart';

import '../juice/particle_budget.dart';

/// A particle system that gives its grant back to the [ParticleBudget] once
/// Flame removes it (particle finished, or the world cleared).
final class BudgetedParticles extends ParticleSystemComponent {
  BudgetedParticles({
    required this._budget,
    required this._granted,
    required super.particle,
    required super.position,
    required super.priority,
  });

  final ParticleBudget _budget;
  final int _granted;

  @override
  void onRemove() {
    _budget.release(_granted);
    super.onRemove();
  }
}
