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
    final spaceMode = state.mode == GameMode.infiniteSpace;
    if (spaceMode) {
      canvas.drawRect(
        Offset.zero & size,
        Paint()
          ..shader = const LinearGradient(
            begin: Alignment.topCenter,
            end: Alignment.bottomCenter,
            colors: [Color(0xff080d24), Color(0xff15123b), Color(0xff071629)],
          ).createShader(Offset.zero & size),
      );
      _drawStars(canvas, size);
    } else {
      canvas.drawColor(const Color(0xffeef2ff), BlendMode.src);
      final grid = Paint()..color = const Color(0xffdbe3f5);
      for (double x = 0; x < size.width; x += 32) {
        canvas.drawLine(Offset(x, 0), Offset(x, size.height), grid);
      }
      for (double y = 0; y < size.height; y += 32) {
        canvas.drawLine(Offset(0, y), Offset(size.width, y), grid);
      }
    }

    for (final obstacle in state.activeObstacles) {
      canvas.drawRRect(
        RRect.fromRectAndRadius(obstacle, const Radius.circular(6)),
        Paint()..color = spaceMode ? const Color(0xff7c6bb1) : Colors.redAccent,
      );
    }
    if (state.powerUpVisible) {
      _drawPowerUp(canvas);
    }
    if (spaceMode && state.asteroidVisible) {
      _drawAsteroid(canvas);
    }
    canvas.drawCircle(
      state.target,
      GameEngine.targetRadius,
      Paint()..color = spaceMode ? Colors.cyanAccent : Colors.green,
    );
    if (state.ballOnFire) {
      _drawFire(canvas);
    }
    canvas.drawCircle(
      state.ball,
      GameEngine.radius,
      Paint()
        ..color =
            state.ballOnFire ? const Color(0xffffb300) : Colors.deepOrange,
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
        : state.powerUpType == PowerUpType.heart
            ? Colors.pinkAccent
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
    } else if (state.powerUpType == PowerUpType.doubleScore) {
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
    } else {
      final heart = Path()
        ..moveTo(state.powerUpPosition.dx, state.powerUpPosition.dy + 7)
        ..cubicTo(
          state.powerUpPosition.dx - 13,
          state.powerUpPosition.dy - 1,
          state.powerUpPosition.dx - 5,
          state.powerUpPosition.dy - 11,
          state.powerUpPosition.dx,
          state.powerUpPosition.dy - 5,
        )
        ..cubicTo(
          state.powerUpPosition.dx + 5,
          state.powerUpPosition.dy - 11,
          state.powerUpPosition.dx + 13,
          state.powerUpPosition.dy - 1,
          state.powerUpPosition.dx,
          state.powerUpPosition.dy + 7,
        )
        ..close();
      canvas.drawPath(heart, Paint()..color = Colors.white);
    }
  }

  void _drawStars(Canvas canvas, Size size) {
    final paint = Paint()..color = const Color(0xffd9e8ff);
    for (var index = 0; index < 55; index++) {
      final x = (index * 73.0 + 19) % size.width;
      final y = (index * 127.0 + 31) % size.height;
      canvas.drawCircle(
        Offset(x, y),
        index % 7 == 0 ? 1.6 : 1,
        paint,
      );
    }
  }

  void _drawAsteroid(Canvas canvas) {
    final center = state.asteroidPosition;
    canvas.drawCircle(center, 16, Paint()..color = const Color(0xff87766d));
    canvas.drawCircle(
      center + const Offset(-5, -4),
      4,
      Paint()..color = const Color(0xff5d514b),
    );
    canvas.drawCircle(
      center + const Offset(6, 5),
      3,
      Paint()..color = const Color(0xff5d514b),
    );
    canvas.drawCircle(
      center + const Offset(5, -7),
      2,
      Paint()..color = const Color(0xffa7978e),
    );
  }

  void _drawFire(Canvas canvas) {
    final center = state.ball;
    canvas.drawCircle(
      center + const Offset(0, 7),
      17,
      Paint()..color = const Color(0x99ff3d00),
    );
    canvas.drawCircle(
      center + const Offset(-8, 11),
      7,
      Paint()..color = const Color(0xffff6d00),
    );
    canvas.drawCircle(
      center + const Offset(8, 11),
      7,
      Paint()..color = const Color(0xffff6d00),
    );
  }

  @override
  bool shouldRepaint(covariant _GamePainter oldDelegate) =>
      oldDelegate.state != state;
}
