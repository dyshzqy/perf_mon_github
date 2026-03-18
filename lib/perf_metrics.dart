class PerfMetrics {
  final double cpuUsage; // 0.0 - 1.0
  final int memoryTotalBytes;
  final int memoryUsedBytes;
  final int memoryFreeBytes;
  final int networkRxBytes;
  final int networkTxBytes;
  final double networkRxBytesPerSec;
  final double networkTxBytesPerSec;
  final DateTime timestamp;

  const PerfMetrics({
    required this.cpuUsage,
    required this.memoryTotalBytes,
    required this.memoryUsedBytes,
    required this.memoryFreeBytes,
    required this.networkRxBytes,
    required this.networkTxBytes,
    required this.networkRxBytesPerSec,
    required this.networkTxBytesPerSec,
    required this.timestamp,
  });

  factory PerfMetrics.empty() => PerfMetrics(
    cpuUsage: 0,
    memoryTotalBytes: 0,
    memoryUsedBytes: 0,
    memoryFreeBytes: 0,
    networkRxBytes: 0,
    networkTxBytes: 0,
    networkRxBytesPerSec: 0,
    networkTxBytesPerSec: 0,
    timestamp: DateTime.now(),
  );

  double get memoryUsageFraction {
    if (memoryTotalBytes <= 0) return 0.0;
    return memoryUsedBytes / memoryTotalBytes;
  }

  String get formattedCpu => (cpuUsage * 100).toStringAsFixed(1);
  String get formattedMemoryUsage =>
      (memoryUsageFraction * 100).toStringAsFixed(1);
  String get formattedRxRate => _formatBytesPerSecond(networkRxBytesPerSec);
  String get formattedTxRate => _formatBytesPerSecond(networkTxBytesPerSec);

  static String _formatBytesPerSecond(double bytesPerSec) {
    const units = ['B/s', 'KB/s', 'MB/s', 'GB/s'];
    var value = bytesPerSec;
    var unitIndex = 0;
    while (value >= 1024 && unitIndex < units.length - 1) {
      value /= 1024;
      unitIndex++;
    }
    return '${value.toStringAsFixed(1)} ${units[unitIndex]}';
  }
}
