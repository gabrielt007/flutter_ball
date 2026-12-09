import 'dart:async';

import 'package:flutter/services.dart';
import 'package:flutter/widgets.dart';
import 'package:sensors_plus/sensors_plus.dart';

enum SensorStatus { checking, available, unavailable }

class GameInputController extends ChangeNotifier {
  GameInputController({
    Stream<AccelerometerEvent> Function()? accelerometerStream,
    this.availabilityTimeout = const Duration(seconds: 2),
    this.calibrationSampleCount = 15,
  })  : assert(calibrationSampleCount > 0),
        _accelerometerStream = accelerometerStream ??
            (() => accelerometerEventStream(
                  samplingPeriod: SensorInterval.gameInterval,
                ));

  static const double _smoothingFactor = .18;
  static const double _deadZone = .3;
  static const double _maximumTilt = 6;

  final Stream<AccelerometerEvent> Function() _accelerometerStream;
  final Duration availabilityTimeout;
  final int calibrationSampleCount;

  StreamSubscription<AccelerometerEvent>? _subscription;
  Timer? _availabilityTimer;
  int _calibrationSamples = 0;
  double _calibrationX = 0;
  double _calibrationY = 0;
  Offset _calibrationOffset = Offset.zero;
  Offset _smoothedTilt = Offset.zero;

  Offset tilt = Offset.zero;
  double tiltZ = 0;
  bool manual = false;
  SensorStatus sensorStatus = SensorStatus.checking;

  bool get isCalibrating =>
      !manual &&
      sensorStatus == SensorStatus.available &&
      _calibrationSamples < calibrationSampleCount;

  void startListening() {
    if (_subscription != null) return;
    sensorStatus = SensorStatus.checking;
    _startAvailabilityTimer();
    try {
      _subscription = _accelerometerStream().listen(
        _onAccelerometerEvent,
        onError: (Object error) => _markUnavailable(),
        onDone: _markUnavailable,
      );
    } on PlatformException {
      _markUnavailable();
    } on MissingPluginException {
      _markUnavailable();
    }
    notifyListeners();
  }

  void _startAvailabilityTimer() {
    _availabilityTimer?.cancel();
    if (sensorStatus == SensorStatus.checking) {
      _availabilityTimer = Timer(availabilityTimeout, _markUnavailable);
    }
  }

  void _onAccelerometerEvent(AccelerometerEvent event) {
    if (!event.x.isFinite || !event.y.isFinite || !event.z.isFinite) return;

    _availabilityTimer?.cancel();
    if (sensorStatus != SensorStatus.available) {
      sensorStatus = SensorStatus.available;
      notifyListeners();
    }
    if (manual) return;
    tiltZ = event.z;

    final reading = Offset(-event.x, event.y);
    if (isCalibrating) {
      _calibrationSamples++;
      _calibrationX += reading.dx;
      _calibrationY += reading.dy;
      if (!isCalibrating) {
        _calibrationOffset = Offset(
          _calibrationX / calibrationSampleCount,
          _calibrationY / calibrationSampleCount,
        );
        _smoothedTilt = Offset.zero;
        tilt = Offset.zero;
        notifyListeners();
      }
      return;
    }

    final calibrated = reading - _calibrationOffset;
    _smoothedTilt += (calibrated - _smoothedTilt) * _smoothingFactor;
    tilt = Offset(
      _filterAxis(_smoothedTilt.dx),
      _filterAxis(_smoothedTilt.dy),
    );
  }

  double _filterAxis(double value) {
    final deadZoneAdjusted =
        value.abs() <= _deadZone ? 0.0 : value - value.sign * _deadZone;
    return deadZoneAdjusted.clamp(-_maximumTilt, _maximumTilt).toDouble();
  }

  void calibrate() {
    if (manual || sensorStatus != SensorStatus.available) return;
    _calibrationSamples = 0;
    _calibrationX = 0;
    _calibrationY = 0;
    _calibrationOffset = Offset.zero;
    _smoothedTilt = Offset.zero;
    tilt = Offset.zero;
    notifyListeners();
  }

  void setManual(bool enabled) {
    if (!enabled && sensorStatus == SensorStatus.unavailable) return;
    manual = enabled;
    _smoothedTilt = Offset.zero;
    tilt = Offset.zero;
    tiltZ = 0;
    if (!manual && sensorStatus == SensorStatus.available) {
      calibrate();
      return;
    }
    notifyListeners();
  }

  void setManualTilt(Offset value) {
    tilt = value;
    tiltZ = 0;
  }

  void pause() {
    _availabilityTimer?.cancel();
    _subscription?.pause();
    setManualTilt(Offset.zero);
  }

  void resume() {
    if (_subscription?.isPaused ?? false) {
      _subscription?.resume();
      _startAvailabilityTimer();
    }
  }

  void _markUnavailable() {
    _availabilityTimer?.cancel();
    sensorStatus = SensorStatus.unavailable;
    manual = true;
    setManualTilt(Offset.zero);
    notifyListeners();
  }

  @override
  void dispose() {
    _availabilityTimer?.cancel();
    _subscription?.cancel();
    super.dispose();
  }
}
