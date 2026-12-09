// This is a basic Flutter widget test.
//
// To perform an interaction with a widget in your test, use the WidgetTester
// utility in the flutter_test package. For example, you can send tap and scroll
// gestures. You can also use WidgetTester to find child widgets in the widget
// tree, read text, and verify that the values of widget properties are correct.

import 'package:flutter_test/flutter_test.dart';
import 'package:flutter/material.dart';

import 'package:flutter_gravity_ball/game/data/game_progress_repository.dart';
import 'package:flutter_gravity_ball/game/logic/game_engine.dart';
import 'package:flutter_gravity_ball/game/models/game_state.dart';
import 'package:flutter_gravity_ball/game/presentation/widgets/game_status_overlay.dart';
import 'package:flutter_gravity_ball/main.dart';
import 'package:shared_preferences/shared_preferences.dart';

Future<void> pumpGame(WidgetTester tester) async {
  await tester.pumpWidget(const GravityApp());
  for (var frame = 0; frame < 5; frame++) {
    await tester.pump(const Duration(milliseconds: 20));
  }
}

void main() {
  setUp(() {
    SharedPreferences.setMockInitialValues({});
  });

  testWidgets('Gravity app starts with a playable menu',
      (WidgetTester tester) async {
    await pumpGame(tester);

    expect(find.text('Gravity Ball · Flutter'), findsOneWidget);
    expect(find.text('Gravity Ball'), findsOneWidget);
    expect(find.text('Comenzar partida'), findsOneWidget);
    expect(find.text('PUNTAJE'), findsOneWidget);
    expect(find.textContaining('ensor'), findsWidgets);
    expect(
      find.text(
        'Requisito de desbloqueo: al menos 100 puntos en Clásico y Contrarreloj.',
      ),
      findsOneWidget,
    );
    expect(find.text('Clásico: Pendiente'), findsOneWidget);
    expect(find.text('Contrarreloj: Pendiente'), findsOneWidget);
    expect(find.text('Infinito espacial: Bloqueado'), findsOneWidget);
  });

  testWidgets('pauses the game when the app loses focus',
      (WidgetTester tester) async {
    await pumpGame(tester);
    await tester.ensureVisible(find.text('Comenzar partida'));
    await tester.tap(find.text('Comenzar partida'));
    await tester.pump();

    tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.inactive);
    await tester.pump();
    expect(find.text('Partida en pausa'), findsOneWidget);
    expect(find.text('Reanudar'), findsOneWidget);

    tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.resumed);
    await tester.pump();
    expect(find.text('Partida en pausa'), findsOneWidget);
  });

  testWidgets('can select and start time attack', (WidgetTester tester) async {
    await pumpGame(tester);

    await tester.ensureVisible(find.text('Contrarreloj · 60 s'));
    await tester.tap(find.text('Contrarreloj · 60 s'));
    await tester.pump();
    expect(find.text('60 s'), findsOneWidget);

    await tester.ensureVisible(find.text('Comenzar partida'));
    await tester.tap(find.text('Comenzar partida'));
    await tester.pump();
    expect(find.text('Comenzar partida'), findsNothing);
    expect(find.text('60 s'), findsOneWidget);
  });

  testWidgets('pause action can resume and restart a game',
      (WidgetTester tester) async {
    await pumpGame(tester);
    await tester.ensureVisible(find.text('Comenzar partida'));
    await tester.tap(find.text('Comenzar partida'));
    await tester.pump();

    await tester.tap(find.byTooltip('Pausar partida'));
    await tester.pump();
    expect(find.text('Partida en pausa'), findsOneWidget);

    await tester.tap(find.text('Reanudar'));
    await tester.pump();
    expect(find.text('Partida en pausa'), findsNothing);
    expect(find.byTooltip('Pausar partida'), findsOneWidget);

    await tester.tap(find.byTooltip('Reiniciar partida'));
    await tester.pump();
    expect(find.text('Comenzar partida'), findsNothing);
    expect(find.byTooltip('Pausar partida'), findsOneWidget);
  });

  testWidgets('results offer both a new run and mode selection',
      (WidgetTester tester) async {
    final game = GameEngine()..reset(const Size(320, 500));
    game.state = game.state.copyWith(
      status: GameStatus.lost,
      score: 35,
      lives: 0,
    );
    await tester.pumpWidget(
      MaterialApp(
        home: StatefulBuilder(
          builder: (context, setState) => Scaffold(
            body: GameStatusOverlay(
              state: game.state,
              progress: GameProgress.empty(),
              savingResult: false,
              onStart: () {},
              onResume: () {},
              onChangeMode: () => setState(
                () => game.reset(game.state.size, mode: game.state.mode),
              ),
              onModeSelected: (_) {},
            ),
          ),
        ),
      ),
    );

    expect(find.text('Nueva partida'), findsOneWidget);
    expect(find.text('Cambiar modo'), findsOneWidget);
    expect(find.text('Clásico: Pendiente'), findsOneWidget);
    expect(find.text('Contrarreloj: Pendiente'), findsOneWidget);
    expect(find.text('Infinito espacial: Bloqueado'), findsOneWidget);
    await tester.tap(find.text('Cambiar modo'));
    await tester.pump();
    expect(find.text('Comenzar partida'), findsOneWidget);
    expect(find.text('Clásico'), findsOneWidget);
  });

  testWidgets('selector loads the persisted infinite-space unlock',
      (WidgetTester tester) async {
    SharedPreferences.setMockInitialValues({
      SharedPreferencesGameProgressRepository.classicCompletedKey: true,
      SharedPreferencesGameProgressRepository.timeAttackCompletedKey: true,
      SharedPreferencesGameProgressRepository.infiniteSpaceUnlockedKey: true,
      SharedPreferencesGameProgressRepository.classicCompletionScoreKey: 120,
      SharedPreferencesGameProgressRepository.timeAttackCompletionScoreKey: 100,
      SharedPreferencesGameProgressRepository.bestClassicScoreKey: 120,
      SharedPreferencesGameProgressRepository.bestTimeAttackScoreKey: 100,
      SharedPreferencesGameProgressRepository.bestInfiniteSpaceScoreKey: 640,
    });

    await pumpGame(tester);
    await tester.pump();
    await tester.pump();

    await tester.ensureVisible(find.text('Infinito espacial'));
    expect(find.text('Infinito espacial'), findsOneWidget);
    await tester.tap(find.text('Infinito espacial'));
    await tester.pump();
    await tester.ensureVisible(find.text('Comenzar partida'));
    expect(find.text('Clásico: Completado (100+ pts)'), findsOneWidget);
    expect(find.text('Contrarreloj: Completado (100+ pts)'), findsOneWidget);
    expect(find.text('Infinito espacial: Desbloqueado'), findsOneWidget);
    await tester.tap(find.text('Comenzar partida'));
    await tester.pump();

    expect(find.text('3/10'), findsOneWidget);
    expect(find.text('Récord 640'), findsOneWidget);
  });
}
