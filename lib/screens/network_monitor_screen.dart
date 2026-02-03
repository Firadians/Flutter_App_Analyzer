import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:flutter_analyzer/providers/flutter_shield_provider.dart';
import 'package:flutter_analyzer/providers/app_provider.dart';
import 'package:flutter_analyzer/models/network_request.dart';
import 'package:flutter_analyzer/models/apk_info.dart';
import 'package:flutter_analyzer/screens/app_selection_screen.dart';

class NetworkMonitorScreen extends StatefulWidget {
  const NetworkMonitorScreen({super.key});

  @override
  State<NetworkMonitorScreen> createState() => _NetworkMonitorScreenState();
}

class _NetworkMonitorScreenState extends State<NetworkMonitorScreen> {
  final TextEditingController _searchController = TextEditingController();
  String _searchQuery = '';

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      context.read<FlutterShieldProvider>().loadNetworkHistory();
    });
    _searchController.addListener(() {
      setState(() {
        _searchQuery = _searchController.text.toLowerCase();
      });
    });
  }

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFFF8FAFC),
      appBar: AppBar(
        elevation: 0,
        title: const Text(
          'Network Monitor',
          style: TextStyle(fontWeight: FontWeight.w600),
        ),
        actions: [
          Consumer2<FlutterShieldProvider, AppProvider>(
            builder: (context, shieldProvider, appProvider, _) {
              return Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  // App Selection Button - Always visible
                  IconButton(
                    icon: FutureBuilder<ApkInfo?>(
                      future: shieldProvider.monitoredPackageName != null
                          ? appProvider.getAppInfo(shieldProvider.monitoredPackageName!)
                          : Future.value(null),
                      builder: (context, snapshot) {
                        if (snapshot.connectionState == ConnectionState.waiting) {
                          return const SizedBox(
                            width: 24,
                            height: 24,
                            child: CircularProgressIndicator(strokeWidth: 2),
                          );
                        }
                        final app = snapshot.data;
                        if (app?.iconBytes != null) {
                          return CircleAvatar(
                            backgroundImage: MemoryImage(app!.iconBytes!),
                            radius: 12,
                          );
                        }
                        return CircleAvatar(
                          backgroundColor: shieldProvider.monitoredPackageName != null
                              ? Colors.blue
                              : Colors.grey,
                          radius: 12,
                          child: Icon(
                            Icons.apps,
                            size: 16,
                            color: Colors.white,
                          ),
                        );
                      },
                    ),
                    tooltip: shieldProvider.monitoredPackageName != null
                        ? 'Switch App (Currently: ${shieldProvider.monitoredPackageName!.split('.').last})'
                        : 'Select App to Monitor',
                    onPressed: () async {
                      final packageName = await Navigator.push<String>(
                        context,
                        MaterialPageRoute(
                          builder: (_) => const AppSelectionScreen(),
                        ),
                      );
                      if (packageName != null && mounted) {
                        if (shieldProvider.isNetworkMonitoring) {
                          // Switch to different app while monitoring is on
                          shieldProvider.switchMonitoredApp(packageName);
                        } else {
                          // Start monitoring with selected app
                          shieldProvider.startNetworkMonitoring(packageName: packageName);
                        }
                      }
                    },
                  ),
                  // Monitoring Switch
                  Switch(
                    value: shieldProvider.isNetworkMonitoring,
                    onChanged: (value) async {
                      if (value) {
                        // If no app selected, show selection screen
                        if (shieldProvider.monitoredPackageName == null) {
                          final packageName = await Navigator.push<String>(
                            context,
                            MaterialPageRoute(
                              builder: (_) => const AppSelectionScreen(),
                            ),
                          );
                          if (packageName != null && mounted) {
                            shieldProvider.startNetworkMonitoring(packageName: packageName);
                          }
                        } else {
                          // Use already selected app
                          shieldProvider.startNetworkMonitoring(
                            packageName: shieldProvider.monitoredPackageName,
                          );
                        }
                      } else {
                        shieldProvider.stopNetworkMonitoring();
                      }
                    },
                  ),
                ],
              );
            },
          ),
        ],
      ),
      body: Consumer2<FlutterShieldProvider, AppProvider>(
        builder: (context, shieldProvider, appProvider, _) {
          // Filter requests by currently monitored app if monitoring is active
          // When monitoring is OFF, show all requests
          // When monitoring is ON, only show requests from the selected app
          var filteredRequests = shieldProvider.isNetworkMonitoring &&
                  shieldProvider.monitoredPackageName != null
              ? shieldProvider.networkRequests
                  .where((req) => req.packageName == shieldProvider.monitoredPackageName)
                  .toList()
              : shieldProvider.networkRequests;
          
          // Apply search filter if search query is not empty
          if (_searchQuery.isNotEmpty) {
            filteredRequests = filteredRequests
                .where((req) {
                  final appName = req.appName?.toLowerCase() ?? '';
                  final packageName = req.packageName?.toLowerCase() ?? '';
                  final url = req.url.toLowerCase();
                  return appName.contains(_searchQuery) ||
                      packageName.contains(_searchQuery) ||
                      url.contains(_searchQuery);
                })
                .toList();
          }

          if (filteredRequests.isEmpty) {
            return Column(
              children: [
                // Search bar (always show, even when empty)
                Container(
                  padding: const EdgeInsets.all(12),
                  color: Colors.white,
                  child: TextField(
                    controller: _searchController,
                    decoration: InputDecoration(
                      hintText: 'Search by app name, package, or URL...',
                      prefixIcon: const Icon(Icons.search),
                      suffixIcon: _searchQuery.isNotEmpty
                          ? IconButton(
                              icon: const Icon(Icons.clear),
                              onPressed: () {
                                _searchController.clear();
                              },
                            )
                          : null,
                      border: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(12),
                        borderSide: BorderSide(color: Colors.grey[300]!),
                      ),
                      enabledBorder: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(12),
                        borderSide: BorderSide(color: Colors.grey[300]!),
                      ),
                      focusedBorder: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(12),
                        borderSide: const BorderSide(color: Colors.blue, width: 2),
                      ),
                      filled: true,
                      fillColor: Colors.grey[50],
                      contentPadding: const EdgeInsets.symmetric(
                        horizontal: 16,
                        vertical: 12,
                      ),
                    ),
                  ),
                ),
                // Empty state
                Expanded(
                  child: Center(
                    child: Column(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        Icon(
                          _searchQuery.isNotEmpty ? Icons.search_off : Icons.network_check,
                          size: 64,
                          color: Colors.grey[400],
                        ),
                        const SizedBox(height: 16),
                        Text(
                          _searchQuery.isNotEmpty
                              ? 'No requests found matching "$_searchQuery"'
                              : shieldProvider.isNetworkMonitoring
                                  ? shieldProvider.monitoredPackageName != null
                                      ? 'Monitoring: ${shieldProvider.monitoredPackageName!.split('.').last}\nWaiting for network requests...'
                                      : 'Waiting for network requests...'
                                  : 'Network monitoring is off',
                          style: TextStyle(color: Colors.grey[600]),
                          textAlign: TextAlign.center,
                        ),
                        if (shieldProvider.isNetworkMonitoring &&
                            shieldProvider.monitoredPackageName != null) ...[
                          const SizedBox(height: 16),
                          FutureBuilder<ApkInfo?>(
                            future: appProvider.getAppInfo(shieldProvider.monitoredPackageName!),
                            builder: (context, snapshot) {
                              if (snapshot.hasData && snapshot.data != null) {
                                final app = snapshot.data!;
                                return Card(
                                  color: Colors.blue[50],
                                  child: Padding(
                                    padding: const EdgeInsets.all(12),
                                    child: Row(
                                      mainAxisSize: MainAxisSize.min,
                                      children: [
                                        if (app.iconBytes != null)
                                          CircleAvatar(
                                            backgroundImage: MemoryImage(app.iconBytes!),
                                            radius: 16,
                                          )
                                        else
                                          CircleAvatar(
                                            backgroundColor: Colors.blue,
                                            radius: 16,
                                            child: Text(
                                              app.appName.isNotEmpty
                                                  ? app.appName[0].toUpperCase()
                                                  : '?',
                                              style: const TextStyle(color: Colors.white),
                                            ),
                                          ),
                                        const SizedBox(width: 12),
                                        Column(
                                          crossAxisAlignment: CrossAxisAlignment.start,
                                          mainAxisSize: MainAxisSize.min,
                                          children: [
                                            Text(
                                              app.appName,
                                              style: const TextStyle(
                                                fontWeight: FontWeight.bold,
                                                fontSize: 14,
                                              ),
                                            ),
                                            Text(
                                              'Tap app icon to switch',
                                              style: TextStyle(
                                                color: Colors.grey[600],
                                                fontSize: 12,
                                              ),
                                            ),
                                          ],
                                        ),
                                      ],
                                    ),
                                  ),
                                );
                              }
                              return const SizedBox.shrink();
                            },
                          ),
                        ],
                      ],
                    ),
                  ),
                ),
              ],
            );
          }

          return Column(
            children: [
              // Search bar
              Container(
                padding: const EdgeInsets.all(12),
                color: Colors.white,
                child: TextField(
                  controller: _searchController,
                  decoration: InputDecoration(
                    hintText: 'Search by app name, package, or URL...',
                    prefixIcon: const Icon(Icons.search),
                    suffixIcon: _searchQuery.isNotEmpty
                        ? IconButton(
                            icon: const Icon(Icons.clear),
                            onPressed: () {
                              _searchController.clear();
                            },
                          )
                        : null,
                    border: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(12),
                      borderSide: BorderSide(color: Colors.grey[300]!),
                    ),
                    enabledBorder: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(12),
                      borderSide: BorderSide(color: Colors.grey[300]!),
                    ),
                    focusedBorder: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(12),
                      borderSide: const BorderSide(color: Colors.blue, width: 2),
                    ),
                    filled: true,
                    fillColor: Colors.grey[50],
                    contentPadding: const EdgeInsets.symmetric(
                      horizontal: 16,
                      vertical: 12,
                    ),
                  ),
                ),
              ),
              // Show currently monitored app info
              if (shieldProvider.isNetworkMonitoring &&
                  shieldProvider.monitoredPackageName != null)
                Container(
                  width: double.infinity,
                  padding: const EdgeInsets.all(12),
                  color: Colors.blue[50],
                  child: FutureBuilder<ApkInfo?>(
                    future: appProvider.getAppInfo(shieldProvider.monitoredPackageName!),
                    builder: (context, snapshot) {
                      if (snapshot.hasData && snapshot.data != null) {
                        final app = snapshot.data!;
                        return Row(
                          children: [
                            if (app.iconBytes != null)
                              CircleAvatar(
                                backgroundImage: MemoryImage(app.iconBytes!),
                                radius: 20,
                              )
                            else
                              CircleAvatar(
                                backgroundColor: Colors.blue,
                                radius: 20,
                                child: Text(
                                  app.appName.isNotEmpty
                                      ? app.appName[0].toUpperCase()
                                      : '?',
                                  style: const TextStyle(color: Colors.white),
                                ),
                              ),
                            const SizedBox(width: 12),
                            Expanded(
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Text(
                                    'Monitoring: ${app.appName}',
                                    style: const TextStyle(
                                      fontWeight: FontWeight.bold,
                                      fontSize: 14,
                                    ),
                                  ),
                                  Text(
                                    '${filteredRequests.length} requests',
                                    style: TextStyle(
                                      color: Colors.grey[600],
                                      fontSize: 12,
                                    ),
                                  ),
                                ],
                              ),
                            ),
                            TextButton.icon(
                              onPressed: () async {
                                final packageName = await Navigator.push<String>(
                                  context,
                                  MaterialPageRoute(
                                    builder: (_) => const AppSelectionScreen(),
                                  ),
                                );
                                if (packageName != null && mounted) {
                                  shieldProvider.switchMonitoredApp(packageName);
                                }
                              },
                              icon: const Icon(Icons.swap_horiz, size: 16),
                              label: const Text('Switch'),
                              style: TextButton.styleFrom(
                                padding: const EdgeInsets.symmetric(
                                  horizontal: 12,
                                  vertical: 8,
                                ),
                              ),
                            ),
                          ],
                        );
                      }
                      return const SizedBox.shrink();
                    },
                  ),
                ),
              // Network requests list
              Expanded(
                child: ListView(
                  padding: const EdgeInsets.all(16),
                  children: filteredRequests.map((request) {
                    return _buildNetworkRequestItem(context, request);
                  }).toList(),
                ),
              ),
            ],
          );
        },
      ),
    );
  }

  Widget _buildNetworkRequestItem(BuildContext context, NetworkRequest request) {
    Color statusColor = Colors.grey;
    if (request.statusCode != null) {
      if (request.statusCode! >= 200 && request.statusCode! < 300) {
        statusColor = Colors.green;
      } else if (request.statusCode! >= 400 && request.statusCode! < 500) {
        statusColor = Colors.orange;
      } else if (request.statusCode! >= 500) {
        statusColor = Colors.red;
      }
    }

    return Material(
      color: Colors.white,
      child: InkWell(
        onTap: () => _showRequestDetails(context, request),
        child: Container(
          padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 16),
          child: Row(
            children: [
              Container(
                width: 40,
                height: 40,
                decoration: BoxDecoration(
                  color: _getMethodColor(request.method).withOpacity(0.1),
                  borderRadius: BorderRadius.circular(8),
                ),
                child: Center(
                  child: Text(
                    request.method,
                    style: TextStyle(
                      color: _getMethodColor(request.method),
                      fontWeight: FontWeight.bold,
                      fontSize: 12,
                    ),
                  ),
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      _getUrlDisplay(request.url),
                      style: const TextStyle(
                        fontSize: 16,
                        color: Color(0xFF1E293B),
                      ),
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                    ),
                    const SizedBox(height: 4),
                    Row(
                      children: [
                        if (request.statusCode != null)
                          Container(
                            padding: const EdgeInsets.symmetric(
                              horizontal: 8,
                              vertical: 2,
                            ),
                            decoration: BoxDecoration(
                              color: statusColor.withOpacity(0.1),
                              borderRadius: BorderRadius.circular(4),
                            ),
                            child: Text(
                              '${request.statusCode}',
                              style: TextStyle(
                                color: statusColor,
                                fontSize: 12,
                                fontWeight: FontWeight.bold,
                              ),
                            ),
                          ),
                        if (request.statusCode != null)
                          const SizedBox(width: 8),
                        Text(
                          '${request.duration}ms',
                          style: TextStyle(
                            fontSize: 12,
                            color: Colors.grey[600],
                          ),
                        ),
                        if (request.isMocked) ...[
                          const SizedBox(width: 8),
                          Container(
                            padding: const EdgeInsets.symmetric(
                              horizontal: 6,
                              vertical: 2,
                            ),
                            decoration: BoxDecoration(
                              color: Colors.purple.withOpacity(0.1),
                              borderRadius: BorderRadius.circular(4),
                            ),
                            child: Text(
                              'MOCK',
                              style: TextStyle(
                                color: Colors.purple,
                                fontSize: 10,
                                fontWeight: FontWeight.bold,
                              ),
                            ),
                          ),
                        ],
                      ],
                    ),
                  ],
                ),
              ),
              if (request.securityRisk != null)
                Icon(
                  Icons.warning,
                  color: _getSeverityColor(request.securityRisk!.severity),
                  size: 20,
                ),
              const SizedBox(width: 8),
              Icon(
                Icons.arrow_forward_ios_rounded,
                size: 16,
                color: Theme.of(context).colorScheme.primary,
              ),
            ],
          ),
        ),
      ),
    );
  }

  Color _getMethodColor(String method) {
    switch (method.toUpperCase()) {
      case 'GET':
        return Colors.blue;
      case 'POST':
        return Colors.green;
      case 'PUT':
        return Colors.orange;
      case 'DELETE':
        return Colors.red;
      case 'PATCH':
        return Colors.purple;
      default:
        return Colors.grey;
    }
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

  String _getUrlDisplay(String url) {
    try {
      final uri = Uri.parse(url);
      return '${uri.host}${uri.path}';
    } catch (e) {
      return url.length > 50 ? '${url.substring(0, 50)}...' : url;
    }
  }

  void _showRequestDetails(BuildContext context, NetworkRequest request) {
    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (context) => NetworkRequestDetailsSheet(request: request),
    );
  }
}

class NetworkRequestDetailsSheet extends StatelessWidget {
  final NetworkRequest request;

  const NetworkRequestDetailsSheet({super.key, required this.request});

  @override
  Widget build(BuildContext context) {
    return Container(
      decoration: BoxDecoration(
        color: Theme.of(context).colorScheme.surface,
        borderRadius: const BorderRadius.vertical(top: Radius.circular(24)),
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Container(
            margin: const EdgeInsets.only(top: 12),
            width: 40,
            height: 4,
            decoration: BoxDecoration(
              color: Colors.grey[300],
              borderRadius: BorderRadius.circular(2),
            ),
          ),
          Padding(
            padding: const EdgeInsets.all(24),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Expanded(
                      child: Text(
                        request.method,
                        style: const TextStyle(
                          fontSize: 20,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                    ),
                    IconButton(
                      icon: const Icon(Icons.close),
                      onPressed: () => Navigator.pop(context),
                    ),
                  ],
                ),
                const SizedBox(height: 8),
                Text(
                  request.url,
                  style: TextStyle(color: Colors.grey[600]),
                ),
                const SizedBox(height: 24),
                _buildDetailRow('Status', request.statusCode?.toString() ?? 'N/A'),
                _buildDetailRow('Duration', '${request.duration}ms'),
                _buildDetailRow('Time', _formatTime(request.timestamp)),
                if (request.widgetContext != null)
                  _buildDetailRow('Widget', request.widgetContext!),
                if (request.securityRisk != null) ...[
                  const SizedBox(height: 16),
                  Container(
                    padding: const EdgeInsets.all(12),
                    decoration: BoxDecoration(
                      color: Colors.red[50],
                      borderRadius: BorderRadius.circular(8),
                    ),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Row(
                          children: [
                            Icon(Icons.warning, color: Colors.red[700], size: 20),
                            const SizedBox(width: 8),
                            Text(
                              'Security Risk: ${request.securityRisk!.severity.toUpperCase()}',
                              style: TextStyle(
                                color: Colors.red[700],
                                fontWeight: FontWeight.bold,
                              ),
                            ),
                          ],
                        ),
                        const SizedBox(height: 8),
                        Text(request.securityRisk!.description),
                        if (request.securityRisk!.recommendation != null) ...[
                          const SizedBox(height: 8),
                          Text(
                            'Recommendation: ${request.securityRisk!.recommendation}',
                            style: TextStyle(
                              color: Colors.red[700],
                              fontWeight: FontWeight.w500,
                            ),
                          ),
                        ],
                      ],
                    ),
                  ),
                ],
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildDetailRow(String label, String value) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 8),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Text(
            label,
            style: TextStyle(
              color: Colors.grey[600],
              fontSize: 14,
            ),
          ),
          Text(
            value,
            style: const TextStyle(
              fontSize: 14,
              fontWeight: FontWeight.w500,
            ),
          ),
        ],
      ),
    );
  }

  String _formatTime(DateTime date) {
    return '${date.hour.toString().padLeft(2, '0')}:${date.minute.toString().padLeft(2, '0')}:${date.second.toString().padLeft(2, '0')}';
  }
}

