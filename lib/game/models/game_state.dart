import 'package:flutter/widgets.dart';

enum GameMode { classic, timeAttack, infiniteSpace }

enum GameStatus { ready, running, paused, won, lost, finished }

enum PowerUpType { shield, doubleScore, heart }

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
    required this.mode,
    required this.timeRemaining,
    required this.combo,
    required this.comboWindowRemaining,
    required this.powerUpVisible,
    required this.powerUpPosition,
    required this.powerUpType,
    required this.shielded,
    required this.doubleScoreRemaining,
    required this.asteroidVisible,
    required this.asteroidPosition,
    required this.asteroidVelocity,
    required this.asteroidSpawnRemaining,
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
        mode: GameMode.classic,
        timeRemaining: 60,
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
        asteroidSpawnRemaining: 0,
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
  final GameMode mode;
  final double timeRemaining;
  final int combo;
  final double comboWindowRemaining;
  final bool powerUpVisible;
  final Offset powerUpPosition;
  final PowerUpType powerUpType;
  final bool shielded;
  final double doubleScoreRemaining;
  final bool asteroidVisible;
  final Offset asteroidPosition;
  final Offset asteroidVelocity;
  final double asteroidSpawnRemaining;

  int get level => targetsCollected ~/ 3 + 1;
  int get activeObstacleCount => (level + 2).clamp(0, obstacles.length).toInt();
  int get maxLives => mode == GameMode.infiniteSpace ? 10 : 3;
  List<Rect> get activeObstacles =>
      obstacles.take(activeObstacleCount).toList(growable: false);
  int get comboMultiplier => combo >= 6
      ? 3
      : combo >= 3
          ? 2
          : 1;
  bool get doubleScoreActive => doubleScoreRemaining > 0;
  bool get ballOnFire =>
      mode == GameMode.infiniteSpace && combo >= 3 && comboWindowRemaining > 0;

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
    GameMode? mode,
    double? timeRemaining,
    int? combo,
    double? comboWindowRemaining,
    bool? powerUpVisible,
    Offset? powerUpPosition,
    PowerUpType? powerUpType,
    bool? shielded,
    double? doubleScoreRemaining,
    bool? asteroidVisible,
    Offset? asteroidPosition,
    Offset? asteroidVelocity,
    double? asteroidSpawnRemaining,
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
        mode: mode ?? this.mode,
        timeRemaining: timeRemaining ?? this.timeRemaining,
        combo: combo ?? this.combo,
        comboWindowRemaining: comboWindowRemaining ?? this.comboWindowRemaining,
        powerUpVisible: powerUpVisible ?? this.powerUpVisible,
        powerUpPosition: powerUpPosition ?? this.powerUpPosition,
        powerUpType: powerUpType ?? this.powerUpType,
        shielded: shielded ?? this.shielded,
        doubleScoreRemaining: doubleScoreRemaining ?? this.doubleScoreRemaining,
        asteroidVisible: asteroidVisible ?? this.asteroidVisible,
        asteroidPosition: asteroidPosition ?? this.asteroidPosition,
        asteroidVelocity: asteroidVelocity ?? this.asteroidVelocity,
        asteroidSpawnRemaining:
            asteroidSpawnRemaining ?? this.asteroidSpawnRemaining,
      );
}
