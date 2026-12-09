import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter/scheduler.dart';
import 'package:flutter/services.dart';

import '../data/game_progress_repository.dart';
import '../input/game_input_controller.dart';
import '../logic/game_engine.dart';
import '../models/game_state.dart';
import 'widgets/game_board.dart';
import 'widgets/game_controls.dart';
import 'widgets/game_hud.dart';
import 'widgets/game_status_overlay.dart';

class GamePage extends StatefulWidget {
  const GamePage({this.progressRepository, super.key});

  final GameProgressRepository? progressRepository;

  @override
  State<GamePage> createState() => _GamePageState();
}

class _GamePageState extends State<GamePage>
    with SingleTickerProviderStateMixin, WidgetsBindingObserver {
  final GameEngine game = GameEngine();
  final GameInputController input = GameInputController();
  late final GameProgressController progress;
  late Future<void> progressLoad;
  late final Ticker ticker;
  Duration? last;
  bool foreground = true;
  bool savingResult = false;
  String? resultSaveError;
  GameMode? pendingMode;
  GameStatus? pendingStatus;
  int pendingScore = 0;

  @override
  void initState() {
    super.initState();
    progress = GameProgressController(
      widget.progressRepository ?? SharedPreferencesGameProgressRepository(),
    )..addListener(_onProgressChanged);
    progressLoad = progress.load();

    WidgetsBinding.instance.addObserver(this);
    input.addListener(_onInputChanged);
    input.startListening();
    ticker = createTicker(_tick)..start();
  }

  void _onInputChanged() {
    if (mounted) setState(() {});
  }

  void _onProgressChanged() {
    if (mounted) setState(() {});
  }

  bool _isTerminal(GameStatus status) =>
      status == GameStatus.won ||
      status == GameStatus.lost ||
      status == GameStatus.finished;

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
      case GameEvent.asteroidHit:
        HapticFeedback.heavyImpact();
        break;
      case GameEvent.none:
        break;
    }

    if (_isTerminal(game.state.status)) {
      _saveRun(
        mode: game.state.mode,
        status: game.state.status,
        score: game.state.score,
      );
    }
    if (mounted) setState(() {});
  }

  void _saveRun({
    required GameMode mode,
    required GameStatus status,
    required int score,
  }) {
    if (savingResult) return;
    pendingMode = mode;
    pendingStatus = status;
    pendingScore = score;
    resultSaveError = null;
    savingResult = true;
    final operation = progress.recordResult(
      mode: mode,
      status: status,
      score: score,
    );
    unawaited(
      operation.then<void>(
        (_) {
          if (mounted) setState(() => savingResult = false);
        },
        onError: (Object error, StackTrace stackTrace) {
          if (mounted) {
            setState(() {
              savingResult = false;
              resultSaveError = error.toString();
            });
          }
        },
      ),
    );
  }

  void _retrySave() {
    final mode = pendingMode;
    final status = pendingStatus;
    if (mode == null || status == null) return;
    _saveRun(mode: mode, status: status, score: pendingScore);
    setState(() {});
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
    progress.removeListener(_onProgressChanged);
    progress.dispose();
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

  void _returnToModeSelection() {
    game.reset(game.state.size, mode: game.state.mode);
    setState(() => progressLoad = progress.load());
  }

  void _pause() {
    game.pause();
    setState(() {});
  }

  void _resume() {
    game.resume();
    setState(() {});
  }

  Widget _progressLoading() => const Scaffold(
        body: Center(
          child: CircularProgressIndicator(
            semanticsLabel: 'Cargando progreso guardado',
          ),
        ),
      );

  Widget _progressError(Object error) => Scaffold(
        appBar: AppBar(title: const Text('Gravity Ball · Flutter')),
        body: Center(
          child: Padding(
            padding: const EdgeInsets.all(24),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                const Icon(Icons.error_outline, size: 44),
                const SizedBox(height: 12),
                const Text(
                  'No se pudo cargar el progreso local.',
                  textAlign: TextAlign.center,
                ),
                const SizedBox(height: 8),
                Text(error.toString(), textAlign: TextAlign.center),
                const SizedBox(height: 16),
                FilledButton(
                  onPressed: () =>
                      setState(() => progressLoad = progress.load()),
                  child: const Text('Reintentar'),
                ),
              ],
            ),
          ),
        ),
      );

  @override
  Widget build(BuildContext context) => FutureBuilder<void>(
        future: progressLoad,
        builder: (context, snapshot) {
          if (snapshot.hasError) return _progressError(snapshot.error!);
          if (snapshot.connectionState != ConnectionState.done) {
            return _progressLoading();
          }
          return _buildGame(context);
        },
      );

  Widget _buildGame(BuildContext context) {
    final isSpace = game.state.mode == GameMode.infiniteSpace;
    final theme = isSpace
        ? ThemeData(
            useMaterial3: true,
            colorScheme: ColorScheme.fromSeed(
              seedColor: Colors.cyanAccent,
              brightness: Brightness.dark,
            ),
            scaffoldBackgroundColor: const Color(0xff080d24),
            appBarTheme: const AppBarTheme(
              backgroundColor: Color(0xff080d24),
              foregroundColor: Colors.white,
            ),
          )
        : Theme.of(context);

    return Theme(
      data: theme,
      child: Scaffold(
        appBar: AppBar(
          title: Text(
            isSpace ? 'Infinito espacial' : 'Gravity Ball · Flutter',
          ),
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
            if (game.state.status != GameStatus.ready)
              IconButton(
                tooltip: 'Reiniciar partida',
                onPressed:
                    savingResult || resultSaveError != null ? null : _restart,
                icon: const Icon(Icons.refresh),
              ),
          ],
        ),
        body: SafeArea(
          child: Column(
            children: [
              GameHud(
                state: game.state,
                progress: progress.progress,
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
                            progress: progress.progress,
                            savingResult: savingResult,
                            resultSaveError: resultSaveError,
                            onRetrySave: _retrySave,
                            onStart: _start,
                            onResume: _resume,
                            onChangeMode: _returnToModeSelection,
                            onModeSelected: (mode) => setState(
                              () => game.selectMode(
                                mode,
                                infiniteUnlocked:
                                    progress.progress.infiniteSpaceUnlocked,
                              ),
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
      ),
    );
  }
}
