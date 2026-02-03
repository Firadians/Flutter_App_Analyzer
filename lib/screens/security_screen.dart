import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:flutter_analyzer/providers/flutter_shield_provider.dart';
import 'package:flutter_analyzer/providers/app_provider.dart';

class SecurityScreen extends StatelessWidget {
  const SecurityScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFFF8FAFC),
      appBar: AppBar(
        elevation: 0,
        title: const Text(
          'Security Analyzer',
          style: TextStyle(fontWeight: FontWeight.w600),
        ),
      ),
      body: Consumer2<FlutterShieldProvider, AppProvider>(
        builder: (context, shieldProvider, appProvider, _) {
          final networkSecurityIssues = shieldProvider.networkRequests
              .where((r) => r.securityRisk != null)
              .toList();
          
          final apkSecurityRisks = appProvider.currentAnalysis?.securityRisks ?? [];
          
          final allSecurityIssues = <_SecurityIssue>[];
          
          for (final request in networkSecurityIssues) {
            allSecurityIssues.add(_SecurityIssue(
              type: request.securityRisk!.type,
              severity: request.securityRisk!.severity,
              description: request.securityRisk!.description,
              recommendation: request.securityRisk!.recommendation,
              source: 'Network Request',
              url: request.url,
            ));
          }
          
          for (final risk in apkSecurityRisks) {
            allSecurityIssues.add(_SecurityIssue(
              type: risk.type,
              severity: risk.severity,
              description: risk.description,
              recommendation: risk.recommendation,
              source: 'APK Analysis',
              url: null,
            ));
          }

          if (allSecurityIssues.isEmpty) {
            return ListView(
              padding: const EdgeInsets.all(16),
              children: [
                _buildSecurityOverviewCard(context, appProvider.currentAnalysis != null),
                const SizedBox(height: 16),
                _buildSecurityChecksCard(context),
                const SizedBox(height: 16),
                if (appProvider.currentAnalysis == null)
                  _buildNoAnalysisCard(context)
                else
                  _buildAllClearCard(context),
              ],
            );
          }

          final critical = allSecurityIssues
              .where((issue) => issue.severity == 'critical')
              .toList();
          final high = allSecurityIssues
              .where((issue) => issue.severity == 'high')
              .toList();
          final medium = allSecurityIssues
              .where((issue) => issue.severity == 'medium')
              .toList();

          return ListView(
            padding: const EdgeInsets.all(16),
            children: [
              _buildSummaryCard(context, critical, high, medium),
              const SizedBox(height: 16),
              if (critical.isNotEmpty) ...[
                _buildSectionHeader('Critical Issues', Colors.red),
                ...critical.map((issue) => _buildSecurityIssueCard(context, issue)),
              ],
              if (high.isNotEmpty) ...[
                _buildSectionHeader('High Severity', Colors.orange),
                ...high.map((issue) => _buildSecurityIssueCard(context, issue)),
              ],
              if (medium.isNotEmpty) ...[
                _buildSectionHeader('Medium Severity', Colors.amber),
                ...medium.map((issue) => _buildSecurityIssueCard(context, issue)),
              ],
            ],
          );
        },
      ),
    );
  }

  Widget _buildSummaryCard(
    BuildContext context,
    List<_SecurityIssue> critical,
    List<_SecurityIssue> high,
    List<_SecurityIssue> medium,
  ) {
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(20),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Text(
              'Security Summary',
              style: TextStyle(
                fontSize: 20,
                fontWeight: FontWeight.bold,
              ),
            ),
            const SizedBox(height: 16),
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceAround,
              children: [
                _buildStatItem('Critical', critical.length, Colors.red),
                _buildStatItem('High', high.length, Colors.orange),
                _buildStatItem('Medium', medium.length, Colors.amber),
              ],
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildStatItem(String label, int count, Color color) {
    return Column(
      children: [
        Text(
          count.toString(),
          style: TextStyle(
            fontSize: 32,
            fontWeight: FontWeight.bold,
            color: color,
          ),
        ),
        const SizedBox(height: 4),
        Text(
          label,
          style: TextStyle(
            color: Colors.grey[600],
            fontSize: 14,
          ),
        ),
      ],
    );
  }

  Widget _buildSectionHeader(String title, Color color) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 8),
      child: Text(
        title,
        style: TextStyle(
          fontSize: 18,
          fontWeight: FontWeight.bold,
          color: color,
        ),
      ),
    );
  }

  Widget _buildSecurityIssueCard(BuildContext context, _SecurityIssue issue) {
    return Card(
      margin: const EdgeInsets.only(bottom: 12),
      child: InkWell(
        onTap: () => _showRiskDetails(context, issue),
        child: Padding(
          padding: const EdgeInsets.all(16),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 8,
                      vertical: 4,
                    ),
                    decoration: BoxDecoration(
                      color: _getSeverityColor(issue.severity).withOpacity(0.1),
                      borderRadius: BorderRadius.circular(4),
                    ),
                    child: Text(
                      issue.severity.toUpperCase(),
                      style: TextStyle(
                        color: _getSeverityColor(issue.severity),
                        fontSize: 12,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                  ),
                  const SizedBox(width: 8),
                  Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 6,
                      vertical: 2,
                    ),
                    decoration: BoxDecoration(
                      color: Colors.blue.withOpacity(0.1),
                      borderRadius: BorderRadius.circular(4),
                    ),
                    child: Text(
                      issue.source,
                      style: TextStyle(
                        color: Colors.blue[700],
                        fontSize: 10,
                        fontWeight: FontWeight.w500,
                      ),
                    ),
                  ),
                  const Spacer(),
                  Icon(
                    Icons.arrow_forward_ios_rounded,
                    size: 16,
                    color: Colors.grey[400],
                  ),
                ],
              ),
              const SizedBox(height: 12),
              Text(
                issue.type.replaceAll('_', ' ').toUpperCase(),
                style: const TextStyle(
                  fontSize: 16,
                  fontWeight: FontWeight.bold,
                ),
              ),
              const SizedBox(height: 8),
              Text(
                issue.description,
                style: TextStyle(
                  color: Colors.grey[700],
                  fontSize: 14,
                ),
              ),
              if (issue.url != null) ...[
                const SizedBox(height: 8),
                Text(
                  issue.url!,
                  style: TextStyle(
                    color: Colors.grey[500],
                    fontSize: 12,
                  ),
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                ),
              ],
            ],
          ),
        ),
      ),
    );
  }

  Color _getSeverityColor(String severity) {
    switch (severity.toLowerCase()) {
      case 'critical':
        return Colors.red;
      case 'high':
        return Colors.orange;
      case 'medium':
        return Colors.amber;
      default:
        return Colors.grey;
    }
  }

  void _showRiskDetails(
    BuildContext context,
    _SecurityIssue issue,
  ) {
    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (context) => Container(
        decoration: BoxDecoration(
          color: Theme.of(context).colorScheme.surface,
          borderRadius: const BorderRadius.vertical(top: Radius.circular(24)),
        ),
        child: Padding(
          padding: const EdgeInsets.all(24),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Text(
                    issue.type.replaceAll('_', ' ').toUpperCase(),
                    style: const TextStyle(
                      fontSize: 20,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                  IconButton(
                    icon: const Icon(Icons.close),
                    onPressed: () => Navigator.pop(context),
                  ),
                ],
              ),
              const SizedBox(height: 16),
              Row(
                children: [
                  Container(
                    padding: const EdgeInsets.all(12),
                    decoration: BoxDecoration(
                      color: _getSeverityColor(issue.severity).withOpacity(0.1),
                      borderRadius: BorderRadius.circular(8),
                    ),
                    child: Text(
                      'Severity: ${issue.severity.toUpperCase()}',
                      style: TextStyle(
                        color: _getSeverityColor(issue.severity),
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                  ),
                  const SizedBox(width: 8),
                  Container(
                    padding: const EdgeInsets.all(12),
                    decoration: BoxDecoration(
                      color: Colors.blue.withOpacity(0.1),
                      borderRadius: BorderRadius.circular(8),
                    ),
                    child: Text(
                      'Source: ${issue.source}',
                      style: TextStyle(
                        color: Colors.blue[700],
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 16),
              Text(
                issue.description,
                style: const TextStyle(fontSize: 16),
              ),
              if (issue.recommendation != null) ...[
                const SizedBox(height: 16),
                Container(
                  padding: const EdgeInsets.all(12),
                  decoration: BoxDecoration(
                    color: Colors.blue[50],
                    borderRadius: BorderRadius.circular(8),
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      const Text(
                        'Recommendation:',
                        style: TextStyle(
                          fontWeight: FontWeight.bold,
                          fontSize: 14,
                        ),
                      ),
                      const SizedBox(height: 8),
                      Text(issue.recommendation!),
                    ],
                  ),
                ),
              ],
              if (issue.url != null) ...[
                const SizedBox(height: 16),
                Text(
                  'URL: ${issue.url}',
                  style: TextStyle(
                    color: Colors.grey[600],
                    fontSize: 12,
                  ),
                ),
              ],
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildSecurityOverviewCard(BuildContext context, bool hasAnalysis) {
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(20),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Icon(Icons.security, color: Colors.blue[700], size: 28),
                const SizedBox(width: 12),
                const Text(
                  'Security Analyzer',
                  style: TextStyle(
                    fontSize: 20,
                    fontWeight: FontWeight.bold,
                  ),
                ),
              ],
            ),
            const SizedBox(height: 16),
            Text(
              'The Security Analyzer performs comprehensive security checks on:',
              style: TextStyle(
                color: Colors.grey[700],
                fontSize: 14,
              ),
            ),
            const SizedBox(height: 12),
            _buildCheckItem('✓ APK Files', 'Scans installed Flutter apps for security vulnerabilities'),
            _buildCheckItem('✓ Network Traffic', 'Monitors API calls for security risks'),
            _buildCheckItem('✓ AndroidManifest.xml', 'Checks app configuration and permissions'),
            _buildCheckItem('✓ Hardcoded Secrets', 'Detects API keys, passwords, and tokens in code'),
            _buildCheckItem('✓ Dependencies', 'Analyzes pubspec.yaml for security concerns'),
            if (!hasAnalysis) ...[
              const SizedBox(height: 16),
              Container(
                padding: const EdgeInsets.all(12),
                decoration: BoxDecoration(
                  color: Colors.orange[50],
                  borderRadius: BorderRadius.circular(8),
                ),
                child: Row(
                  children: [
                    Icon(Icons.info, color: Colors.orange[700], size: 20),
                    const SizedBox(width: 8),
                    Expanded(
                      child: Text(
                        'To see APK security analysis, scan and analyze a Flutter app first.',
                        style: TextStyle(
                          color: Colors.orange[900],
                          fontSize: 12,
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ],
        ),
      ),
    );
  }

  Widget _buildCheckItem(String title, String description) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 8),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            title,
            style: const TextStyle(
              fontWeight: FontWeight.w600,
              fontSize: 14,
            ),
          ),
          const SizedBox(width: 8),
          Expanded(
            child: Text(
              description,
              style: TextStyle(
                color: Colors.grey[600],
                fontSize: 12,
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildSecurityChecksCard(BuildContext context) {
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(20),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Text(
              'Security Checks Performed',
              style: TextStyle(
                fontSize: 18,
                fontWeight: FontWeight.bold,
              ),
            ),
            const SizedBox(height: 16),
            _buildSecurityCheckCategory(
              'APK Analysis',
              [
                'Debug mode in release builds',
                'Cleartext (HTTP) traffic allowed',
                'Backup enabled (data exposure risk)',
                'Dangerous permissions requested',
                'Missing network security config',
                'Hardcoded secrets in assets',
                'Vulnerable dependencies',
                'Native library security',
              ],
            ),
            const SizedBox(height: 16),
            _buildSecurityCheckCategory(
              'Network Monitoring',
              [
                'Unencrypted HTTP connections',
                'API keys in URLs or headers',
                'Weak authentication tokens',
                'Sensitive data in requests/responses',
                'Missing HSTS header',
                'Permissive CORS policies',
              ],
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildSecurityCheckCategory(String title, List<String> checks) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          title,
          style: TextStyle(
            fontSize: 16,
            fontWeight: FontWeight.w600,
            color: Colors.blue[700],
          ),
        ),
        const SizedBox(height: 8),
        ...checks.map((check) => Padding(
              padding: const EdgeInsets.only(left: 16, bottom: 4),
              child: Row(
                children: [
                  Icon(Icons.check_circle_outline, size: 16, color: Colors.green[600]),
                  const SizedBox(width: 8),
                  Expanded(
                    child: Text(
                      check,
                      style: TextStyle(
                        fontSize: 13,
                        color: Colors.grey[700],
                      ),
                    ),
                  ),
                ],
              ),
            )),
      ],
    );
  }

  Widget _buildNoAnalysisCard(BuildContext context) {
    return Card(
      color: Colors.blue[50],
      child: Padding(
        padding: const EdgeInsets.all(20),
        child: Column(
          children: [
            Icon(Icons.scanner, size: 48, color: Colors.blue[700]),
            const SizedBox(height: 16),
            const Text(
              'No APK Analysis Yet',
              style: TextStyle(
                fontSize: 18,
                fontWeight: FontWeight.bold,
              ),
            ),
            const SizedBox(height: 8),
            Text(
              'To perform security analysis on a Flutter app:',
              style: TextStyle(
                color: Colors.grey[700],
                fontSize: 14,
              ),
              textAlign: TextAlign.center,
            ),
            const SizedBox(height: 16),
            _buildStepItem('1', 'Go to "Scan APKs" and find Flutter apps'),
            _buildStepItem('2', 'Select an app and tap to analyze it'),
            _buildStepItem('3', 'Security issues will appear here'),
            const SizedBox(height: 16),
            ElevatedButton.icon(
              onPressed: () {
                Navigator.pop(context);
              },
              icon: const Icon(Icons.scanner),
              label: const Text('Go to Scan APKs'),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildAllClearCard(BuildContext context) {
    return Card(
      color: Colors.green[50],
      child: Padding(
        padding: const EdgeInsets.all(20),
        child: Column(
          children: [
            Icon(Icons.check_circle, size: 64, color: Colors.green[600]),
            const SizedBox(height: 16),
            const Text(
              'No Security Issues Detected',
              style: TextStyle(
                fontSize: 18,
                fontWeight: FontWeight.bold,
                color: Colors.green,
              ),
            ),
            const SizedBox(height: 8),
            Text(
              'The analyzed app passed all security checks.',
              style: TextStyle(
                color: Colors.grey[700],
                fontSize: 14,
              ),
              textAlign: TextAlign.center,
            ),
            const SizedBox(height: 16),
            Container(
              padding: const EdgeInsets.all(12),
              decoration: BoxDecoration(
                color: Colors.white,
                borderRadius: BorderRadius.circular(8),
              ),
              child: Column(
                children: [
                  Text(
                    'Note:',
                    style: TextStyle(
                      fontWeight: FontWeight.bold,
                      color: Colors.grey[800],
                    ),
                  ),
                  const SizedBox(height: 4),
                  Text(
                    'Network monitoring requires VPN to be enabled. Enable network monitoring to check API security.',
                    style: TextStyle(
                      fontSize: 12,
                      color: Colors.grey[600],
                    ),
                    textAlign: TextAlign.center,
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildStepItem(String number, String text) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 8),
      child: Row(
        children: [
          Container(
            width: 24,
            height: 24,
            decoration: BoxDecoration(
              color: Colors.blue[700],
              shape: BoxShape.circle,
            ),
            child: Center(
              child: Text(
                number,
                style: const TextStyle(
                  color: Colors.white,
                  fontSize: 12,
                  fontWeight: FontWeight.bold,
                ),
              ),
            ),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Text(
              text,
              style: TextStyle(
                fontSize: 14,
                color: Colors.grey[700],
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _SecurityIssue {
  final String type;
  final String severity;
  final String description;
  final String? recommendation;
  final String source;
  final String? url;

  _SecurityIssue({
    required this.type,
    required this.severity,
    required this.description,
    this.recommendation,
    required this.source,
    this.url,
  });
}

