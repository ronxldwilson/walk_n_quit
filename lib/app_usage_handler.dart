import 'dart:async';
import 'package:usage_stats/usage_stats.dart';

class AppUsageHandler {
  final Duration _timeLimit = const Duration(minutes: 15);
  Timer? _timer;
  final StreamController<void> _timeLimitReachedController = StreamController<void>.broadcast();
  final StreamController<Duration> _timeRemainingController = StreamController<Duration>.broadcast();

  Stream<void> get timeLimitReachedStream => _timeLimitReachedController.stream;
  Stream<Duration> get timeRemainingStream => _timeRemainingController.stream;

  void startMonitoring() {
    print("Starting app usage monitoring...");
    _timer = Timer.periodic(const Duration(seconds: 10), (timer) async {
      print("Timer fired!");
      DateTime endDate = DateTime.now();
      DateTime startDate = endDate.subtract(_timeLimit);
      List<UsageInfo> usageStats = await UsageStats.queryUsageStats(startDate, endDate);
      print("App usage info list: $usageStats");

      // Filter out the launcher and this app itself
      usageStats = usageStats.where((info) => info.packageName != 'com.example.walk_n_quit' && !info.packageName!.contains('launcher')).toList();

      Duration totalUsage = usageStats.fold(Duration.zero, (previousValue, element) => previousValue + Duration(milliseconds: int.parse(element.totalTimeInForeground!)));
      print("Total usage: $totalUsage");

      Duration timeRemaining = _timeLimit - totalUsage;
      if (timeRemaining < Duration.zero) {
        timeRemaining = Duration.zero;
      }
      _timeRemainingController.add(timeRemaining);

      if (totalUsage >= _timeLimit) {
        _timeLimitReachedController.add(null);
        stopMonitoring();
      }
    });
  }

  void stopMonitoring() {
    _timer?.cancel();
  }

  void dispose() {
    _timeLimitReachedController.close();
    _timeRemainingController.close();
    _timer?.cancel();
  }
}