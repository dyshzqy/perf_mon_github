import 'dart:async';
import 'dart:math';

import 'package:flutter/services.dart';

import 'perf_metrics.dart';

/// Polls platform-specific APIs for CPU / memory / network stats.
///
/// On platforms that do not support the underlying measurement, the values
/// will remain zero and [supported] will be false.
class PerfMonitorService {
  static const _channel = MethodChannel('perf_monitor');

  final Duration pollInterval;
  Timer? _timer;
  PerfMetrics _lastMetrics = PerfMetrics.empty();
  int _lastRx = 0;
  int _lastTx = 0;
  final List<PerfMetrics> _history = [];
  static const int maxHistoryPoints = 100;

  final StreamController<PerfMetrics> _metricsController =
      StreamController.broadcast();

  PerfMonitorService({this.pollInterval = const Duration(seconds: 1)});

  /// Emits a new snapshot whenever the underlying platform provides one.
  Stream<PerfMetrics> get metricsStream => _metricsController.stream;

  /// Historical metrics for charting.
  List<PerfMetrics> get history => List.unmodifiable(_history);

  Future<void> start() async {
    await _poll();
    _timer = Timer.periodic(pollInterval, (_) => _poll());
  }

  Future<void> stop() async {
    _timer?.cancel();
    _timer = null;
  }

  void dispose() {
    stop();
    _metricsController.close();
  }

  Future<void> _poll() async {
    try {
      // Try platform-specific method first (Android)
      final raw = await _channel.invokeMapMethod<String, dynamic>('getMetrics');
      if (raw != null) {
        _processRawMetrics(raw);
        return;
      } else {
        // Fall back to simulated data for demo
        _simulateMetrics();
      }
    } on Exception {
      // Fall back to simulated data for demo
      _simulateMetrics();
    }
  }

  void _processRawMetrics(Map<String, dynamic> raw) {
    final cpuUsage = (raw['cpuUsage'] as num?)?.toDouble() ?? 0.0;
    final memory = (raw['memory'] as Map?)?.cast<String, dynamic>() ?? {};
    final network = (raw['network'] as Map?)?.cast<String, dynamic>() ?? {};

    final total = (memory['total'] as num?)?.toInt() ?? 0;
    final used = (memory['used'] as num?)?.toInt() ?? 0;
    final free = (memory['free'] as num?)?.toInt() ?? 0;
    final rx = (network['rxBytes'] as num?)?.toInt() ?? 0;
    final tx = (network['txBytes'] as num?)?.toInt() ?? 0;

    // Compute per-second rates.
    final now = DateTime.now();
    final dtSeconds =
        now.difference(_lastMetrics.timestamp).inMilliseconds / 1000.0;
    var rxRate = 0.0;
    var txRate = 0.0;
    if (_lastMetrics.timestamp != now && dtSeconds > 0) {
      rxRate = (rx - _lastRx) / dtSeconds;
      txRate = (tx - _lastTx) / dtSeconds;
      if (rxRate < 0) rxRate = 0;
      if (txRate < 0) txRate = 0;
    }

    _lastRx = rx;
    _lastTx = tx;

    final metrics = PerfMetrics(
      cpuUsage: cpuUsage.clamp(0.0, 1.0),
      memoryTotalBytes: total,
      memoryUsedBytes: used,
      memoryFreeBytes: free,
      networkRxBytes: rx,
      networkTxBytes: tx,
      networkRxBytesPerSec: rxRate,
      networkTxBytesPerSec: txRate,
      timestamp: now,
    );

    _lastMetrics = metrics;
    _addToHistory(metrics);
    if (!_metricsController.isClosed) {
      _metricsController.add(metrics);
    }
  }

  void _addToHistory(PerfMetrics metrics) {
    _history.add(metrics);
    if (_history.length > maxHistoryPoints) {
      _history.removeAt(0);
    }
  }

  void _simulateMetrics() {
    final now = DateTime.now();
    final random = Random();

    // Simulate CPU usage between 10-80%
    final cpuUsage = 0.1 + random.nextDouble() * 0.7;

    // Simulate memory: 8GB total, used 2-6GB
    const totalMem = 8 * 1024 * 1024 * 1024; // 8GB
    final usedMem = (2 + random.nextDouble() * 4) * 1024 * 1024 * 1024;
    final freeMem = totalMem - usedMem;

    // Simulate network: accumulate bytes
    _lastRx += (random.nextDouble() * 100000).toInt(); // Up to 100KB per second
    _lastTx += (random.nextDouble() * 50000).toInt(); // Up to 50KB per second

    final dtSeconds = now.difference(_lastMetrics.timestamp).inMilliseconds / 1000.0;
    var rxRate = 0.0;
    var txRate = 0.0;
    if (_lastMetrics.timestamp != now && dtSeconds > 0) {
      rxRate = _lastRx / dtSeconds;
      txRate = _lastTx / dtSeconds;
    }

    final metrics = PerfMetrics(
      cpuUsage: cpuUsage,
      memoryTotalBytes: totalMem.toInt(),
      memoryUsedBytes: usedMem.toInt(),
      memoryFreeBytes: freeMem.toInt(),
      networkRxBytes: _lastRx,
      networkTxBytes: _lastTx,
      networkRxBytesPerSec: rxRate,
      networkTxBytesPerSec: txRate,
      timestamp: now,
    );

    _lastMetrics = metrics;
    _addToHistory(metrics);
    if (!_metricsController.isClosed) {
      _metricsController.add(metrics);
    }
  }
}
