import 'package:flutter/material.dart';

import '../../input/game_input_controller.dart';

class GameControls extends StatelessWidget {
  const GameControls({
    required this.manual,
    required this.sensorStatus,
    required this.isCalibrating,
    required this.onManualChanged,
    required this.onCalibrate,
    super.key,
  });

  final bool manual;
  final SensorStatus sensorStatus;
  final bool isCalibrating;
  final ValueChanged<bool> onManualChanged;
  final VoidCallback onCalibrate;

  @override
  Widget build(BuildContext context) => Card(
        margin: const EdgeInsets.symmetric(horizontal: 12, vertical: 4),
        child: Column(
          children: [
            SwitchListTile(
              secondary: Icon(manual ? Icons.gamepad : Icons.sensors),
              title: Text(manual ? 'Control táctil' : 'Acelerómetro'),
              subtitle: Text(
                sensorStatus == SensorStatus.unavailable
                    ? 'No disponible; usa las flechas'
                    : isCalibrating
                        ? 'Mantén el móvil quieto mientras calibra'
                        : manual
                            ? 'Mantén pulsadas las flechas para moverte'
                            : 'Inclina el móvil para mover la bolita',
              ),
              value: manual,
              onChanged: sensorStatus == SensorStatus.unavailable && manual
                  ? null
                  : onManualChanged,
            ),
            if (!manual && sensorStatus == SensorStatus.available)
              Align(
                alignment: Alignment.centerRight,
                child: TextButton.icon(
                  onPressed: onCalibrate,
                  icon: const Icon(Icons.center_focus_strong),
                  label: const Text('Calibrar posición'),
                ),
              ),
          ],
        ),
      );
}

class ManualDirectionPad extends StatelessWidget {
  const ManualDirectionPad({required this.onTilt, super.key});

  final ValueChanged<Offset> onTilt;

  @override
  Widget build(BuildContext context) => Card(
        margin: const EdgeInsets.symmetric(horizontal: 12, vertical: 4),
        child: Padding(
          padding: const EdgeInsets.symmetric(vertical: 2),
          child: Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              _DirectionButton(
                icon: Icons.arrow_back,
                value: const Offset(-6, 0),
                onTilt: onTilt,
              ),
              _DirectionButton(
                icon: Icons.arrow_upward,
                value: const Offset(0, -6),
                onTilt: onTilt,
              ),
              _DirectionButton(
                icon: Icons.arrow_downward,
                value: const Offset(0, 6),
                onTilt: onTilt,
              ),
              _DirectionButton(
                icon: Icons.arrow_forward,
                value: const Offset(6, 0),
                onTilt: onTilt,
              ),
            ],
          ),
        ),
      );
}

class _DirectionButton extends StatelessWidget {
  const _DirectionButton({
    required this.icon,
    required this.value,
    required this.onTilt,
  });

  final IconData icon;
  final Offset value;
  final ValueChanged<Offset> onTilt;

  @override
  Widget build(BuildContext context) => Listener(
        onPointerDown: (_) => onTilt(value),
        onPointerUp: (_) => onTilt(Offset.zero),
        onPointerCancel: (_) => onTilt(Offset.zero),
        child: IconButton(
          tooltip: value.dx < 0
              ? 'Mover a la izquierda'
              : value.dx > 0
                  ? 'Mover a la derecha'
                  : value.dy < 0
                      ? 'Mover hacia arriba'
                      : 'Mover hacia abajo',
          onPressed: () {},
          icon: Icon(icon),
        ),
      );
}
