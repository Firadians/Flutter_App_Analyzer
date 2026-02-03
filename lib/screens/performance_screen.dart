import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:flutter_analyzer/providers/flutter_shield_provider.dart';
import 'package:flutter_analyzer/screens/app_selection_screen.dart';
import 'package:flutter_analyzer/services/system_performance_service.dart';

class PerformanceScreen extends StatelessWidget {
  const PerformanceScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFFF8FAFC),
      appBar: AppBar(
        elevation: 0,
        title: const Text(
          'Performance Monitor',
          style: TextStyle(fontWeight: FontWeight.w600),
        ),
        actions: [
          Consumer<FlutterShieldProvider>(
            builder: (context, provider, _) {
              return IconButton(
                icon: const Icon(Icons.apps),
                tooltip: 'Select App to Monitor',
                onPressed: () async {
                  final packageName = await Navigator.push<String>(
                    context,
                    MaterialPageRoute(
                      builder: (_) => const AppSelectionScreen(),
                    ),
                  );
                  if (packageName != null && context.mounted) {
                    provider.startPerformanceMonitoring(packageName: packageName);
                  }
                },
              );
            },
          ),
        ],
      ),
      body: Consumer<FlutterShieldProvider>(
        builder: (context, provider, _) {
          final heatmap = provider.getRebuildHeatmap();
          final systemMetrics = provider.currentSystemMetrics;
          final isMonitoring = provider.isSystemPerformanceMonitoring;

          if (heatmap.isEmpty && systemMetrics == null) {
            return Center(
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Icon(Icons.speed, size: 64, color: Colors.grey[400]),
                  const SizedBox(height: 16),
                  Text(
                    'No performance data yet',
                    style: TextStyle(color: Colors.grey[600]),
                  ),
                  const SizedBox(height: 8),
                  Text(
                    isMonitoring && provider.monitoredPackageName != null
                        ? 'Monitoring: ${provider.monitoredPackageName}'
                        : 'Currently monitoring: FlutterShield app',
                    style: TextStyle(
                      color: Colors.grey[500],
                      fontSize: 12,
                    ),
                    textAlign: TextAlign.center,
                  ),
                  const SizedBox(height: 16),
                  Card(
                    color: Colors.blue[50],
                    child: Padding(
                      padding: const EdgeInsets.all(16),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Row(
                            children: [
                              Icon(Icons.info, color: Colors.blue[700], size: 20),
                              const SizedBox(width: 8),
                              Text(
                                'About Instrumentation',
                                style: TextStyle(
                                  fontWeight: FontWeight.bold,
                                  color: Colors.blue[900],
                                ),
                              ),
                            ],
                          ),
                          const SizedBox(height: 12),
                          Text(
                            'What is Instrumentation?',
                            style: TextStyle(
                              fontWeight: FontWeight.w600,
                              fontSize: 14,
                              color: Colors.blue[800],
                            ),
                          ),
                          const SizedBox(height: 4),
                          Text(
                            'Instrumentation means adding code to an app to track its internal behavior (like widget rebuilds). This requires:',
                            style: TextStyle(
                              fontSize: 12,
                              color: Colors.blue[800],
                            ),
                          ),
                          const SizedBox(height: 8),
                          Padding(
                            padding: const EdgeInsets.only(left: 8),
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(
                                  '• Access to the app\'s source code, OR',
                                  style: TextStyle(fontSize: 11, color: Colors.blue[700]),
                                ),
                                Text(
                                  '• Root access to modify the app, OR',
                                  style: TextStyle(fontSize: 11, color: Colors.blue[700]),
                                ),
                                Text(
                                  '• The app must be built with monitoring hooks',
                                  style: TextStyle(fontSize: 11, color: Colors.blue[700]),
                                ),
                              ],
                            ),
                          ),
                          const SizedBox(height: 12),
                          Container(
                            padding: const EdgeInsets.all(8),
                            decoration: BoxDecoration(
                              color: Colors.orange[50],
                              borderRadius: BorderRadius.circular(4),
                            ),
                            child: Text(
                              'Alternative: We can monitor system-level metrics (CPU, memory, frame rate) without instrumentation using Android APIs.',
                              style: TextStyle(
                                fontSize: 11,
                                color: Colors.orange[900],
                                fontStyle: FontStyle.italic,
                              ),
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                ],
              ),
            );
          }

          final sortedEntries = heatmap.entries.toList()
            ..sort((a, b) => b.value.compareTo(a.value));

          return ListView(
            padding: const EdgeInsets.all(16),
            children: [
              if (systemMetrics != null) ...[
                _buildSystemMetricsCard(context, systemMetrics),
                const SizedBox(height: 16),
              ],
              if (heatmap.isNotEmpty) ...[
                _buildSummaryCard(context, heatmap),
                const SizedBox(height: 16),
                const Text(
                  'Rebuild Heatmap',
                  style: TextStyle(
                    fontSize: 18,
                    fontWeight: FontWeight.bold,
                  ),
                ),
                const SizedBox(height: 12),
                ...sortedEntries.map((entry) {
                  return _buildHeatmapItem(context, entry.key, entry.value);
                }),
              ],
            ],
          );
        },
      ),
    );
  }

  Widget _buildSummaryCard(BuildContext context, Map<String, int> heatmap) {
    final totalRebuilds = heatmap.values.fold(0, (sum, count) => sum + count);
    final maxRebuilds = heatmap.values.isNotEmpty
        ? heatmap.values.reduce((a, b) => a > b ? a : b)
        : 0;
    final widgetCount = heatmap.length;

    return Card(
      child: Padding(
        padding: const EdgeInsets.all(20),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Text(
              'Performance Summary',
              style: TextStyle(
                fontSize: 20,
                fontWeight: FontWeight.bold,
              ),
            ),
            const SizedBox(height: 16),
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceAround,
              children: [
                _buildStatItem('Total Rebuilds', totalRebuilds.toString()),
                _buildStatItem('Widgets', widgetCount.toString()),
                _buildStatItem('Max', maxRebuilds.toString()),
              ],
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildStatItem(String label, String value) {
    return Column(
      children: [
        Text(
          value,
          style: const TextStyle(
            fontSize: 24,
            fontWeight: FontWeight.bold,
            color: Colors.blue,
          ),
        ),
        const SizedBox(height: 4),
        Text(
          label,
          style: TextStyle(
            color: Colors.grey[600],
            fontSize: 12,
          ),
        ),
      ],
    );
  }

  Widget _buildHeatmapItem(BuildContext context, String widgetName, int count) {
    final maxCount = context
        .read<FlutterShieldProvider>()
        .getRebuildHeatmap()
        .values
        .reduce((a, b) => a > b ? a : b);
    final intensity = maxCount > 0 ? count / maxCount : 0.0;

    Color color;
    if (intensity > 0.7) {
      color = Colors.red;
    } else if (intensity > 0.4) {
      color = Colors.orange;
    } else {
      color = Colors.green;
    }

    return Card(
      margin: const EdgeInsets.only(bottom: 12),
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Row(
          children: [
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    widgetName,
                    style: const TextStyle(
                      fontSize: 16,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                  const SizedBox(height: 4),
                  Text(
                    '$count rebuilds',
                    style: TextStyle(
                      color: Colors.grey[600],
                      fontSize: 14,
                    ),
                  ),
                ],
              ),
            ),
            Container(
              width: 60,
              height: 8,
              decoration: BoxDecoration(
                color: Colors.grey[200],
                borderRadius: BorderRadius.circular(4),
              ),
              child: FractionallySizedBox(
                alignment: Alignment.centerLeft,
                widthFactor: intensity,
                child: Container(
                  decoration: BoxDecoration(
                    color: color,
                    borderRadius: BorderRadius.circular(4),
                  ),
                ),
              ),
            ),
            const SizedBox(width: 12),
            Text(
              '${(intensity * 100).toInt()}%',
              style: TextStyle(
                color: color,
                fontWeight: FontWeight.bold,
                fontSize: 14,
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildSystemMetricsCard(BuildContext context, SystemPerformanceMetrics metrics) {
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(20),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                const Text(
                  'System Performance',
                  style: TextStyle(
                    fontSize: 20,
                    fontWeight: FontWeight.bold,
                  ),
                ),
                Container(
                  padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                  decoration: BoxDecoration(
                    color: Colors.green[100],
                    borderRadius: BorderRadius.circular(4),
                  ),
                  child: Text(
                    'LIVE',
                    style: TextStyle(
                      color: Colors.green[800],
                      fontSize: 10,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 16),
            Text(
              metrics.appName,
              style: TextStyle(
                fontSize: 14,
                color: Colors.grey[600],
              ),
            ),
            const SizedBox(height: 16),
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceAround,
              children: [
                _buildMetricItem(
                  'CPU',
                  '${metrics.cpuUsage.toStringAsFixed(1)}%',
                  _getCpuColor(metrics.cpuUsage),
                  Icons.speed,
                ),
                _buildMetricItem(
                  'Memory',
                  '${metrics.memoryUsedMB.toStringAsFixed(1)} MB',
                  _getMemoryColor(metrics.memoryPercent),
                  Icons.memory,
                ),
                if (metrics.frameRate != null)
                  _buildMetricItem(
                    'FPS',
                    '${metrics.frameRate}',
                    _getFpsColor(metrics.frameRate!),
                    Icons.video_library,
                  ),
              ],
            ),
            if (metrics.memoryPercent > 0) ...[
              const SizedBox(height: 16),
              Row(
                children: [
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          'Memory Usage',
                          style: TextStyle(
                            fontSize: 12,
                            color: Colors.grey[600],
                          ),
                        ),
                        const SizedBox(height: 4),
                        LinearProgressIndicator(
                          value: metrics.memoryPercent / 100,
                          backgroundColor: Colors.grey[200],
                          valueColor: AlwaysStoppedAnimation<Color>(
                            _getMemoryColor(metrics.memoryPercent),
                          ),
                        ),
                        const SizedBox(height: 4),
                        Text(
                          '${metrics.memoryPercent.toStringAsFixed(1)}% of system memory',
                          style: TextStyle(
                            fontSize: 10,
                            color: Colors.grey[500],
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ],
          ],
        ),
      ),
    );
  }

  Widget _buildMetricItem(String label, String value, Color color, IconData icon) {
    return Column(
      children: [
        Icon(icon, color: color, size: 32),
        const SizedBox(height: 8),
        Text(
          value,
          style: TextStyle(
            fontSize: 20,
            fontWeight: FontWeight.bold,
            color: color,
          ),
        ),
        const SizedBox(height: 4),
        Text(
          label,
          style: TextStyle(
            color: Colors.grey[600],
            fontSize: 12,
          ),
        ),
      ],
    );
  }

  Color _getCpuColor(double cpuUsage) {
    if (cpuUsage > 80) return Colors.red;
    if (cpuUsage > 50) return Colors.orange;
    return Colors.green;
  }

  Color _getMemoryColor(double memoryPercent) {
    if (memoryPercent > 80) return Colors.red;
    if (memoryPercent > 50) return Colors.orange;
    return Colors.green;
  }

  Color _getFpsColor(int fps) {
    if (fps < 30) return Colors.red;
    if (fps < 50) return Colors.orange;
    return Colors.green;
  }
}

