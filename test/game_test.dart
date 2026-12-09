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
      expect(game.step(Offset.zero, .016), 1);
    }

    expect(game.state.score, 30);
    expect(game.state.targetsCollected, 3);
    expect(game.state.level, 2);
    expect(game.state.activeObstacleCount, 4);
  });

  test('collecting the required targets wins the game', () {
    final game = GameEngine()..reset(const Size(320, 500));
    game.start();

    for (var target = 0; target < GameEngine.targetsToWin; target++) {
      game.state = game.state.copyWith(target: game.state.ball);
      expect(game.step(Offset.zero, .016), 1);
    }

    expect(game.state.score, 100);
    expect(game.state.status, GameStatus.won);
    expect(game.step(Offset.zero, .016), 0);
  });

  test('three obstacle collisions end the game and block further movement', () {
    final game = GameEngine()..reset(const Size(320, 500));
    game.start();

    for (var collision = 0; collision < GameEngine.startingLives; collision++) {
      game.state = game.state.copyWith(ball: game.state.obstacles.first.center);
      expect(game.step(Offset.zero, .016), -1);
    }

    expect(game.state.lives, 0);
    expect(game.state.status, GameStatus.lost);
    expect(game.step(const Offset(6, 0), .016), 0);
  });
}
