import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:flutter_analyzer/providers/app_provider.dart';
import 'package:flutter_analyzer/models/recommendation.dart';

class AnalysisResultScreen extends StatelessWidget {
  const AnalysisResultScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Analysis Results'),
      ),
      body: Consumer<AppProvider>(
        builder: (context, provider, _) {
          final analysis = provider.currentAnalysis;
          if (analysis == null) {
            return const Center(child: Text('No analysis available'));
          }

          return SingleChildScrollView(
            padding: const EdgeInsets.all(16),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                _buildAppInfoCard(analysis),
                const SizedBox(height: 16),
                _buildSizeInfoCard(analysis),
                const SizedBox(height: 16),
                _buildPluginsCard(analysis),
                const SizedBox(height: 16),
                _buildRecommendationsCard(analysis),
              ],
            ),
          );
        },
      ),
    );
  }

  Widget _buildAppInfoCard(dynamic analysis) {
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Text(
              'App Information',
              style: TextStyle(fontSize: 20, fontWeight: FontWeight.bold),
            ),
            const SizedBox(height: 12),
            _buildInfoRow('Name', analysis.apkInfo.appName),
            _buildInfoRow('Package', analysis.apkInfo.packageName),
            _buildInfoRow('Version', analysis.apkInfo.version),
            _buildInfoRow('Analyzed', _formatDate(analysis.analyzedAt)),
          ],
        ),
      ),
    );
  }

  Widget _buildSizeInfoCard(dynamic analysis) {
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Text(
              'Size Breakdown',
              style: TextStyle(fontSize: 20, fontWeight: FontWeight.bold),
            ),
            const SizedBox(height: 12),
            _buildSizeRow('Total Size', analysis.totalSize),
            _buildSizeRow('Assets', analysis.assetsSize),
            _buildSizeRow('Binaries', analysis.binariesSize),
            _buildSizeRow('Assets Count', analysis.assets.length, isCount: true),
            _buildSizeRow('Binaries Count', analysis.binaries.length, isCount: true),
          ],
        ),
      ),
    );
  }

  Widget _buildPluginsCard(dynamic analysis) {
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              'Plugins (${analysis.plugins.length})',
              style: const TextStyle(fontSize: 20, fontWeight: FontWeight.bold),
            ),
            const SizedBox(height: 12),
            if (analysis.plugins.isEmpty)
              const Text('No plugins detected')
            else
              ...analysis.plugins.map((plugin) => Padding(
                    padding: const EdgeInsets.symmetric(vertical: 4),
                    child: Row(
                      children: [
                        Icon(
                          plugin.isPerformanceCritical == true
                              ? Icons.warning
                              : Icons.check_circle,
                          color: plugin.isPerformanceCritical == true
                              ? Colors.orange
                              : Colors.green,
                          size: 16,
                        ),
                        const SizedBox(width: 8),
                        Expanded(child: Text(plugin.name)),
                        if (plugin.version != null)
                          Text(
                            plugin.version!,
                            style: TextStyle(
                              color: Colors.grey[600],
                              fontSize: 12,
                            ),
                          ),
                      ],
                    ),
                  )),
          ],
        ),
      ),
    );
  }

  Widget _buildRecommendationsCard(dynamic analysis) {
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                const Text(
                  'Recommendations',
                  style: TextStyle(fontSize: 20, fontWeight: FontWeight.bold),
                ),
                const SizedBox(width: 8),
                Chip(
                  label: Text('${analysis.recommendations.length}'),
                  backgroundColor: Colors.blue[100],
                ),
              ],
            ),
            const SizedBox(height: 12),
            if (analysis.recommendations.isEmpty)
              const Text('No recommendations')
            else
              ...analysis.recommendations.map((rec) => _buildRecommendationTile(rec)),
          ],
        ),
      ),
    );
  }

  Widget _buildRecommendationTile(Recommendation rec) {
    Color severityColor;
    IconData severityIcon;
    switch (rec.severity) {
      case RecommendationSeverity.critical:
        severityColor = Colors.red;
        severityIcon = Icons.error;
        break;
      case RecommendationSeverity.high:
        severityColor = Colors.orange;
        severityIcon = Icons.warning;
        break;
      case RecommendationSeverity.medium:
        severityColor = Colors.amber;
        severityIcon = Icons.info;
        break;
      case RecommendationSeverity.low:
        severityColor = Colors.blue;
        severityIcon = Icons.info_outline;
        break;
    }

    return ExpansionTile(
      leading: Icon(severityIcon, color: severityColor),
      title: Text(rec.title),
      subtitle: Text(rec.description),
      children: [
        if (rec.fixSuggestion != null)
          Padding(
            padding: const EdgeInsets.all(16),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Text(
                  'Fix Suggestion:',
                  style: TextStyle(fontWeight: FontWeight.bold),
                ),
                const SizedBox(height: 8),
                Text(rec.fixSuggestion!),
                if (rec.codeExample != null) ...[
                  const SizedBox(height: 16),
                  const Text(
                    'Code Example:',
                    style: TextStyle(fontWeight: FontWeight.bold),
                  ),
                  const SizedBox(height: 8),
                  Container(
                    padding: const EdgeInsets.all(12),
                    decoration: BoxDecoration(
                      color: Colors.grey[100],
                      borderRadius: BorderRadius.circular(8),
                    ),
                    child: Text(
                      rec.codeExample!,
                      style: const TextStyle(
                        fontFamily: 'monospace',
                        fontSize: 12,
                      ),
                    ),
                  ),
                ],
              ],
            ),
          ),
      ],
    );
  }

  Widget _buildInfoRow(String label, String value) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 4),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          SizedBox(
            width: 100,
            child: Text(
              '$label:',
              style: TextStyle(
                fontWeight: FontWeight.w500,
                color: Colors.grey[700],
              ),
            ),
          ),
          Expanded(child: Text(value)),
        ],
      ),
    );
  }

  Widget _buildSizeRow(String label, int bytes, {bool isCount = false}) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 4),
      child: Row(
        children: [
          SizedBox(
            width: 120,
            child: Text(
              '$label:',
              style: TextStyle(
                fontWeight: FontWeight.w500,
                color: Colors.grey[700],
              ),
            ),
          ),
          Text(isCount ? bytes.toString() : _formatBytes(bytes)),
        ],
      ),
    );
  }

  String _formatBytes(int bytes) {
    if (bytes < 1024) return '$bytes B';
    if (bytes < 1024 * 1024) return '${(bytes / 1024).toStringAsFixed(2)} KB';
    return '${(bytes / (1024 * 1024)).toStringAsFixed(2)} MB';
  }

  String _formatDate(DateTime date) {
    return '${date.day}/${date.month}/${date.year} ${date.hour}:${date.minute.toString().padLeft(2, '0')}';
  }
}

