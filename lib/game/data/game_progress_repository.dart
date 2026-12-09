import 'dart:math';

import 'package:flutter/foundation.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../models/game_state.dart';

@immutable
class GameProgress {
  static const int completionScoreThreshold = 100;

  const GameProgress({
    required this.classicCompleted,
    required this.timeAttackCompleted,
    required this.infiniteSpaceUnlocked,
    required this.bestClassicScore,
    required this.bestTimeAttackScore,
    required this.bestInfiniteSpaceScore,
  });

  factory GameProgress.empty() => const GameProgress(
        classicCompleted: false,
        timeAttackCompleted: false,
        infiniteSpaceUnlocked: false,
        bestClassicScore: 0,
        bestTimeAttackScore: 0,
        bestInfiniteSpaceScore: 0,
      );

  final bool classicCompleted;
  final bool timeAttackCompleted;
  final bool infiniteSpaceUnlocked;
  final int bestClassicScore;
  final int bestTimeAttackScore;
  final int bestInfiniteSpaceScore;

  int bestScoreFor(GameMode mode) => switch (mode) {
        GameMode.classic => bestClassicScore,
        GameMode.timeAttack => bestTimeAttackScore,
        GameMode.infiniteSpace => bestInfiniteSpaceScore,
      };
}

abstract interface class GameProgressRepository {
  Future<GameProgress> load();

  Future<GameProgress> recordResult({
    required GameMode mode,
    required GameStatus status,
    required int score,
  });
}

class SharedPreferencesGameProgressRepository
    implements GameProgressRepository {
  static const classicCompletedKey = 'game.classic.completed';
  static const timeAttackCompletedKey = 'game.timeAttack.completed';
  static const infiniteSpaceUnlockedKey = 'game.infiniteSpace.unlocked';
  static const classicCompletionScoreKey = 'game.classic.completionScore';
  static const timeAttackCompletionScoreKey = 'game.timeAttack.completionScore';
  static const bestClassicScoreKey = 'game.classic.bestScore';
  static const bestTimeAttackScoreKey = 'game.timeAttack.bestScore';
  static const bestInfiniteSpaceScoreKey = 'game.infiniteSpace.bestScore';

  @override
  Future<GameProgress> load() async {
    final preferences = await SharedPreferences.getInstance();
    return _read(preferences);
  }

  @override
  Future<GameProgress> recordResult({
    required GameMode mode,
    required GameStatus status,
    required int score,
  }) async {
    final preferences = await SharedPreferences.getInstance();
    final current = _read(preferences);
    final safeScore = max(0, score);
    final classicCompleted = current.classicCompleted ||
        (mode == GameMode.classic &&
            status == GameStatus.won &&
            safeScore >= GameProgress.completionScoreThreshold);
    final timeAttackCompleted = current.timeAttackCompleted ||
        (mode == GameMode.timeAttack &&
            status == GameStatus.finished &&
            safeScore >= GameProgress.completionScoreThreshold);
    final unlocked = classicCompleted && timeAttackCompleted;
    final bestClassicScore = mode == GameMode.classic
        ? max(current.bestClassicScore, safeScore)
        : current.bestClassicScore;
    final bestTimeAttackScore = mode == GameMode.timeAttack
        ? max(current.bestTimeAttackScore, safeScore)
        : current.bestTimeAttackScore;
    final bestInfiniteSpaceScore = mode == GameMode.infiniteSpace
        ? max(current.bestInfiniteSpaceScore, safeScore)
        : current.bestInfiniteSpaceScore;

    if (mode == GameMode.classic &&
        status == GameStatus.won &&
        safeScore >= GameProgress.completionScoreThreshold) {
      await _write(
        preferences.setInt(classicCompletionScoreKey, safeScore),
        classicCompletionScoreKey,
      );
    }
    if (mode == GameMode.timeAttack &&
        status == GameStatus.finished &&
        safeScore >= GameProgress.completionScoreThreshold) {
      await _write(
        preferences.setInt(timeAttackCompletionScoreKey, safeScore),
        timeAttackCompletionScoreKey,
      );
    }
    await _write(
      preferences.setBool(classicCompletedKey, classicCompleted),
      classicCompletedKey,
    );
    await _write(
      preferences.setBool(timeAttackCompletedKey, timeAttackCompleted),
      timeAttackCompletedKey,
    );
    await _write(
      preferences.setBool(infiniteSpaceUnlockedKey, unlocked),
      infiniteSpaceUnlockedKey,
    );
    await _write(
      preferences.setInt(bestClassicScoreKey, bestClassicScore),
      bestClassicScoreKey,
    );
    await _write(
      preferences.setInt(bestTimeAttackScoreKey, bestTimeAttackScore),
      bestTimeAttackScoreKey,
    );
    await _write(
      preferences.setInt(bestInfiniteSpaceScoreKey, bestInfiniteSpaceScore),
      bestInfiniteSpaceScoreKey,
    );

    return GameProgress(
      classicCompleted: classicCompleted,
      timeAttackCompleted: timeAttackCompleted,
      infiniteSpaceUnlocked: unlocked,
      bestClassicScore: bestClassicScore,
      bestTimeAttackScore: bestTimeAttackScore,
      bestInfiniteSpaceScore: bestInfiniteSpaceScore,
    );
  }

  GameProgress _read(SharedPreferences preferences) {
    final bestClassicScore = preferences.getInt(bestClassicScoreKey) ?? 0;
    final bestTimeAttackScore = preferences.getInt(bestTimeAttackScoreKey) ?? 0;
    final bestInfiniteSpaceScore =
        preferences.getInt(bestInfiniteSpaceScoreKey) ?? 0;
    final savedClassicCompletionScore =
        preferences.getInt(classicCompletionScoreKey);
    final savedTimeAttackCompletionScore =
        preferences.getInt(timeAttackCompletionScoreKey);
    final legacyClassicCompletion =
        (preferences.getBool(classicCompletedKey) ?? false) &&
            bestClassicScore >= GameProgress.completionScoreThreshold;
    final classicCompleted = savedClassicCompletionScore != null
        ? savedClassicCompletionScore >= GameProgress.completionScoreThreshold
        : legacyClassicCompletion;
    final timeAttackCompleted = savedTimeAttackCompletionScore != null &&
        savedTimeAttackCompletionScore >= GameProgress.completionScoreThreshold;
    return GameProgress(
      classicCompleted: classicCompleted,
      timeAttackCompleted: timeAttackCompleted,
      infiniteSpaceUnlocked: classicCompleted && timeAttackCompleted,
      bestClassicScore: bestClassicScore,
      bestTimeAttackScore: bestTimeAttackScore,
      bestInfiniteSpaceScore: bestInfiniteSpaceScore,
    );
  }

  Future<void> _write(Future<bool> result, String key) async {
    if (!await result) {
      throw StateError('No se pudo guardar el progreso local: $key');
    }
  }
}

class GameProgressController extends ChangeNotifier {
  GameProgressController(this._repository);

  final GameProgressRepository _repository;
  GameProgress progress = GameProgress.empty();
  bool _disposed = false;

  Future<void> load() async {
    final loaded = await _repository.load();
    if (!_disposed) {
      progress = loaded;
      notifyListeners();
    }
  }

  Future<void> recordResult({
    required GameMode mode,
    required GameStatus status,
    required int score,
  }) async {
    final updated = await _repository.recordResult(
      mode: mode,
      status: status,
      score: score,
    );
    if (!_disposed) {
      progress = updated;
      notifyListeners();
    }
  }

  @override
  void dispose() {
    _disposed = true;
    super.dispose();
  }
}
