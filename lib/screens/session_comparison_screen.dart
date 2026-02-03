import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:flutter_analyzer/providers/flutter_shield_provider.dart';
import 'package:flutter_analyzer/models/performance_metrics.dart';

class SessionComparisonScreen extends StatelessWidget {
  const SessionComparisonScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFFF8FAFC),
      appBar: AppBar(
        elevation: 0,
        title: const Text(
          'Session Comparison',
          style: TextStyle(fontWeight: FontWeight.w600),
        ),
      ),
      body: Consumer<FlutterShieldProvider>(
        builder: (context, provider, _) {
          if (provider.sessions.length < 2) {
            return Center(
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Icon(Icons.compare_arrows, size: 64, color: Colors.grey[400]),
                  const SizedBox(height: 16),
                  Text(
                    'Need at least 2 sessions to compare',
                    style: TextStyle(color: Colors.grey[600]),
                  ),
                  const SizedBox(height: 8),
                  Text(
                    'Create multiple performance sessions to see differences',
                    style: TextStyle(
                      color: Colors.grey[500],
                      fontSize: 12,
                    ),
                    textAlign: TextAlign.center,
                  ),
                ],
              ),
            );
          }

          return ListView(
            padding: const EdgeInsets.all(16),
            children: [
              const Text(
                'Select Sessions to Compare',
                style: TextStyle(
                  fontSize: 18,
                  fontWeight: FontWeight.bold,
                ),
              ),
              const SizedBox(height: 16),
              ...provider.sessions.map((session) {
                return _buildSessionCard(context, session);
              }),
            ],
          );
        },
      ),
    );
  }

  Widget _buildSessionCard(BuildContext context, PerformanceSession session) {
    return Card(
      margin: const EdgeInsets.only(bottom: 12),
      child: InkWell(
        onTap: () {
        },
        child: Padding(
          padding: const EdgeInsets.all(16),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Text(
                    'Session ${session.id.substring(0, 8)}',
                    style: const TextStyle(
                      fontSize: 16,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                  Text(
                    _formatDate(session.startTime),
                    style: TextStyle(
                      color: Colors.grey[600],
                      fontSize: 12,
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 12),
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceAround,
                children: [
                  _buildMetricItem('API Calls', session.totalApiCalls.toString()),
                  _buildMetricItem('Rebuilds', session.totalRebuilds.toString()),
                  _buildMetricItem(
                    'Avg Latency',
                    '${session.averageApiLatency.toStringAsFixed(0)}ms',
                  ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildMetricItem(String label, String value) {
    return Column(
      children: [
        Text(
          value,
          style: const TextStyle(
            fontSize: 18,
            fontWeight: FontWeight.bold,
            color: Colors.blue,
          ),
        ),
        const SizedBox(height: 4),
        Text(
          label,
          style: TextStyle(
            color: Colors.grey[600],
            fontSize: 11,
          ),
        ),
      ],
    );
  }

  String _formatDate(DateTime date) {
    return '${date.day}/${date.month}/${date.year} ${date.hour}:${date.minute.toString().padLeft(2, '0')}';
  }
}

