import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter/scheduler.dart';
import 'package:flutter/services.dart';

import '../input/game_input_controller.dart';
import '../logic/game_engine.dart';
import '../models/game_state.dart';
import 'widgets/game_board.dart';
import 'widgets/game_controls.dart';
import 'widgets/game_hud.dart';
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
    switch (event) {
      case GameEvent.targetCollected:
        HapticFeedback.selectionClick();
        break;
      case GameEvent.obstacleHit:
        HapticFeedback.heavyImpact();
        break;
      case GameEvent.shieldUsed:
        HapticFeedback.lightImpact();
        break;
      case GameEvent.powerUpCollected:
        HapticFeedback.mediumImpact();
        break;
      case GameEvent.none:
        break;
    }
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
      game.pause();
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
    if (game.state.status != GameStatus.ready) {
      game.reset(game.state.size, mode: game.state.mode);
    }
    game.start();
    setState(() {});
  }

  void _restart() {
    game.reset(game.state.size, mode: game.state.mode);
    game.start();
    setState(() {});
  }

  void _pause() {
    game.pause();
    setState(() {});
  }

  void _resume() {
    game.resume();
    setState(() {});
  }

  @override
  Widget build(BuildContext context) => Scaffold(
        appBar: AppBar(
          title: const Text('Gravity Ball · Flutter'),
          actions: [
            if (game.state.status == GameStatus.running)
              IconButton(
                tooltip: 'Pausar partida',
                onPressed: _pause,
                icon: const Icon(Icons.pause_rounded),
              ),
            if (game.state.status == GameStatus.paused)
              IconButton(
                tooltip: 'Reanudar partida',
                onPressed: _resume,
                icon: const Icon(Icons.play_arrow_rounded),
              ),
            if (game.state.status == GameStatus.won ||
                game.state.status == GameStatus.lost ||
                game.state.status == GameStatus.finished)
              IconButton(
                tooltip: 'Volver a selección de modo',
                onPressed: () => setState(
                  () => game.reset(game.state.size, mode: game.state.mode),
                ),
                icon: const Icon(Icons.home_outlined),
              ),
            if (game.state.status != GameStatus.ready)
              IconButton(
                tooltip: 'Reiniciar partida',
                onPressed: _restart,
                icon: const Icon(Icons.refresh),
              ),
          ],
        ),
        body: SafeArea(
          child: Column(
            children: [
              GameHud(
                state: game.state,
                sensorStatus: input.sensorStatus,
                manual: input.manual,
                isCalibrating: input.isCalibrating,
              ),
              GameControls(
                manual: input.manual,
                sensorStatus: input.sensorStatus,
                isCalibrating: input.isCalibrating,
                onManualChanged: input.setManual,
                onCalibrate: input.calibrate,
              ),
              Expanded(
                child: Padding(
                  padding: const EdgeInsets.all(12),
                  child: LayoutBuilder(
                    builder: (context, constraints) {
                      final size =
                          Size(constraints.maxWidth, constraints.maxHeight);
                      if (size != game.state.size) {
                        game.reset(size, mode: game.state.mode);
                      }
                      return Stack(
                        fit: StackFit.expand,
                        children: [
                          GameBoard(state: game.state),
                          GameStatusOverlay(
                            state: game.state,
                            onStart: _start,
                            onResume: _resume,
                            onModeSelected: (mode) => setState(
                              () => game.selectMode(mode),
                            ),
                          ),
                        ],
                      );
                    },
                  ),
                ),
              ),
              if (input.manual) ManualDirectionPad(onTilt: input.setManualTilt),
            ],
          ),
        ),
      );
}
