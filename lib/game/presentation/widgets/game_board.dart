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
    if (state.powerUpVisible) {
      _drawPowerUp(canvas);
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

  void _drawPowerUp(Canvas canvas) {
    final color = state.powerUpType == PowerUpType.shield
        ? Colors.blue
        : Colors.amber.shade800;
    canvas.drawCircle(
      state.powerUpPosition,
      15,
      Paint()..color = color,
    );
    if (state.powerUpType == PowerUpType.shield) {
      final shield = Path()
        ..moveTo(state.powerUpPosition.dx, state.powerUpPosition.dy - 9)
        ..lineTo(state.powerUpPosition.dx + 7, state.powerUpPosition.dy - 5)
        ..lineTo(state.powerUpPosition.dx + 5, state.powerUpPosition.dy + 3)
        ..lineTo(state.powerUpPosition.dx, state.powerUpPosition.dy + 8)
        ..lineTo(state.powerUpPosition.dx - 5, state.powerUpPosition.dy + 3)
        ..lineTo(state.powerUpPosition.dx - 7, state.powerUpPosition.dy - 5)
        ..close();
      canvas.drawPath(shield, Paint()..color = Colors.white);
    } else {
      final label = TextPainter(
        text: const TextSpan(
          text: '2x',
          style: TextStyle(
            color: Colors.white,
            fontSize: 11,
            fontWeight: FontWeight.bold,
          ),
        ),
        textDirection: TextDirection.ltr,
      )..layout();
      label.paint(
        canvas,
        state.powerUpPosition - Offset(label.width / 2, label.height / 2),
      );
    }
  }

  @override
  bool shouldRepaint(covariant _GamePainter oldDelegate) =>
      oldDelegate.state != state;
}
