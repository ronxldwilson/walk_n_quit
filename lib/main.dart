
import 'dart:async';
import 'package:flutter/material.dart';
import 'package:flutter_animate/flutter_animate.dart';
import 'package:flutter_overlay_window/flutter_overlay_window.dart';
import 'package:percent_indicator/circular_percent_indicator.dart';
import 'package:permission_handler/permission_handler.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:usage_stats/usage_stats.dart';
import 'pedometer_handler.dart';
import 'app_usage_handler.dart';
import 'overlay_widget.dart';

@pragma("vm:entry-point")
void overlayMain() {
  runApp(const MaterialApp(
    home: OverlayWidget(),
  ));
}

void main() {
  runApp(const MyApp());
}

class MyApp extends StatelessWidget {
  const MyApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'Walk N Quit',
      theme: ThemeData.dark().copyWith(
        scaffoldBackgroundColor: const Color(0xFF121212),
      ),
      home: const HomeScreen(),
    );
  }
}

class HomeScreen extends StatefulWidget {
  const HomeScreen({super.key});

  @override
  State<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends State<HomeScreen> {
  final PedometerHandler _pedometerHandler = PedometerHandler();
  final AppUsageHandler _appUsageHandler = AppUsageHandler();
  StreamSubscription<int>? _stepCountSubscription;
  StreamSubscription<Duration>? _timeRemainingSubscription;
  StreamSubscription<void>? _timeLimitReachedSubscription;

  int _stepCount = 0;
  final int _stepGoal = 100;
  Duration _timeRemaining = const Duration(minutes: 1, seconds: 0);

  @override
  void initState() {
    super.initState();
    _init();
  }

  Future<void> _init() async {
    if (await Permission.activityRecognition.request().isGranted) {
      _pedometerHandler.initPedometer();
      _stepCountSubscription = _pedometerHandler.stepCountStream.listen(_onStepCount);
    }

    await _checkOverlayPermission();
    await _checkUsageStatsPermission();

    _appUsageHandler.startMonitoring();
    _timeRemainingSubscription = _appUsageHandler.timeRemainingStream.listen(_onTimeRemaining);
    _timeLimitReachedSubscription = _appUsageHandler.timeLimitReachedStream.listen(_onTimeLimitReached);

  }

  void _onStepCount(int stepCount) {
    setState(() {
      _stepCount = stepCount;
    });
  }

  void _onTimeRemaining(Duration timeRemaining) {
    setState(() {
      _timeRemaining = timeRemaining;
    });
  }

  Future<void> _onTimeLimitReached(void _) async {
    print("Time limit reached! Locking screen...");
    final prefs = await SharedPreferences.getInstance();
    await prefs.setInt('initialStepCount', _stepCount);
    await FlutterOverlayWindow.showOverlay(
      height: 1000, // Using a large height to cover the screen
      width: 500,
      alignment: OverlayAlignment.center,
      flag: OverlayFlag.focusPointer,
    );
  }

  Future<void> _checkOverlayPermission() async {
    bool? isGranted = await FlutterOverlayWindow.isPermissionGranted();
    if (isGranted == null || !isGranted) {
      // ignore: use_build_context_synchronously
      showDialog(
        context: context,
        builder: (context) => AlertDialog(
          title: const Text('Permission Required'),
          content: const Text('Please grant overlay permission to this app in the settings.'),
          actions: [
            TextButton(
              onPressed: () {
                FlutterOverlayWindow.requestPermission();
                Navigator.of(context).pop();
              },
              child: const Text('Open Settings'),
            ),
          ],
        ),
      );
    }
  }

  Future<void> _checkUsageStatsPermission() async {
    bool? isGranted = await UsageStats.checkUsagePermission();
    if (isGranted == null || !isGranted) {
      // ignore: use_build_context_synchronously
      showDialog(
        context: context,
        builder: (context) => AlertDialog(
          title: const Text('Permission Required'),
          content: const Text('Please grant usage access permission to this app in the settings.'),
          actions: [
            TextButton(
              onPressed: () {
                UsageStats.grantUsagePermission();
                Navigator.of(context).pop();
              },
              child: const Text('Open Settings'),
            ),
          ],
        ),
      );
    }
  }

  @override
  void dispose() {
    _stepCountSubscription?.cancel();
    _timeRemainingSubscription?.cancel();
    _timeLimitReachedSubscription?.cancel();
    _pedometerHandler.dispose();
    _appUsageHandler.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    double percent = _stepCount / _stepGoal;
    if (percent > 1.0) percent = 1.0;

    return Scaffold(
      body: Container(
        decoration: const BoxDecoration(
          gradient: LinearGradient(
            colors: [Color(0xFF1F1C2C), Color(0xFF928DAB)],
            begin: Alignment.topLeft,
            end: Alignment.bottomRight,
          ),
        ),
        child: SafeArea(
          child: Center(
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                const Text(
                  'Walk N Quit',
                  style: TextStyle(
                    fontSize: 40,
                    fontWeight: FontWeight.bold,
                    color: Colors.white,
                  ),
                ).animate().fadeIn(duration: 900.ms).slideY(begin: -0.5),
                const SizedBox(height: 50),
                CircularPercentIndicator(
                  radius: 120.0,
                  lineWidth: 15.0,
                  percent: percent,
                  center: Column(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      const Icon(Icons.directions_walk, size: 50, color: Colors.white),
                      const SizedBox(height: 10),
                      Text(
                        "$_stepCount",
                        style: const TextStyle(
                          fontSize: 45,
                          fontWeight: FontWeight.bold,
                          color: Colors.white,
                        ),
                      ),
                      Text(
                        "/ $_stepGoal steps",
                        style: const TextStyle(
                          fontSize: 18,
                          color: Colors.white70,
                        ),
                      ),
                    ],
                  ),
                  progressColor: const Color(0xFF928DAB),
                  backgroundColor: Colors.white.withOpacity(0.2),
                  circularStrokeCap: CircularStrokeCap.round,
                  animation: true,
                  animationDuration: 1200,
                ).animate().scale(duration: 700.ms, curve: Curves.easeOutBack),
                const SizedBox(height: 50),
                const Text(
                  'Time Until Lock',
                  style: TextStyle(
                    fontSize: 22,
                    fontWeight: FontWeight.w500,
                    color: Colors.white70,
                  ),
                ).animate().fadeIn(delay: 300.ms, duration: 900.ms),
                const SizedBox(height: 10),
                Text(
                  '${_timeRemaining.inMinutes.toString().padLeft(2, '0')}:${(_timeRemaining.inSeconds % 60).toString().padLeft(2, '0')}',
                  style: const TextStyle(
                    fontSize: 60,
                    fontWeight: FontWeight.bold,
                    color: Colors.white,
                  ),
                ).animate().fadeIn(delay: 400.ms, duration: 900.ms),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
