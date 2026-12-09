import 'dart:async';

import 'package:flutter_test/flutter_test.dart';
import 'package:flutter_gravity_ball/game/input/game_input_controller.dart';
import 'package:sensors_plus/sensors_plus.dart';

void main() {
  late StreamController<AccelerometerEvent> events;
  late GameInputController input;

  setUp(() {
    events = StreamController<AccelerometerEvent>.broadcast(sync: true);
    input = GameInputController(
      accelerometerStream: () => events.stream,
      availabilityTimeout: const Duration(seconds: 1),
      calibrationSampleCount: 2,
    );
  });

  tearDown(() async {
    input.dispose();
    await events.close();
  });

  AccelerometerEvent reading(double x, double y) =>
      AccelerometerEvent(x, y, 9.8, DateTime.now());

  test('calibrates a neutral position and smooths abrupt readings', () {
    input.startListening();
    events.add(reading(0, 0));
    events.add(reading(0, 0));

    expect(input.sensorStatus, SensorStatus.available);
    expect(input.isCalibrating, isFalse);
    expect(input.tilt.dx, 0);

    events.add(reading(-4, 4));
    expect(input.tilt.dx, closeTo(.42, .001));
    expect(input.tilt.dy, closeTo(.42, .001));
  });

  test('falls back to tactile controls when no sensor event arrives', () async {
    input.dispose();
    input = GameInputController(
      accelerometerStream: () => events.stream,
      availabilityTimeout: const Duration(milliseconds: 5),
      calibrationSampleCount: 2,
    );
    input.startListening();
    await Future<void>.delayed(const Duration(milliseconds: 20));

    expect(input.sensorStatus, SensorStatus.unavailable);
    expect(input.manual, isTrue);
  });
}
