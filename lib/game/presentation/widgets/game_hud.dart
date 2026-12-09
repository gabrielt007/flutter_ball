import 'package:flutter/material.dart';

import '../../input/game_input_controller.dart';
import '../../logic/game_engine.dart';
import '../../models/game_state.dart';
import '../../data/game_progress_repository.dart';

class GameHud extends StatelessWidget {
  const GameHud({
    required this.state,
    required this.progress,
    required this.sensorStatus,
    required this.manual,
    required this.isCalibrating,
    super.key,
  });

  final GameState state;
  final GameProgress progress;
  final SensorStatus sensorStatus;
  final bool manual;
  final bool isCalibrating;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final sensorLabel = sensorStatus == SensorStatus.unavailable
        ? 'Sensor no disponible'
        : manual
            ? 'Control táctil'
            : sensorStatus == SensorStatus.checking
                ? 'Buscando sensor'
                : isCalibrating
                    ? 'Calibrando sensor'
                    : 'Sensor listo';

    return Card(
      margin: const EdgeInsets.fromLTRB(12, 8, 12, 4),
      child: Padding(
        padding: const EdgeInsets.all(12),
        child: Column(
          children: [
            Row(
              children: [
                Expanded(
                  child: _HudMetric(
                    label: 'PUNTAJE',
                    value: '${state.score}',
                    icon: Icons.stars_rounded,
                  ),
                ),
                Expanded(
                  child: _HudMetric(
                    label: 'NIVEL',
                    value: '${state.level}',
                    icon: Icons.trending_up,
                  ),
                ),
                Expanded(
                  child: _HudMetric(
                    label: 'VIDAS',
                    value: state.mode == GameMode.infiniteSpace
                        ? '${state.lives}/${GameEngine.maximumInfiniteLives}'
                        : '${state.lives}',
                    icon: Icons.favorite,
                  ),
                ),
              ],
            ),
            const SizedBox(height: 8),
            Wrap(
              alignment: WrapAlignment.center,
              spacing: 10,
              runSpacing: 4,
              children: [
                _HudTag(
                  icon: state.mode == GameMode.classic
                      ? Icons.flag_rounded
                      : state.mode == GameMode.timeAttack
                          ? Icons.timer_outlined
                          : Icons.public,
                  label: state.mode == GameMode.classic
                      ? 'Clásico'
                      : state.mode == GameMode.timeAttack
                          ? '${state.timeRemaining.ceil()} s'
                          : 'Infinito espacial',
                ),
                _HudTag(
                  icon: Icons.emoji_events_outlined,
                  label: 'Récord ${progress.bestScoreFor(state.mode)}',
                ),
                _HudTag(
                  icon: Icons.local_fire_department,
                  label: 'Combo x${state.comboMultiplier}',
                ),
                if (state.ballOnFire)
                  const _HudTag(
                    icon: Icons.local_fire_department,
                    label: 'Bola en llamas',
                    color: Color(0xffff7043),
                  ),
                if (state.shielded)
                  const _HudTag(icon: Icons.shield, label: 'Escudo'),
                if (state.doubleScoreActive)
                  _HudTag(
                    icon: Icons.bolt,
                    label: 'Puntos dobles '
                        '${state.doubleScoreRemaining.ceil()} s',
                  ),
                _HudTag(
                  icon: manual || sensorStatus == SensorStatus.unavailable
                      ? Icons.gamepad_outlined
                      : Icons.sensors,
                  label: sensorLabel,
                  color: sensorStatus == SensorStatus.unavailable
                      ? theme.colorScheme.errorContainer
                      : null,
                ),
              ],
            ),
            const SizedBox(height: 6),
            LinearProgressIndicator(
              value: state.mode == GameMode.classic
                  ? (state.targetsCollected / GameEngine.targetsToWin)
                      .clamp(0.0, 1.0)
                      .toDouble()
                  : state.mode == GameMode.timeAttack
                      ? (state.timeRemaining / GameEngine.timeAttackDuration)
                          .clamp(0.0, 1.0)
                          .toDouble()
                      : null,
              semanticsLabel: state.mode == GameMode.classic
                  ? 'Progreso de objetivos'
                  : state.mode == GameMode.timeAttack
                      ? 'Tiempo restante'
                      : 'Modo infinito espacial',
            ),
          ],
        ),
      ),
    );
  }
}

class _HudMetric extends StatelessWidget {
  const _HudMetric({
    required this.label,
    required this.value,
    required this.icon,
  });

  final String label;
  final String value;
  final IconData icon;

  @override
  Widget build(BuildContext context) => Column(
        children: [
          Icon(icon, size: 19, color: Theme.of(context).colorScheme.primary),
          const SizedBox(height: 2),
          Text(value, style: Theme.of(context).textTheme.titleLarge),
          Text(label, style: Theme.of(context).textTheme.labelSmall),
        ],
      );
}

class _HudTag extends StatelessWidget {
  const _HudTag({
    required this.icon,
    required this.label,
    this.color,
  });

  final IconData icon;
  final String label;
  final Color? color;

  @override
  Widget build(BuildContext context) => Chip(
        avatar: Icon(icon, size: 16),
        label: Text(label),
        backgroundColor: color,
        visualDensity: VisualDensity.compact,
        padding: EdgeInsets.zero,
      );
}
