
import 'dart:async';
import 'package:flutter/material.dart';
import 'package:flutter_overlay_window/flutter_overlay_window.dart';
import 'package:percent_indicator/circular_percent_indicator.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'pedometer_handler.dart';

class OverlayWidget extends StatefulWidget {
  const OverlayWidget({super.key});

  @override
  State<OverlayWidget> createState() => _OverlayWidgetState();
}

class _OverlayWidgetState extends State<OverlayWidget> {
  final PedometerHandler _pedometerHandler = PedometerHandler();
  StreamSubscription<int>? _stepCountSubscription;
  int _initialStepCount = 0;
  int _currentStepCount = 0;
  final int _stepGoal = 1000;

  @override
  void initState() {
    super.initState();
    _init();
  }

  Future<void> _init() async {
    final prefs = await SharedPreferences.getInstance();
    _initialStepCount = prefs.getInt('initialStepCount') ?? 0;
    _pedometerHandler.initPedometer();
    _stepCountSubscription = _pedometerHandler.stepCountStream.listen(_onStepCount);
  }

  void _onStepCount(int stepCount) {
    setState(() {
      _currentStepCount = stepCount - _initialStepCount;
    });

    if (_currentStepCount >= _stepGoal) {
      FlutterOverlayWindow.closeOverlay();
    }
  }

  @override
  void dispose() {
    _stepCountSubscription?.cancel();
    _pedometerHandler.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    double percent = _currentStepCount / _stepGoal;
    if (percent > 1.0) percent = 1.0;

    return Material(
      color: Colors.black.withOpacity(0.8),
      child: Center(
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            const Text(
              'Time to take a walk!',
              style: TextStyle(
                fontSize: 30,
                fontWeight: FontWeight.bold,
                color: Colors.white,
              ),
            ),
            const SizedBox(height: 40),
            CircularPercentIndicator(
              radius: 100.0,
              lineWidth: 13.0,
              percent: percent,
              center: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  const Icon(Icons.directions_walk, size: 40, color: Colors.white),
                  const SizedBox(height: 8),
                  Text(
                    "$_currentStepCount",
                    style: const TextStyle(
                      fontSize: 40,
                      fontWeight: FontWeight.bold,
                      color: Colors.white,
                    ),
                  ),
                  Text(
                    "/ $_stepGoal steps",
                    style: const TextStyle(
                      fontSize: 16,
                      color: Colors.white70,
                    ),
                  ),
                ],
              ),
              progressColor: const Color(0xFF928DAB),
              backgroundColor: Colors.white.withOpacity(0.2),
              circularStrokeCap: CircularStrokeCap.round,
            ),
          ],
        ),
      ),
    );
  }
}
