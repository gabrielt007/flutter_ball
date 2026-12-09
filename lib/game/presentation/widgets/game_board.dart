import 'package:flutter/material.dart';
import '../../logic/game_engine.dart';
import '../../models/game_state.dart';

class GameBoard extends StatelessWidget {
  const GameBoard({required this.state, super.key});

  final GameState state;

  @override
  Widget build(BuildContext context) => ClipRRect(
        borderRadius: BorderRadius.circular(18),
        child: CustomPaint(
          painter: _GamePainter(state),
          child: const SizedBox.expand(),
        ),
      );
}

class _GamePainter extends CustomPainter {
  const _GamePainter(this.state);

  final GameState state;

  @override
  void paint(Canvas canvas, Size size) {
    canvas.drawColor(const Color(0xffeef2ff), BlendMode.src);
    final grid = Paint()..color = const Color(0xffdbe3f5);
    for (double x = 0; x < size.width; x += 32) {
      canvas.drawLine(Offset(x, 0), Offset(x, size.height), grid);
    }
    for (double y = 0; y < size.height; y += 32) {
      canvas.drawLine(Offset(0, y), Offset(size.width, y), grid);
    }
    for (final obstacle in state.activeObstacles) {
      canvas.drawRRect(
        RRect.fromRectAndRadius(obstacle, const Radius.circular(6)),
        Paint()..color = Colors.redAccent,
      );
    }
    canvas.drawCircle(
      state.target,
      GameEngine.targetRadius,
      Paint()..color = Colors.green,
    );
    canvas.drawCircle(
      state.ball,
      GameEngine.radius,
      Paint()..color = Colors.deepOrange,
    );
    canvas.drawCircle(
      state.ball - const Offset(4, 4),
      4,
      Paint()..color = Colors.white70,
    );
  }

  @override
  bool shouldRepaint(covariant _GamePainter oldDelegate) =>
      oldDelegate.state != state;
}
