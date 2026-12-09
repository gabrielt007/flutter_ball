import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:flutter_gravity_ball/game/data/game_progress_repository.dart';
import 'package:flutter_gravity_ball/game/logic/game_engine.dart';
import 'package:flutter_gravity_ball/game/models/game_state.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  late SharedPreferencesGameProgressRepository repository;

  setUp(() {
    SharedPreferences.setMockInitialValues({});
    repository = SharedPreferencesGameProgressRepository();
  });

  test('unlocks infinite space only after both modes are completed', () async {
    final classic = GameEngine()..reset(const Size(320, 500));
    classic.start();
    for (var target = 0; target < GameEngine.targetsToWin; target++) {
      classic.state = classic.state.copyWith(target: classic.state.ball);
      classic.step(Offset.zero, .016);
    }
    expect(classic.state.status, GameStatus.won);

    await repository.recordResult(
      mode: classic.state.mode,
      status: classic.state.status,
      score: classic.state.score,
    );
    var progress = await repository.load();
    expect(progress.classicCompleted, isTrue);
    expect(progress.timeAttackCompleted, isFalse);
    expect(progress.infiniteSpaceUnlocked, isFalse);
    expect(progress.bestClassicScore, classic.state.score);

    await repository.recordResult(
      mode: GameMode.timeAttack,
      status: GameStatus.lost,
      score: 90,
    );
    progress = await repository.load();
    expect(progress.infiniteSpaceUnlocked, isFalse);

    final timeAttack = GameEngine()
      ..reset(const Size(320, 500), mode: GameMode.timeAttack)
      ..start();
    timeAttack.state =
        timeAttack.state.copyWith(timeRemaining: .01, score: 110);
    timeAttack.step(Offset.zero, .02);
    expect(timeAttack.state.status, GameStatus.finished);

    await repository.recordResult(
      mode: timeAttack.state.mode,
      status: timeAttack.state.status,
      score: timeAttack.state.score,
    );
    progress = await repository.load();
    expect(progress.timeAttackCompleted, isTrue);
    expect(progress.infiniteSpaceUnlocked, isTrue);
    expect(progress.bestTimeAttackScore, 110);
  });

  test('both modes require completion status and at least 100 points',
      () async {
    await repository.recordResult(
      mode: GameMode.classic,
      status: GameStatus.won,
      score: 99,
    );
    var progress = await repository.load();
    expect(progress.classicCompleted, isFalse);

    await repository.recordResult(
      mode: GameMode.classic,
      status: GameStatus.lost,
      score: 150,
    );
    progress = await repository.load();
    expect(progress.classicCompleted, isFalse);

    await repository.recordResult(
      mode: GameMode.classic,
      status: GameStatus.won,
      score: GameProgress.completionScoreThreshold,
    );
    progress = await repository.load();
    expect(progress.classicCompleted, isTrue);
    expect(progress.infiniteSpaceUnlocked, isFalse);

    await repository.recordResult(
      mode: GameMode.timeAttack,
      status: GameStatus.finished,
      score: 99,
    );
    progress = await repository.load();
    expect(progress.timeAttackCompleted, isFalse);
    expect(progress.infiniteSpaceUnlocked, isFalse);

    await repository.recordResult(
      mode: GameMode.timeAttack,
      status: GameStatus.lost,
      score: 150,
    );
    progress = await repository.load();
    expect(progress.timeAttackCompleted, isFalse);
    expect(progress.infiniteSpaceUnlocked, isFalse);

    await repository.recordResult(
      mode: GameMode.timeAttack,
      status: GameStatus.finished,
      score: GameProgress.completionScoreThreshold,
    );
    progress = await repository.load();
    expect(progress.timeAttackCompleted, isTrue);
    expect(progress.infiniteSpaceUnlocked, isTrue);
  });

  test('persisted unlock does not bypass either score requirement', () async {
    SharedPreferences.setMockInitialValues({
      SharedPreferencesGameProgressRepository.classicCompletedKey: true,
      SharedPreferencesGameProgressRepository.timeAttackCompletedKey: true,
      SharedPreferencesGameProgressRepository.infiniteSpaceUnlockedKey: true,
      SharedPreferencesGameProgressRepository.bestClassicScoreKey: 100,
      SharedPreferencesGameProgressRepository.bestTimeAttackScoreKey: 99,
    });

    final progress = await repository.load();
    expect(progress.classicCompleted, isTrue);
    expect(progress.timeAttackCompleted, isFalse);
    expect(progress.infiniteSpaceUnlocked, isFalse);
  });

  test('keeps each mode record and stores the infinite-space best', () async {
    await repository.recordResult(
      mode: GameMode.classic,
      status: GameStatus.won,
      score: 150,
    );
    await repository.recordResult(
      mode: GameMode.classic,
      status: GameStatus.lost,
      score: 100,
    );
    await repository.recordResult(
      mode: GameMode.timeAttack,
      status: GameStatus.finished,
      score: 120,
    );
    await repository.recordResult(
      mode: GameMode.infiniteSpace,
      status: GameStatus.lost,
      score: 240,
    );

    final progress = await repository.load();
    expect(progress.bestClassicScore, 150);
    expect(progress.bestTimeAttackScore, 120);
    expect(progress.bestInfiniteSpaceScore, 240);
  });
}
