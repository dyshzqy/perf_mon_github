import 'package:flutter/material.dart';
import 'package:fl_chart/fl_chart.dart';

import 'perf_monitor_service.dart';
import 'perf_metrics.dart';

void main() {
  runApp(const PerfMonitorApp());
}

class PerfMonitorApp extends StatelessWidget {
  const PerfMonitorApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'Perf Monitor',
      theme: ThemeData(
        colorScheme: ColorScheme.fromSeed(seedColor: Colors.deepPurple),
        useMaterial3: true,
      ),
      home: const PerfMonitorHomePage(),
    );
  }
}

class PerfMonitorHomePage extends StatefulWidget {
  const PerfMonitorHomePage({super.key});

  @override
  State<PerfMonitorHomePage> createState() => _PerfMonitorHomePageState();
}

class _PerfMonitorHomePageState extends State<PerfMonitorHomePage> {
  final PerfMonitorService _monitorService = PerfMonitorService();
  PerfMetrics _metrics = PerfMetrics.empty();
  bool _hasSeenData = false;

  @override
  void initState() {
    super.initState();
    _monitorService.metricsStream.listen((metrics) {
      if (mounted) {
        setState(() {
          _metrics = metrics;
          if (!_hasSeenData &&
              (metrics.memoryTotalBytes > 0 || metrics.cpuUsage > 0)) {
            _hasSeenData = true;
          }
        });
      }
    });
    _monitorService.start();
  }

  @override
  void dispose() {
    _monitorService.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return DefaultTabController(
      length: 3,
      child: Scaffold(
        appBar: AppBar(
          title: const Text('Perf Monitor'),
          bottom: const TabBar(
            tabs: [
              Tab(icon: Icon(Icons.memory), text: 'CPU'),
              Tab(icon: Icon(Icons.storage), text: 'Memory'),
              Tab(icon: Icon(Icons.network_check), text: 'Network'),
            ],
          ),
        ),
        body: TabBarView(
          children: [_buildCpuTab(), _buildMemoryTab(), _buildNetworkTab()],
        ),
      ),
    );
  }

  Widget _buildCpuTab() {
    return _buildCardContainer(
      title: 'CPU Usage',
      subtitle: _hasSeenData
          ? '${_metrics.formattedCpu}% used'
          : 'Waiting for metrics (might not be supported on this platform)',
      child: Column(
        children: [
          Padding(
            padding: const EdgeInsets.all(24),
            child: CircularProgressIndicator(
              value: _hasSeenData ? _metrics.cpuUsage.clamp(0.0, 1.0) : null,
              strokeWidth: 14,
            ),
          ),
          Expanded(
            child: Padding(
              padding: const EdgeInsets.all(16),
              child: _buildCpuChart(),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildMemoryTab() {
    return _buildCardContainer(
      title: 'Memory',
      subtitle: _hasSeenData
          ? '${_metrics.memoryUsedBytes ~/ (1024 * 1024)} / ${_metrics.memoryTotalBytes ~/ (1024 * 1024)} MB'
          : 'Waiting for metrics (might not be supported on this platform)',
      child: Column(
        children: [
          Padding(
            padding: const EdgeInsets.all(16),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                LinearProgressIndicator(
                  value: _hasSeenData
                      ? _metrics.memoryUsageFraction.clamp(0.0, 1.0)
                      : null,
                ),
                const SizedBox(height: 16),
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Text(
                      'Used: ${_metrics.memoryUsedBytes ~/ (1024 * 1024)} MB',
                    ),
                    Text(
                      'Free: ${_metrics.memoryFreeBytes ~/ (1024 * 1024)} MB',
                    ),
                  ],
                ),
              ],
            ),
          ),
          Expanded(
            child: Padding(
              padding: const EdgeInsets.all(16),
              child: _buildMemoryChart(),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildNetworkTab() {
    return _buildCardContainer(
      title: 'Network',
      subtitle: _hasSeenData
          ? '${_metrics.formattedRxRate} ↓  •  ${_metrics.formattedTxRate} ↑'
          : 'Waiting for metrics (might not be supported on this platform)',
      child: Column(
        children: [
          Padding(
            padding: const EdgeInsets.all(16),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                _buildNetworkRow(
                  'Received',
                  _metrics.networkRxBytes,
                  _metrics.formattedRxRate,
                ),
                const SizedBox(height: 16),
                _buildNetworkRow(
                  'Sent',
                  _metrics.networkTxBytes,
                  _metrics.formattedTxRate,
                ),
              ],
            ),
          ),
          Expanded(
            child: Padding(
              padding: const EdgeInsets.all(16),
              child: _buildNetworkChart(),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildNetworkRow(String label, int bytes, String rate) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(label, style: const TextStyle(fontWeight: FontWeight.w600)),
        const SizedBox(height: 4),
        Text('Total: ${_formatBytes(bytes)}'),
        const SizedBox(height: 2),
        Text('Rate: $rate'),
      ],
    );
  }

  String _formatBytes(int bytes) {
    const units = ['B', 'KB', 'MB', 'GB'];
    var value = bytes.toDouble();
    var unitIndex = 0;
    while (value >= 1024 && unitIndex < units.length - 1) {
      value /= 1024;
      unitIndex++;
    }
    return '${value.toStringAsFixed(1)} ${units[unitIndex]}';
  }

  Widget _buildCardContainer({
    required String title,
    required String subtitle,
    required Widget child,
  }) {
    return Padding(
      padding: const EdgeInsets.all(16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Text(title, style: Theme.of(context).textTheme.titleLarge),
          const SizedBox(height: 4),
          Text(subtitle, style: Theme.of(context).textTheme.titleSmall),
          const SizedBox(height: 16),
          Expanded(child: Card(elevation: 2, child: child)),
        ],
      ),
    );
  }

  Widget _buildCpuChart() {
    final history = _monitorService.history;
    if (history.isEmpty) return const Center(child: Text('No data yet'));

    final spots = history.asMap().entries.map((e) {
      final index = e.key.toDouble();
      final value = e.value.cpuUsage * 100;
      return FlSpot(index, value);
    }).toList();

    return LineChart(
      LineChartData(
        gridData: const FlGridData(show: true),
        titlesData: const FlTitlesData(show: false),
        borderData: FlBorderData(show: true),
        minX: 0,
        maxX: spots.length.toDouble() - 1,
        minY: 0,
        maxY: 100,
        lineBarsData: [
          LineChartBarData(
            spots: spots,
            isCurved: true,
            color: Colors.blue,
            barWidth: 2,
            belowBarData: BarAreaData(show: false),
          ),
        ],
      ),
    );
  }

  Widget _buildMemoryChart() {
    final history = _monitorService.history;
    if (history.isEmpty) return const Center(child: Text('No data yet'));

    final spots = history.asMap().entries.map((e) {
      final index = e.key.toDouble();
      final value = e.value.memoryUsageFraction * 100;
      return FlSpot(index, value);
    }).toList();

    return LineChart(
      LineChartData(
        gridData: const FlGridData(show: true),
        titlesData: const FlTitlesData(show: false),
        borderData: FlBorderData(show: true),
        minX: 0,
        maxX: spots.length.toDouble() - 1,
        minY: 0,
        maxY: 100,
        lineBarsData: [
          LineChartBarData(
            spots: spots,
            isCurved: true,
            color: Colors.green,
            barWidth: 2,
            belowBarData: BarAreaData(show: false),
          ),
        ],
      ),
    );
  }

  Widget _buildNetworkChart() {
    final history = _monitorService.history;
    if (history.isEmpty) return const Center(child: Text('No data yet'));

    final rxSpots = history.asMap().entries.map((e) {
      final index = e.key.toDouble();
      final value = e.value.networkRxBytesPerSec / 1024; // KB/s
      return FlSpot(index, value);
    }).toList();

    final txSpots = history.asMap().entries.map((e) {
      final index = e.key.toDouble();
      final value = e.value.networkTxBytesPerSec / 1024; // KB/s
      return FlSpot(index, value);
    }).toList();

    return LineChart(
      LineChartData(
        gridData: const FlGridData(show: true),
        titlesData: const FlTitlesData(show: false),
        borderData: FlBorderData(show: true),
        minX: 0,
        maxX: rxSpots.length.toDouble() - 1,
        minY: 0,
        maxY:
            (rxSpots + txSpots)
                .map((s) => s.y)
                .reduce((a, b) => a > b ? a : b) *
            1.1,
        lineBarsData: [
          LineChartBarData(
            spots: rxSpots,
            isCurved: true,
            color: Colors.blue,
            barWidth: 2,
            belowBarData: BarAreaData(show: false),
          ),
          LineChartBarData(
            spots: txSpots,
            isCurved: true,
            color: Colors.red,
            barWidth: 2,
            belowBarData: BarAreaData(show: false),
          ),
        ],
      ),
    );
  }
}
