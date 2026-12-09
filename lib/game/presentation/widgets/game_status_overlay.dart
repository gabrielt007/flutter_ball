import 'package:flutter/material.dart';
import '../../logic/game_engine.dart';
import '../../models/game_state.dart';

class GameStatusOverlay extends StatelessWidget {
  const GameStatusOverlay({
    required this.state,
    required this.onStart,
    super.key,
  });

  final GameState state;
  final VoidCallback onStart;

  @override
  Widget build(BuildContext context) {
    if (state.status == GameStatus.running) {
      return const SizedBox.shrink();
    }

    final isWon = state.status == GameStatus.won;
    final isLost = state.status == GameStatus.lost;
    final title = isWon
        ? '¡Victoria!'
        : isLost
            ? 'Partida terminada'
            : 'Gravity Ball';
    final description = isWon
        ? 'Completaste el objetivo de ${GameEngine.targetsToWin} objetivos con ${state.score} puntos.'
        : isLost
            ? 'Te quedaste sin vidas. Puntaje final: ${state.score}.'
            : 'Inclina el celular para recoger ${GameEngine.targetsToWin} objetivos verdes y evita los obstáculos rojos. Tienes ${GameEngine.startingLives} vidas.';

    return Center(
      child: Card(
        child: Padding(
          padding: const EdgeInsets.all(20),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Text(title, style: Theme.of(context).textTheme.headlineSmall),
              const SizedBox(height: 12),
              Text(description, textAlign: TextAlign.center),
              const SizedBox(height: 12),
              FilledButton(
                onPressed: onStart,
                child: Text(
                  isWon || isLost ? 'Nueva partida' : 'Jugar / continuar',
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
