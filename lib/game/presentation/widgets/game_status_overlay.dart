import 'package:flutter/material.dart';

import '../../data/game_progress_repository.dart';
import '../../logic/game_engine.dart';
import '../../models/game_state.dart';

class GameStatusOverlay extends StatelessWidget {
  const GameStatusOverlay({
    required this.state,
    required this.onStart,
    required this.onResume,
    required this.onChangeMode,
    required this.onModeSelected,
    required this.progress,
    required this.savingResult,
    this.resultSaveError,
    this.onRetrySave,
    super.key,
  });

  final GameState state;
  final VoidCallback onStart;
  final VoidCallback onResume;
  final VoidCallback onChangeMode;
  final ValueChanged<GameMode> onModeSelected;
  final GameProgress progress;
  final bool savingResult;
  final String? resultSaveError;
  final VoidCallback? onRetrySave;

  @override
  Widget build(BuildContext context) {
    if (state.status == GameStatus.running) {
      return const SizedBox.shrink();
    }

    final isWon = state.status == GameStatus.won;
    final isLost = state.status == GameStatus.lost;
    final isFinished = state.status == GameStatus.finished;
    final isPaused = state.status == GameStatus.paused;
    final isResults = isWon || isLost || isFinished;
    final showProgress = state.status == GameStatus.ready || isResults;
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
                ? state.score >= GameProgress.completionScoreThreshold
                    ? 'Contrarreloj completado con ${state.score} puntos.'
                    : 'Puntaje final: ${state.score}. Para completar Contrarreloj necesitas al menos ${GameProgress.completionScoreThreshold} puntos.'
                : isPaused
                    ? 'La partida está detenida. Puntaje: ${state.score}. Nivel ${state.level}.'
                    : state.mode == GameMode.classic
                        ? 'Recoge ${GameEngine.targetsToWin} objetivos para ganar y consigue al menos ${GameProgress.completionScoreThreshold} puntos para completar el modo. Tienes ${GameEngine.startingLives} vidas.'
                        : state.mode == GameMode.timeAttack
                            ? 'Consigue al menos ${GameProgress.completionScoreThreshold} puntos en ${GameEngine.timeAttackDuration.toInt()} segundos para completar el modo. Tienes ${GameEngine.startingLives} vidas.'
                            : 'Sobrevive al espacio, recoge corazones y mantén la racha para encender la bola. Los asteroides quitan dos vidas.';

    return Center(
      child: SingleChildScrollView(
        padding: const EdgeInsets.all(8),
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
                    runSpacing: 4,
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
                      ChoiceChip(
                        avatar: Icon(
                          progress.infiniteSpaceUnlocked
                              ? Icons.public
                              : Icons.lock_outline,
                          size: 18,
                        ),
                        label: const Text('Infinito espacial'),
                        selected: state.mode == GameMode.infiniteSpace,
                        onSelected: progress.infiniteSpaceUnlocked
                            ? (_) => onModeSelected(GameMode.infiniteSpace)
                            : null,
                      ),
                    ],
                  ),
                ],
                const SizedBox(height: 12),
                Text(description, textAlign: TextAlign.center),
                if (showProgress) ...[
                  const SizedBox(height: 8),
                  Wrap(
                    alignment: WrapAlignment.center,
                    spacing: 6,
                    runSpacing: 4,
                    children: [
                      _completionChip(
                        context,
                        'Clásico',
                        progress.classicCompleted,
                      ),
                      _completionChip(
                        context,
                        'Contrarreloj',
                        progress.timeAttackCompleted,
                      ),
                      Chip(
                        avatar: Icon(
                          progress.infiniteSpaceUnlocked
                              ? Icons.lock_open
                              : Icons.lock_outline,
                          size: 16,
                          color: progress.infiniteSpaceUnlocked
                              ? Theme.of(context).colorScheme.primary
                              : Theme.of(context).colorScheme.error,
                        ),
                        label: Text(
                          'Infinito espacial: '
                          '${progress.infiniteSpaceUnlocked ? 'Desbloqueado' : 'Bloqueado'}',
                        ),
                        visualDensity: VisualDensity.compact,
                      ),
                    ],
                  ),
                  const SizedBox(height: 4),
                  Text(
                    'Requisito de desbloqueo: al menos '
                    '${GameProgress.completionScoreThreshold} puntos en '
                    'Clásico y Contrarreloj.',
                    textAlign: TextAlign.center,
                  ),
                ],
                if (isResults) ...[
                  const SizedBox(height: 6),
                  Text('Récord del modo: ${progress.bestScoreFor(state.mode)}'),
                ],
                if (savingResult) ...[
                  const SizedBox(height: 8),
                  const Text('Guardando progreso y récord…'),
                ],
                if (resultSaveError != null) ...[
                  const SizedBox(height: 8),
                  Text(
                    'No se pudo guardar el progreso: $resultSaveError',
                    textAlign: TextAlign.center,
                    style:
                        TextStyle(color: Theme.of(context).colorScheme.error),
                  ),
                  if (onRetrySave != null)
                    TextButton(
                      onPressed: onRetrySave,
                      child: const Text('Reintentar guardado'),
                    ),
                ],
                const SizedBox(height: 12),
                if (isResults)
                  Wrap(
                    alignment: WrapAlignment.center,
                    spacing: 8,
                    runSpacing: 4,
                    children: [
                      FilledButton(
                        onPressed: savingResult || resultSaveError != null
                            ? null
                            : onStart,
                        child: Text(
                          savingResult ? 'Guardando…' : 'Nueva partida',
                        ),
                      ),
                      OutlinedButton.icon(
                        onPressed: savingResult || resultSaveError != null
                            ? null
                            : onChangeMode,
                        icon: const Icon(Icons.swap_horiz),
                        label: const Text('Cambiar modo'),
                      ),
                    ],
                  )
                else
                  FilledButton(
                    onPressed: isPaused ? onResume : onStart,
                    child: Text(isPaused ? 'Reanudar' : 'Comenzar partida'),
                  ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget _completionChip(
    BuildContext context,
    String mode,
    bool completed,
  ) =>
      Chip(
        avatar: Icon(
          completed ? Icons.check_circle : Icons.radio_button_unchecked,
          size: 16,
          color: completed
              ? Theme.of(context).colorScheme.primary
              : Theme.of(context).colorScheme.outline,
        ),
        label: Text(
          '$mode: ${completed ? 'Completado' : 'Pendiente'}'
          '${completed ? ' (${GameProgress.completionScoreThreshold}+ pts)' : ''}',
        ),
        visualDensity: VisualDensity.compact,
      );
}
