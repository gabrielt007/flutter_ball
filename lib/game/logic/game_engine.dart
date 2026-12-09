import 'dart:math';

import 'package:flutter/widgets.dart';
import '../models/game_state.dart';

enum GameEvent {
  none,
  targetCollected,
  obstacleHit,
  shieldUsed,
  powerUpCollected,
  asteroidHit,
}

class GameEngine {
  GameEngine({Random? random})
      : _random = random ?? Random(),
        state = GameState.initial();

  static const int targetsToWin = 10;
  static const int pointsPerTarget = 10;
  static const int startingLives = 3;
  static const int maximumInfiniteLives = 10;
  static const int targetsPerPowerUp = 4;
  static const double timeAttackDuration = 60;
  static const double comboWindowDuration = 3;
  static const double doubleScoreDuration = 8;
  static const double radius = 14;
  static const double targetRadius = 12;

  final Random _random;
  late List<Offset> _obstacleVelocities;
  GameState state;

  void reset(Size size, {GameMode mode = GameMode.classic}) {
    _obstacleVelocities = [
      const Offset(30, 0),
      const Offset(-24, 0),
      const Offset(20, 0),
      const Offset(-32, 0),
      const Offset(26, 0),
      const Offset(-18, 0),
    ];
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
      mode: mode,
      timeRemaining: mode == GameMode.timeAttack ? timeAttackDuration : 0,
      combo: 0,
      comboWindowRemaining: 0,
      powerUpVisible: false,
      powerUpPosition: Offset.zero,
      powerUpType: PowerUpType.shield,
      shielded: false,
      doubleScoreRemaining: 0,
      asteroidVisible: false,
      asteroidPosition: Offset.zero,
      asteroidVelocity: Offset.zero,
      asteroidSpawnRemaining:
          mode == GameMode.infiniteSpace ? _nextAsteroidDelay() : 0,
    );
    _relocateTarget();
  }

  void selectMode(GameMode mode, {bool infiniteUnlocked = false}) {
    if (state.status != GameStatus.ready) return;
    if (mode == GameMode.infiniteSpace && !infiniteUnlocked) return;
    state = state.copyWith(
      mode: mode,
      timeRemaining: mode == GameMode.timeAttack ? timeAttackDuration : 0,
      shielded: false,
      asteroidVisible: false,
      asteroidSpawnRemaining:
          mode == GameMode.infiniteSpace ? _nextAsteroidDelay() : 0,
    );
  }

  void start() {
    if (state.status == GameStatus.ready &&
        state.size.width >= 40 &&
        state.size.height >= 40) {
      state = state.copyWith(status: GameStatus.running);
    }
  }

  void pause() {
    if (state.status == GameStatus.running) {
      state = state.copyWith(status: GameStatus.paused);
    }
  }

  void resume() {
    if (state.status == GameStatus.paused) {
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

  GameEvent step(Offset tilt, double dt) {
    if (state.status != GameStatus.running ||
        state.size.width < 40 ||
        state.size.height < 40) {
      return GameEvent.none;
    }

    final elapsed = max(0.0, dt);
    final comboWindowRemaining = max(0.0, state.comboWindowRemaining - elapsed);
    final doubleScoreRemaining = max(0.0, state.doubleScoreRemaining - elapsed);
    final timeRemaining = state.mode == GameMode.timeAttack
        ? max(0.0, state.timeRemaining - elapsed)
        : state.timeRemaining;
    state = state.copyWith(
      combo: comboWindowRemaining > 0 ? state.combo : 0,
      comboWindowRemaining: comboWindowRemaining,
      doubleScoreRemaining: doubleScoreRemaining,
      timeRemaining: timeRemaining,
    );
    if (state.mode == GameMode.timeAttack && timeRemaining == 0) {
      state = state.copyWith(status: GameStatus.finished);
      return GameEvent.none;
    }

    if (state.mode == GameMode.infiniteSpace) {
      _moveObstacles(elapsed);
      _updateAsteroid(elapsed);
    }

    final levelOffset = state.level - 1;
    final fireBoost = state.ballOnFire ? 1.25 : 1.0;
    final acceleration = 95 * (1 + .12 * levelOffset) * fireBoost;
    final speedLimit = min(600.0, 450.0 + 35.0 * levelOffset) * fireBoost;
    var velocity = (state.velocity + tilt * (acceleration * elapsed)) *
        pow(.97, elapsed * 60).toDouble();
    if (velocity.distance > speedLimit) {
      velocity = velocity / velocity.distance * speedLimit;
    }

    final next = state.ball + velocity * elapsed;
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

    if (state.mode == GameMode.infiniteSpace &&
        state.asteroidVisible &&
        (ball - state.asteroidPosition).distance <= radius + 16) {
      final lives = max(0, state.lives - 2);
      state = state.copyWith(
        ball: Offset(state.size.width / 2, state.size.height / 2),
        velocity: Offset.zero,
        lives: lives,
        status: lives == 0 ? GameStatus.lost : state.status,
        combo: 0,
        comboWindowRemaining: 0,
        asteroidVisible: false,
        asteroidSpawnRemaining: _nextAsteroidDelay(),
      );
      return GameEvent.asteroidHit;
    }

    if (state.activeObstacles.any((rect) => hits(ball, radius, rect))) {
      if (state.shielded && state.mode != GameMode.infiniteSpace) {
        state = state.copyWith(
          ball: Offset(state.size.width / 2, state.size.height / 2),
          velocity: Offset.zero,
          shielded: false,
          combo: 0,
          comboWindowRemaining: 0,
        );
        return GameEvent.shieldUsed;
      }

      final lives = state.lives - 1;
      state = state.copyWith(
        ball: Offset(state.size.width / 2, state.size.height / 2),
        velocity: Offset.zero,
        lives: lives,
        status: lives == 0 ? GameStatus.lost : state.status,
        combo: 0,
        comboWindowRemaining: 0,
      );
      return GameEvent.obstacleHit;
    }

    if (state.powerUpVisible &&
        (ball - state.powerUpPosition).distance <= radius + 14) {
      final lives = state.powerUpType == PowerUpType.heart
          ? min(state.maxLives, state.lives + 1)
          : state.lives;
      state = state.copyWith(
        ball: ball,
        velocity: velocity,
        powerUpVisible: false,
        lives: lives,
        shielded: state.mode != GameMode.infiniteSpace &&
                state.powerUpType == PowerUpType.shield
            ? true
            : state.shielded,
        doubleScoreRemaining: state.powerUpType == PowerUpType.doubleScore
            ? doubleScoreDuration
            : state.doubleScoreRemaining,
      );
      return GameEvent.powerUpCollected;
    }

    if ((ball - state.target).distance <= radius + targetRadius) {
      final targetsCollected = state.targetsCollected + 1;
      final combo = state.comboWindowRemaining > 0 ? state.combo + 1 : 1;
      final multiplier = combo >= 6
          ? 3
          : combo >= 3
              ? 2
              : 1;
      final powerUpMultiplier = state.doubleScoreActive ? 2 : 1;
      final score =
          state.score + pointsPerTarget * multiplier * powerUpMultiplier;
      final status =
          state.mode == GameMode.classic && targetsCollected == targetsToWin
              ? GameStatus.won
              : GameStatus.running;
      state = state.copyWith(
        ball: ball,
        velocity: velocity,
        score: score,
        targetsCollected: targetsCollected,
        combo: combo,
        comboWindowRemaining: comboWindowDuration,
        status: status,
      );

      if (status != GameStatus.won) {
        _relocateTarget();
        if (targetsCollected % targetsPerPowerUp == 0 &&
            !state.powerUpVisible) {
          final type = _powerUpFor(targetsCollected);
          if (type != PowerUpType.heart || state.lives < maximumInfiniteLives) {
            state = state.copyWith(
              powerUpVisible: true,
              powerUpType: type,
            );
            _relocatePowerUp();
          }
        }
      }
      return GameEvent.targetCollected;
    }

    if (ball != state.ball || velocity != state.velocity) {
      state = state.copyWith(ball: ball, velocity: velocity);
    }
    return GameEvent.none;
  }

  PowerUpType _powerUpFor(int targetsCollected) {
    if (state.mode == GameMode.infiniteSpace) {
      if (targetsCollected % 8 == 0 || state.lives >= maximumInfiniteLives) {
        return PowerUpType.doubleScore;
      }
      return PowerUpType.heart;
    }
    return (targetsCollected ~/ targetsPerPowerUp).isOdd
        ? PowerUpType.shield
        : PowerUpType.doubleScore;
  }

  void _moveObstacles(double dt) {
    final moved = <Rect>[];
    for (var i = 0; i < state.obstacles.length; i++) {
      var obstacle = state.obstacles[i].shift(_obstacleVelocities[i] * dt);
      var velocity = _obstacleVelocities[i];
      if (obstacle.left < 0) {
        obstacle = obstacle.shift(Offset(-obstacle.left, 0));
        velocity = Offset(velocity.dx.abs(), velocity.dy);
      } else if (obstacle.right > state.size.width) {
        obstacle = obstacle.shift(Offset(state.size.width - obstacle.right, 0));
        velocity = Offset(-velocity.dx.abs(), velocity.dy);
      }
      _obstacleVelocities[i] = velocity;
      moved.add(obstacle);
    }
    state = state.copyWith(obstacles: moved);
  }

  void _updateAsteroid(double dt) {
    if (state.asteroidVisible) {
      final position = state.asteroidPosition + state.asteroidVelocity * dt;
      if (position.dx < -24 || position.dx > state.size.width + 24) {
        state = state.copyWith(
          asteroidVisible: false,
          asteroidPosition: position,
          asteroidSpawnRemaining: _nextAsteroidDelay(),
        );
      } else {
        state = state.copyWith(asteroidPosition: position);
      }
      return;
    }

    final remaining = max(0.0, state.asteroidSpawnRemaining - dt);
    if (remaining > 0) {
      state = state.copyWith(asteroidSpawnRemaining: remaining);
      return;
    }

    final fromLeft = _random.nextBool();
    final yRange = max(1.0, state.size.height - 52);
    final y = 26 + _random.nextDouble() * yRange;
    final speed = 28 + _random.nextDouble() * 18;
    state = state.copyWith(
      asteroidVisible: true,
      asteroidPosition: Offset(fromLeft ? -20 : state.size.width + 20, y),
      asteroidVelocity: Offset(fromLeft ? speed : -speed, 0),
      asteroidSpawnRemaining: 0,
    );
  }

  double _nextAsteroidDelay() => 12 + _random.nextDouble() * 14;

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
              .any((rect) => hits(candidate, targetRadius + 4, rect)) &&
          (!state.powerUpVisible ||
              (candidate - state.powerUpPosition).distance >
                  targetRadius + 14)) {
        state = state.copyWith(target: candidate);
        return;
      }
    }
    state = state.copyWith(
      target: Offset(state.size.width / 2, state.size.height * .15),
    );
  }

  void _relocatePowerUp() {
    final width = max(0.0, state.size.width - 40);
    final height = max(0.0, state.size.height - 40);
    for (var attempt = 0; attempt < 300; attempt++) {
      final candidate = Offset(
        20 + _random.nextDouble() * width,
        20 + _random.nextDouble() * height,
      );
      if ((candidate - state.ball).distance > radius + 14 &&
          (candidate - state.target).distance > targetRadius + 14 &&
          !state.activeObstacles.any((rect) => hits(candidate, 18, rect))) {
        state = state.copyWith(powerUpPosition: candidate);
        return;
      }
    }
    state = state.copyWith(
      powerUpPosition: Offset(state.size.width / 2, state.size.height * .15),
    );
  }
}
