import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:flutter_analyzer/providers/flutter_shield_provider.dart';
import 'package:flutter_analyzer/models/qa_automation.dart';

class QaAutomationScreen extends StatefulWidget {
  const QaAutomationScreen({super.key});

  @override
  State<QaAutomationScreen> createState() => _QaAutomationScreenState();
}

class _QaAutomationScreenState extends State<QaAutomationScreen>
    with SingleTickerProviderStateMixin {
  late TabController _tabController;

  @override
  void initState() {
    super.initState();
    _tabController = TabController(length: 3, vsync: this);
    WidgetsBinding.instance.addPostFrameCallback((_) {
      context.read<FlutterShieldProvider>().loadScreenshotEvents();
      context.read<FlutterShieldProvider>().loadMockRules();
      context.read<FlutterShieldProvider>().loadNetworkRules();
    });
  }

  @override
  void dispose() {
    _tabController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFFF8FAFC),
      appBar: AppBar(
        elevation: 0,
        title: const Text(
          'QA Automation',
          style: TextStyle(fontWeight: FontWeight.w600),
        ),
        bottom: TabBar(
          controller: _tabController,
          tabs: const [
            Tab(text: 'Screenshots'),
            Tab(text: 'Mock Rules'),
            Tab(text: 'Network Rules'),
          ],
        ),
      ),
      body: TabBarView(
        controller: _tabController,
        children: [
          _buildScreenshotsTab(),
          _buildMockRulesTab(),
          _buildNetworkRulesTab(),
        ],
      ),
    );
  }

  Widget _buildScreenshotsTab() {
    return Consumer<FlutterShieldProvider>(
      builder: (context, provider, _) {
        if (provider.screenshotEvents.isEmpty) {
          return Center(
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                Icon(Icons.camera_alt, size: 64, color: Colors.grey[400]),
                const SizedBox(height: 16),
                Text(
                  'No screenshots captured yet',
                  style: TextStyle(color: Colors.grey[600]),
                ),
              ],
            ),
          );
        }

        return ListView.builder(
          padding: const EdgeInsets.all(16),
          itemCount: provider.screenshotEvents.length,
          itemBuilder: (context, index) {
            final event = provider.screenshotEvents[index];
            return _buildScreenshotCard(context, event);
          },
        );
      },
    );
  }

  Widget _buildScreenshotCard(BuildContext context, ScreenshotEvent event) {
    return Card(
      margin: const EdgeInsets.only(bottom: 12),
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Icon(
                  _getTriggerIcon(event.trigger),
                  color: _getTriggerColor(event.trigger),
                ),
                const SizedBox(width: 8),
                Expanded(
                  child: Text(
                    event.trigger.replaceAll('_', ' ').toUpperCase(),
                    style: const TextStyle(
                      fontSize: 16,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                ),
                Text(
                  _formatTime(event.timestamp),
                  style: TextStyle(
                    color: Colors.grey[600],
                    fontSize: 12,
                  ),
                ),
              ],
            ),
            if (event.errorMessage != null) ...[
              const SizedBox(height: 8),
              Text(
                event.errorMessage!,
                style: TextStyle(
                  color: Colors.red[700],
                  fontSize: 14,
                ),
              ),
            ],
            if (event.context != null) ...[
              const SizedBox(height: 8),
              Text(
                'Context: ${event.context}',
                style: TextStyle(
                  color: Colors.grey[600],
                  fontSize: 12,
                ),
              ),
            ],
          ],
        ),
      ),
    );
  }

  Widget _buildMockRulesTab() {
    return Consumer<FlutterShieldProvider>(
      builder: (context, provider, _) {
        return Column(
          children: [
            Padding(
              padding: const EdgeInsets.all(16),
              child: ElevatedButton.icon(
                onPressed: () => _showAddMockRuleDialog(context),
                icon: const Icon(Icons.add),
                label: const Text('Add Mock Rule'),
              ),
            ),
            Expanded(
              child: provider.mockRules.isEmpty
                  ? Center(
                      child: Column(
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: [
                          Icon(Icons.rule, size: 64, color: Colors.grey[400]),
                          const SizedBox(height: 16),
                          Text(
                            'No mock rules configured',
                            style: TextStyle(color: Colors.grey[600]),
                          ),
                        ],
                      ),
                    )
                  : ListView.builder(
                      padding: const EdgeInsets.all(16),
                      itemCount: provider.mockRules.length,
                      itemBuilder: (context, index) {
                        final rule = provider.mockRules[index];
                        return _buildMockRuleCard(context, rule);
                      },
                    ),
            ),
          ],
        );
      },
    );
  }

  Widget _buildMockRuleCard(BuildContext context, MockRule rule) {
    return Card(
      margin: const EdgeInsets.only(bottom: 12),
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Expanded(
                  child: Text(
                    rule.name,
                    style: const TextStyle(
                      fontSize: 16,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                ),
                Switch(
                  value: rule.isEnabled,
                  onChanged: (value) {
                  },
                ),
              ],
            ),
            const SizedBox(height: 8),
            Text(
              '${rule.method} ${rule.pattern}',
              style: TextStyle(
                color: Colors.grey[600],
                fontSize: 14,
              ),
            ),
            if (rule.statusCode != null)
              Text(
                'Status: ${rule.statusCode}',
                style: TextStyle(
                  color: Colors.grey[600],
                  fontSize: 12,
                ),
              ),
          ],
        ),
      ),
    );
  }

  Widget _buildNetworkRulesTab() {
    return Consumer<FlutterShieldProvider>(
      builder: (context, provider, _) {
        return Column(
          children: [
            Padding(
              padding: const EdgeInsets.all(16),
              child: ElevatedButton.icon(
                onPressed: () => _showAddNetworkRuleDialog(context),
                icon: const Icon(Icons.add),
                label: const Text('Add Network Rule'),
              ),
            ),
            Expanded(
              child: provider.networkRules.isEmpty
                  ? Center(
                      child: Column(
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: [
                          Icon(Icons.rule, size: 64, color: Colors.grey[400]),
                          const SizedBox(height: 16),
                          Text(
                            'No network rules configured',
                            style: TextStyle(color: Colors.grey[600]),
                          ),
                        ],
                      ),
                    )
                  : ListView.builder(
                      padding: const EdgeInsets.all(16),
                      itemCount: provider.networkRules.length,
                      itemBuilder: (context, index) {
                        final rule = provider.networkRules[index];
                        return _buildNetworkRuleCard(context, rule);
                      },
                    ),
            ),
          ],
        );
      },
    );
  }

  Widget _buildNetworkRuleCard(BuildContext context, NetworkRule rule) {
    return Card(
      margin: const EdgeInsets.only(bottom: 12),
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Expanded(
                  child: Text(
                    rule.name,
                    style: const TextStyle(
                      fontSize: 16,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                ),
                Switch(
                  value: rule.isEnabled,
                  onChanged: (value) {
                  },
                ),
              ],
            ),
            const SizedBox(height: 8),
            Text(
              'Type: ${rule.type}',
              style: TextStyle(
                color: Colors.grey[600],
                fontSize: 14,
              ),
            ),
            Text(
              'Condition: ${rule.condition}',
              style: TextStyle(
                color: Colors.grey[600],
                fontSize: 12,
              ),
            ),
          ],
        ),
      ),
    );
  }

  IconData _getTriggerIcon(String trigger) {
    switch (trigger) {
      case 'api_error':
        return Icons.error;
      case 'slow_api':
        return Icons.speed;
      default:
        return Icons.camera_alt;
    }
  }

  Color _getTriggerColor(String trigger) {
    switch (trigger) {
      case 'api_error':
        return Colors.red;
      case 'slow_api':
        return Colors.orange;
      default:
        return Colors.blue;
    }
  }

  String _formatTime(DateTime date) {
    return '${date.hour.toString().padLeft(2, '0')}:${date.minute.toString().padLeft(2, '0')}:${date.second.toString().padLeft(2, '0')}';
  }

  void _showAddMockRuleDialog(BuildContext context) {
    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Add Mock Rule'),
        content: const Text('Mock rule configuration coming soon...'),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: const Text('Close'),
          ),
        ],
      ),
    );
  }

  void _showAddNetworkRuleDialog(BuildContext context) {
    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Add Network Rule'),
        content: const Text('Network rule configuration coming soon...'),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: const Text('Close'),
          ),
        ],
      ),
    );
  }
}

