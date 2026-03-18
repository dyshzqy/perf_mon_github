package com.example.perf_mon_github

import android.app.ActivityManager
import android.content.Context
import android.net.TrafficStats
import io.flutter.embedding.android.FlutterActivity
import io.flutter.embedding.engine.FlutterEngine
import io.flutter.plugin.common.MethodChannel
import java.io.File

class MainActivity : FlutterActivity() {
  private companion object {
    private const val CHANNEL = "perf_monitor"
  }

  private var lastCpuTotal = 0L
  private var lastCpuIdle = 0L

  override fun configureFlutterEngine(flutterEngine: FlutterEngine) {
    super.configureFlutterEngine(flutterEngine)

    MethodChannel(flutterEngine.dartExecutor.binaryMessenger, CHANNEL)
      .setMethodCallHandler { call, result ->
        when (call.method) {
          "getMetrics" -> result.success(getMetrics())
          else -> result.notImplemented()
        }
      }
  }

  private fun getMetrics(): Map<String, Any> {
    return mapOf(
      "cpuUsage" to getCpuUsage(),
      "memory" to getMemoryInfo(),
      "network" to getNetworkInfo(),
    )
  }

  private fun getCpuUsage(): Double {
    try {
      val statLine = File("/proc/stat").bufferedReader().use { it.readLine() }
      val tokens = statLine.split("\s+").filter { it.isNotEmpty() }
      if (tokens.size < 5) return 0.0

      val user = tokens[1].toLongOrNull() ?: 0L
      val nice = tokens[2].toLongOrNull() ?: 0L
      val system = tokens[3].toLongOrNull() ?: 0L
      val idle = tokens[4].toLongOrNull() ?: 0L
      val iowait = tokens.getOrNull(5)?.toLongOrNull() ?: 0L
      val irq = tokens.getOrNull(6)?.toLongOrNull() ?: 0L
      val softirq = tokens.getOrNull(7)?.toLongOrNull() ?: 0L
      val steal = tokens.getOrNull(8)?.toLongOrNull() ?: 0L

      val total = user + nice + system + idle + iowait + irq + softirq + steal
      val idleAll = idle + iowait

      val diffTotal = total - lastCpuTotal
      val diffIdle = idleAll - lastCpuIdle
      lastCpuTotal = total
      lastCpuIdle = idleAll

      if (diffTotal <= 0) return 0.0
      return ((diffTotal - diffIdle).toDouble() / diffTotal.toDouble()).coerceIn(0.0, 1.0)
    } catch (e: Exception) {
      return 0.0
    }
  }

  private fun getMemoryInfo(): Map<String, Any> {
    return try {
      val activityManager = getSystemService(Context.ACTIVITY_SERVICE) as ActivityManager
      val memoryInfo = ActivityManager.MemoryInfo().also { activityManager.getMemoryInfo(it) }
      val total = memoryInfo.totalMem
      val avail = memoryInfo.availMem
      val used = (total - avail).coerceAtLeast(0L)
      mapOf(
        "total" to total,
        "used" to used,
        "free" to avail,
      )
    } catch (e: Exception) {
      mapOf("total" to 0, "used" to 0, "free" to 0)
    }
  }

  private fun getNetworkInfo(): Map<String, Any> {
    return try {
      val rx = TrafficStats.getTotalRxBytes().coerceAtLeast(0L)
      val tx = TrafficStats.getTotalTxBytes().coerceAtLeast(0L)
      mapOf("rxBytes" to rx, "txBytes" to tx)
    } catch (e: Exception) {
      mapOf("rxBytes" to 0, "txBytes" to 0)
    }
  }
}

