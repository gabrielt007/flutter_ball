import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter/scheduler.dart';
import 'package:flutter/services.dart';

import '../input/game_input_controller.dart';
import '../logic/game_engine.dart';
import '../models/game_state.dart';
import 'widgets/game_board.dart';
import 'widgets/game_status_overlay.dart';

class GamePage extends StatefulWidget {
  const GamePage({super.key});

  @override
  State<GamePage> createState() => _GamePageState();
}

class _GamePageState extends State<GamePage>
    with SingleTickerProviderStateMixin, WidgetsBindingObserver {
  final GameEngine game = GameEngine();
  final GameInputController input = GameInputController();
  late final Ticker ticker;
  Duration? last;
  bool foreground = true;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    input.addListener(_onInputChanged);
    input.startListening();
    ticker = createTicker(_tick)..start();
  }

  void _onInputChanged() {
    if (mounted) setState(() {});
  }

  void _tick(Duration now) {
    final dt = last == null
        ? 0.0
        : ((now - last!).inMicroseconds / 1000000).clamp(0.0, .035).toDouble();
    last = now;
    if (!foreground || game.state.status != GameStatus.running) return;
    final event = game.step(input.tilt, dt);
    if (event == 1) HapticFeedback.selectionClick();
    if (event == -1) HapticFeedback.heavyImpact();
    if (mounted) setState(() {});
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (kIsWeb && state == AppLifecycleState.inactive) return;
    foreground = state == AppLifecycleState.resumed;
    if (foreground) {
      input.resume();
      last = null;
    } else {
      input.pause();
    }
    if (mounted) setState(() {});
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    input.removeListener(_onInputChanged);
    input.dispose();
    ticker.dispose();
    super.dispose();
  }

  void _start() {
    if (game.state.status == GameStatus.won ||
        game.state.status == GameStatus.lost) {
      game.reset(game.state.size);
    }
    setState(game.start);
  }

  Widget _direction(IconData icon, Offset value) => Listener(
        onPointerDown: (_) {
          input.setManualTilt(value);
        },
        onPointerUp: (_) {
          input.setManualTilt(Offset.zero);
        },
        onPointerCancel: (_) {
          input.setManualTilt(Offset.zero);
        },
        child: Padding(
          padding: const EdgeInsets.all(10),
          child: Icon(icon, size: 32),
        ),
      );

  @override
  Widget build(BuildContext context) => Scaffold(
        appBar: AppBar(
          title: const Text('Gravity Ball · Flutter'),
          actions: [
            IconButton(
              tooltip: 'Reiniciar',
              onPressed: () => setState(() => game.reset(game.state.size)),
              icon: const Icon(Icons.refresh),
            ),
          ],
        ),
        body: SafeArea(
          child: Column(
            children: [
              Padding(
                padding: const EdgeInsets.all(12),
                child: Row(
                  mainAxisAlignment: MainAxisAlignment.spaceAround,
                  children: [
                    Text(
                      'Puntos: ${game.state.score}',
                      style: const TextStyle(
                        fontSize: 20,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                    Text(
                      'Vidas: ${game.state.lives}',
                      style: const TextStyle(fontSize: 20),
                    ),
                    Text(
                      'Nivel: ${game.state.level}',
                      style: const TextStyle(fontSize: 20),
                    ),
                  ],
                ),
              ),
              SwitchListTile(
                title: Text(
                  input.manual
                      ? input.sensorStatus == SensorStatus.unavailable
                          ? 'Acelerómetro no disponible · control táctil'
                          : 'Control táctil (pruebas rápidas)'
                      : input.sensorStatus == SensorStatus.checking
                          ? 'Buscando acelerómetro…'
                          : input.isCalibrating
                              ? 'Calibrando · mantén el móvil quieto'
                              : 'Control por acelerómetro',
                ),
                value: input.manual,
                onChanged: input.sensorStatus == SensorStatus.unavailable &&
                        input.manual
                    ? null
                    : input.setManual,
              ),
              if (!input.manual && input.sensorStatus == SensorStatus.available)
                TextButton.icon(
                  onPressed: input.calibrate,
                  icon: const Icon(Icons.center_focus_strong),
                  label: const Text('Calibrar posición'),
                ),
              Expanded(
                child: Padding(
                  padding: const EdgeInsets.all(12),
                  child: LayoutBuilder(
                    builder: (context, constraints) {
                      final size =
                          Size(constraints.maxWidth, constraints.maxHeight);
                      if (size != game.state.size) game.reset(size);
                      return Stack(
                        fit: StackFit.expand,
                        children: [
                          GameBoard(state: game.state),
                          GameStatusOverlay(
                            state: game.state,
                            onStart: _start,
                          ),
                        ],
                      );
                    },
                  ),
                ),
              ),
              if (input.manual)
                Row(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    _direction(Icons.arrow_back, const Offset(-6, 0)),
                    _direction(Icons.arrow_upward, const Offset(0, -6)),
                    _direction(Icons.arrow_downward, const Offset(0, 6)),
                    _direction(Icons.arrow_forward, const Offset(6, 0)),
                  ],
                ),
              Padding(
                padding: const EdgeInsets.all(8),
                child: Text(
                  'Objetivos: ${game.state.targetsCollected}/${GameEngine.targetsToWin}   '
                  'X: ${input.tilt.dx.toStringAsFixed(1)}   '
                  'Y: ${input.tilt.dy.toStringAsFixed(1)}   '
                  'Z: ${input.tiltZ.toStringAsFixed(1)} m/s²',
                ),
              ),
            ],
          ),
        ),
      );
}
