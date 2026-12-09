import 'package:flutter/material.dart';
import '../../logic/game_engine.dart';
import '../../models/game_state.dart';

class GameStatusOverlay extends StatelessWidget {
  const GameStatusOverlay({
    required this.state,
    required this.onStart,
    required this.onResume,
    required this.onModeSelected,
    super.key,
  });

  final GameState state;
  final VoidCallback onStart;
  final VoidCallback onResume;
  final ValueChanged<GameMode> onModeSelected;

  @override
  Widget build(BuildContext context) {
    if (state.status == GameStatus.running) {
      return const SizedBox.shrink();
    }

    final isWon = state.status == GameStatus.won;
    final isLost = state.status == GameStatus.lost;
    final isFinished = state.status == GameStatus.finished;
    final isPaused = state.status == GameStatus.paused;
    final title = isWon
        ? '¡Victoria!'
        : isLost
            ? 'Partida terminada'
            : isFinished
                ? '¡Tiempo agotado!'
                : isPaused
                    ? 'Partida en pausa'
                    : 'Gravity Ball';
    final description = isWon
        ? 'Completaste el objetivo de ${GameEngine.targetsToWin} objetivos con ${state.score} puntos.'
        : isLost
            ? 'Te quedaste sin vidas. Puntaje final: ${state.score}.'
            : isFinished
                ? 'Puntaje final: ${state.score}. ¡Vuelve a intentarlo y supera tu marca!'
                : isPaused
                    ? 'La partida está detenida. Puntaje: ${state.score}. Nivel ${state.level}.'
                    : state.mode == GameMode.classic
                        ? 'Recoge ${GameEngine.targetsToWin} objetivos para ganar. Evita los obstáculos: tienes ${GameEngine.startingLives} vidas.'
                        : 'Consigue la mayor puntuación en ${GameEngine.timeAttackDuration.toInt()} segundos. Tienes ${GameEngine.startingLives} vidas.';

    return Center(
      child: Card(
        child: Padding(
          padding: const EdgeInsets.all(20),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Text(title, style: Theme.of(context).textTheme.headlineSmall),
              if (state.status == GameStatus.ready) ...[
                const SizedBox(height: 12),
                Wrap(
                  alignment: WrapAlignment.center,
                  spacing: 8,
                  children: [
                    ChoiceChip(
                      label: const Text('Clásico'),
                      selected: state.mode == GameMode.classic,
                      onSelected: (_) => onModeSelected(GameMode.classic),
                    ),
                    ChoiceChip(
                      label: const Text('Contrarreloj · 60 s'),
                      selected: state.mode == GameMode.timeAttack,
                      onSelected: (_) => onModeSelected(GameMode.timeAttack),
                    ),
                  ],
                ),
              ],
              const SizedBox(height: 12),
              Text(description, textAlign: TextAlign.center),
              const SizedBox(height: 12),
              FilledButton(
                onPressed: isPaused ? onResume : onStart,
                child: Text(
                  isPaused
                      ? 'Reanudar'
                      : isWon || isLost || isFinished
                          ? 'Nueva partida'
                          : 'Comenzar partida',
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
