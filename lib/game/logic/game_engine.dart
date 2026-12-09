import 'dart:math';

import 'package:flutter/widgets.dart';
import '../models/game_state.dart';

class GameEngine {
  GameEngine({Random? random})
      : _random = random ?? Random(),
        state = GameState.initial();

  static const int targetsToWin = 10;
  static const int pointsPerTarget = 10;
  static const int startingLives = 3;
  static const double radius = 14;
  static const double targetRadius = 12;

  final Random _random;
  GameState state;

  void reset(Size size) {
    final center = Offset(size.width / 2, size.height / 2);
    final obstacles = <Rect>[
      Rect.fromLTRB(size.width * .12, size.height * .30, size.width * .45,
          size.height * .35),
      Rect.fromLTRB(size.width * .55, size.height * .60, size.width * .88,
          size.height * .65),
      Rect.fromLTRB(size.width * .20, size.height * .78, size.width * .60,
          size.height * .83),
      Rect.fromLTRB(size.width * .68, size.height * .28, size.width * .94,
          size.height * .33),
      Rect.fromLTRB(size.width * .08, size.height * .52, size.width * .34,
          size.height * .57),
      Rect.fromLTRB(size.width * .65, size.height * .84, size.width * .92,
          size.height * .89),
    ];
    state = GameState(
      size: size,
      ball: center,
      velocity: Offset.zero,
      target: center,
      obstacles: List.unmodifiable(obstacles),
      score: 0,
      lives: startingLives,
      targetsCollected: 0,
      status: GameStatus.ready,
    );
    _relocateTarget();
  }

  void start() {
    if (state.status == GameStatus.ready && state.size.width >= 40) {
      state = state.copyWith(status: GameStatus.running);
    }
  }

  bool hits(Offset point, double objectRadius, Rect rect) {
    final nearest = Offset(
      point.dx.clamp(rect.left, rect.right).toDouble(),
      point.dy.clamp(rect.top, rect.bottom).toDouble(),
    );
    return (point - nearest).distance <= objectRadius;
  }

  /// Returns 1 for a target, -1 for a collision, and 0 otherwise.
  int step(Offset tilt, double dt) {
    if (state.status != GameStatus.running ||
        state.size.width < 40 ||
        state.size.height < 40) {
      return 0;
    }

    final levelOffset = state.level - 1;
    final acceleration = 95 * (1 + .12 * levelOffset);
    final speedLimit = min(600.0, 450.0 + 35.0 * levelOffset);
    var velocity = (state.velocity + tilt * (acceleration * dt)) *
        pow(.97, dt * 60).toDouble();
    if (velocity.distance > speedLimit) {
      velocity = velocity / velocity.distance * speedLimit;
    }

    final next = state.ball + velocity * dt;
    if (next.dx < radius || next.dx > state.size.width - radius) {
      velocity = Offset(-velocity.dx * .65, velocity.dy);
    }
    if (next.dy < radius || next.dy > state.size.height - radius) {
      velocity = Offset(velocity.dx, -velocity.dy * .65);
    }
    final ball = Offset(
      next.dx.clamp(radius, state.size.width - radius).toDouble(),
      next.dy.clamp(radius, state.size.height - radius).toDouble(),
    );

    if (state.activeObstacles.any((rect) => hits(ball, radius, rect))) {
      final lives = state.lives - 1;
      state = state.copyWith(
        ball: Offset(state.size.width / 2, state.size.height / 2),
        velocity: Offset.zero,
        lives: lives,
        status: lives == 0 ? GameStatus.lost : state.status,
      );
      return -1;
    }

    if ((ball - state.target).distance <= radius + targetRadius) {
      final targetsCollected = state.targetsCollected + 1;
      state = state.copyWith(
        ball: ball,
        velocity: velocity,
        score: state.score + pointsPerTarget,
        targetsCollected: targetsCollected,
        status: targetsCollected == targetsToWin
            ? GameStatus.won
            : GameStatus.running,
      );
      if (state.status != GameStatus.won) {
        _relocateTarget();
      }
      return 1;
    }

    state = state.copyWith(ball: ball, velocity: velocity);
    return 0;
  }

  void _relocateTarget() {
    final width = max(0.0, state.size.width - 40);
    final height = max(0.0, state.size.height - 40);
    for (var attempt = 0; attempt < 300; attempt++) {
      final candidate = Offset(
        20 + _random.nextDouble() * width,
        20 + _random.nextDouble() * height,
      );
      if ((candidate - state.ball).distance > radius + targetRadius + 12 &&
          !state.activeObstacles
              .any((rect) => hits(candidate, targetRadius + 4, rect))) {
        state = state.copyWith(target: candidate);
        return;
      }
    }
    state = state.copyWith(
      target: Offset(state.size.width / 2, state.size.height * .15),
    );
  }
}
