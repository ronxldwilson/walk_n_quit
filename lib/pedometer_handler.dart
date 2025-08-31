
import 'dart:async';
import 'package:pedometer/pedometer.dart';

class PedometerHandler {
  late Stream<StepCount> _stepCountStream;
  final StreamController<int> _stepController = StreamController<int>.broadcast();
  Stream<int> get stepCountStream => _stepController.stream;

  Future<void> initPedometer() async {
    _stepCountStream = Pedometer.stepCountStream;
    _stepCountStream.listen(_onStepCount).onError(_onStepCountError);
  }

  void _onStepCount(StepCount event) {
    _stepController.add(event.steps);
  }

  void _onStepCountError(error) {
    print("Pedometer Error: $error");
    _stepController.addError('Pedometer not available');
  }

  void dispose() {
    _stepController.close();
  }
}
