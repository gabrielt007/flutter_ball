// This is a basic Flutter widget test.
//
// To perform an interaction with a widget in your test, use the WidgetTester
// utility in the flutter_test package. For example, you can send tap and scroll
// gestures. You can also use WidgetTester to find child widgets in the widget
// tree, read text, and verify that the values of widget properties are correct.

import 'package:flutter_test/flutter_test.dart';
import 'package:flutter/widgets.dart';

import 'package:flutter_gravity_ball/main.dart';

void main() {
  testWidgets('Gravity app starts with a playable menu',
      (WidgetTester tester) async {
    await tester.pumpWidget(const GravityApp());

    expect(find.text('Gravity Ball · Flutter'), findsOneWidget);
    expect(find.text('Gravity Ball'), findsOneWidget);
    expect(find.text('Comenzar partida'), findsOneWidget);
    expect(find.text('PUNTAJE'), findsOneWidget);
    expect(find.text('Buscando sensor'), findsOneWidget);
  });

  testWidgets('pauses the game when the app loses focus',
      (WidgetTester tester) async {
    await tester.pumpWidget(const GravityApp());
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
    await tester.pumpWidget(const GravityApp());

    await tester.tap(find.text('Contrarreloj · 60 s'));
    await tester.pump();
    expect(find.text('60 s'), findsOneWidget);

    await tester.tap(find.text('Comenzar partida'));
    await tester.pump();
    expect(find.text('Comenzar partida'), findsNothing);
    expect(find.text('60 s'), findsOneWidget);
  });

  testWidgets('pause action can resume and restart a game',
      (WidgetTester tester) async {
    await tester.pumpWidget(const GravityApp());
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
}
