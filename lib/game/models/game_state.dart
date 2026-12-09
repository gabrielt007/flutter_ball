import 'package:flutter/widgets.dart';

enum GameStatus { ready, running, won, lost }

@immutable
class GameState {
  const GameState({
    required this.size,
    required this.ball,
    required this.velocity,
    required this.target,
    required this.obstacles,
    required this.score,
    required this.lives,
    required this.targetsCollected,
    required this.status,
  });

  factory GameState.initial() => const GameState(
        size: Size.zero,
        ball: Offset.zero,
        velocity: Offset.zero,
        target: Offset.zero,
        obstacles: [],
        score: 0,
        lives: 3,
        targetsCollected: 0,
        status: GameStatus.ready,
      );

  final Size size;
  final Offset ball;
  final Offset velocity;
  final Offset target;
  final List<Rect> obstacles;
  final int score;
  final int lives;
  final int targetsCollected;
  final GameStatus status;

  int get level => targetsCollected ~/ 3 + 1;
  int get activeObstacleCount => (level + 2).clamp(0, obstacles.length).toInt();
  List<Rect> get activeObstacles =>
      obstacles.take(activeObstacleCount).toList(growable: false);

  GameState copyWith({
    Size? size,
    Offset? ball,
    Offset? velocity,
    Offset? target,
    List<Rect>? obstacles,
    int? score,
    int? lives,
    int? targetsCollected,
    GameStatus? status,
  }) =>
      GameState(
        size: size ?? this.size,
        ball: ball ?? this.ball,
        velocity: velocity ?? this.velocity,
        target: target ?? this.target,
        obstacles: obstacles ?? this.obstacles,
        score: score ?? this.score,
        lives: lives ?? this.lives,
        targetsCollected: targetsCollected ?? this.targetsCollected,
        status: status ?? this.status,
      );
}
