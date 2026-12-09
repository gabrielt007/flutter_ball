import 'package:flutter_test/flutter_test.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_gravity_ball/game/logic/game_engine.dart';
import 'package:flutter_gravity_ball/game/models/game_state.dart';

void main() {
  test('collecting targets scores points and progressively adds difficulty',
      () {
    final game = GameEngine()..reset(const Size(320, 500));
    game.start();

    for (var target = 0; target < 3; target++) {
      game.state = game.state.copyWith(target: game.state.ball);
      expect(game.step(Offset.zero, .016), GameEvent.targetCollected);
    }

    expect(game.state.score, 40);
    expect(game.state.targetsCollected, 3);
    expect(game.state.level, 2);
    expect(game.state.activeObstacleCount, 4);
    expect(game.state.combo, 3);
    expect(game.state.comboMultiplier, 2);
  });

  test('collecting the required targets wins the game', () {
    final game = GameEngine()..reset(const Size(320, 500));
    game.start();

    for (var target = 0; target < GameEngine.targetsToWin; target++) {
      game.state = game.state.copyWith(target: game.state.ball);
      expect(game.step(Offset.zero, .016), GameEvent.targetCollected);
    }

    expect(game.state.score, 230);
    expect(game.state.status, GameStatus.won);
    expect(game.step(Offset.zero, .016), GameEvent.none);
  });

  test('three obstacle collisions end the game and block further movement', () {
    final game = GameEngine()..reset(const Size(320, 500));
    game.start();

    for (var collision = 0; collision < GameEngine.startingLives; collision++) {
      game.state = game.state.copyWith(ball: game.state.obstacles.first.center);
      expect(game.step(Offset.zero, .016), GameEvent.obstacleHit);
    }

    expect(game.state.lives, 0);
    expect(game.state.status, GameStatus.lost);
    expect(game.step(const Offset(6, 0), .016), GameEvent.none);
  });

  test('time attack ends after its countdown reaches zero', () {
    final game = GameEngine()
      ..reset(const Size(320, 500), mode: GameMode.timeAttack);
    game.start();
    game.state = game.state.copyWith(timeRemaining: .01);

    expect(game.step(Offset.zero, .02), GameEvent.none);
    expect(game.state.timeRemaining, 0);
    expect(game.state.status, GameStatus.finished);
  });

  test('pause preserves the session and resume continues the timer', () {
    final game = GameEngine()
      ..reset(const Size(320, 500), mode: GameMode.timeAttack)
      ..start();
    game.pause();

    expect(game.step(Offset.zero, 5), GameEvent.none);
    expect(game.state.status, GameStatus.paused);
    expect(game.state.timeRemaining, GameEngine.timeAttackDuration);

    game.resume();
    game.step(Offset.zero, .1);
    expect(game.state.status, GameStatus.running);
    expect(game.state.timeRemaining, closeTo(59.9, .001));
  });

  test('combo expires when targets are not collected in time', () {
    final game = GameEngine()..reset(const Size(320, 500));
    game.start();
    for (var target = 0; target < 3; target++) {
      game.state = game.state.copyWith(target: game.state.ball);
      game.step(Offset.zero, .016);
    }

    expect(game.state.comboMultiplier, 2);
    game.step(Offset.zero, GameEngine.comboWindowDuration + .1);
    expect(game.state.combo, 0);

    game.state = game.state.copyWith(target: game.state.ball);
    game.step(Offset.zero, .016);
    expect(game.state.combo, 1);
    expect(game.state.score, 50);
  });

  test('shield pickup absorbs one collision without consuming a life', () {
    final game = GameEngine()..reset(const Size(320, 500));
    game.start();
    for (var target = 0; target < GameEngine.targetsPerPowerUp; target++) {
      game.state = game.state.copyWith(target: game.state.ball);
      game.step(Offset.zero, .016);
    }
    expect(game.state.powerUpVisible, isTrue);
    expect(game.state.powerUpType, PowerUpType.shield);

    game.state = game.state.copyWith(ball: game.state.powerUpPosition);
    expect(game.step(Offset.zero, .016), GameEvent.powerUpCollected);
    expect(game.state.shielded, isTrue);

    game.state = game.state.copyWith(ball: game.state.obstacles.first.center);
    expect(game.step(Offset.zero, .016), GameEvent.shieldUsed);
    expect(game.state.lives, GameEngine.startingLives);
    expect(game.state.shielded, isFalse);
  });

  test('double-score pickup multiplies combo points for eight seconds', () {
    final game = GameEngine()..reset(const Size(320, 500));
    game.start();

    for (var target = 0; target < GameEngine.targetsPerPowerUp; target++) {
      game.state = game.state.copyWith(target: game.state.ball);
      game.step(Offset.zero, .016);
    }
    game.state = game.state.copyWith(ball: game.state.powerUpPosition);
    game.step(Offset.zero, .016);

    for (var target = 0; target < GameEngine.targetsPerPowerUp; target++) {
      game.state = game.state.copyWith(target: game.state.ball);
      game.step(Offset.zero, .016);
    }
    expect(game.state.powerUpType, PowerUpType.doubleScore);
    game.state = game.state.copyWith(ball: game.state.powerUpPosition);
    expect(game.step(Offset.zero, .016), GameEvent.powerUpCollected);
    expect(game.state.doubleScoreActive, isTrue);

    final scoreBefore = game.state.score;
    game.state = game.state.copyWith(target: game.state.ball);
    game.step(Offset.zero, .016);
    expect(game.state.score - scoreBefore, 60);
  });

  test('infinite space can only be selected after it is unlocked', () {
    final game = GameEngine()..reset(const Size(320, 500));
    game.selectMode(GameMode.infiniteSpace);
    expect(game.state.mode, GameMode.classic);

    game.selectMode(GameMode.infiniteSpace, infiniteUnlocked: true);
    expect(game.state.mode, GameMode.infiniteSpace);
    expect(game.state.maxLives, GameEngine.maximumInfiniteLives);
  });

  test('infinite mode moves obstacles and its flame ends with the combo', () {
    final game = GameEngine()
      ..reset(
        const Size(320, 500),
        mode: GameMode.infiniteSpace,
      );
    game.start();
    final originalObstacle = game.state.obstacles.first;

    for (var target = 0; target < 3; target++) {
      game.state = game.state.copyWith(target: game.state.ball);
      game.step(Offset.zero, .016);
    }

    expect(game.state.obstacles.first, isNot(originalObstacle));
    expect(game.state.ballOnFire, isTrue);
    expect(game.state.comboMultiplier, 2);

    game.step(Offset.zero, GameEngine.comboWindowDuration + .1);
    expect(game.state.ballOnFire, isFalse);
    expect(game.state.combo, 0);
  });

  test('infinite hearts restore lives up to ten without granting a shield', () {
    final game = GameEngine()
      ..reset(const Size(320, 500), mode: GameMode.infiniteSpace);
    game.start();
    game.state = game.state.copyWith(lives: 9);

    for (var target = 0; target < GameEngine.targetsPerPowerUp; target++) {
      game.state = game.state.copyWith(target: game.state.ball);
      game.step(Offset.zero, .016);
    }
    expect(game.state.powerUpVisible, isTrue);
    expect(game.state.powerUpType, PowerUpType.heart);

    game.state = game.state.copyWith(ball: game.state.powerUpPosition);
    expect(game.step(Offset.zero, .016), GameEvent.powerUpCollected);
    expect(game.state.lives, 10);
    expect(game.state.shielded, isFalse);

    game.state = game.state.copyWith(
      lives: 10,
      powerUpVisible: true,
      powerUpType: PowerUpType.heart,
      ball: game.state.powerUpPosition,
    );
    game.step(Offset.zero, .016);
    expect(game.state.lives, 10);
    expect(game.state.shielded, isFalse);
  });

  test('slow asteroid collision removes two lives and breaks the fire streak',
      () {
    final game = GameEngine()
      ..reset(const Size(320, 500), mode: GameMode.infiniteSpace)
      ..start();
    for (var target = 0; target < 3; target++) {
      game.state = game.state.copyWith(target: game.state.ball);
      game.step(Offset.zero, .016);
    }
    expect(game.state.ballOnFire, isTrue);

    game.state = game.state.copyWith(
      asteroidVisible: true,
      asteroidPosition: game.state.ball,
      asteroidVelocity: Offset.zero,
    );
    expect(game.step(Offset.zero, .016), GameEvent.asteroidHit);
    expect(game.state.lives, GameEngine.startingLives - 2);
    expect(game.state.combo, 0);
    expect(game.state.ballOnFire, isFalse);
  });

  test('infinite mode spawns occasional slow asteroids', () {
    final game = GameEngine()
      ..reset(const Size(320, 500), mode: GameMode.infiniteSpace)
      ..start();
    game.state = game.state.copyWith(asteroidSpawnRemaining: .01);

    game.step(Offset.zero, .02);

    expect(game.state.asteroidVisible, isTrue);
    expect(
      game.state.asteroidVelocity.distance,
      inInclusiveRange(28, 46),
    );
    expect(game.state.asteroidVelocity.dy, 0);
  });
}
