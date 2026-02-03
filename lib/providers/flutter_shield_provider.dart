import 'package:flutter/foundation.dart';
import 'package:flutter_analyzer/models/network_request.dart';
import 'package:flutter_analyzer/models/performance_metrics.dart';
import 'package:flutter_analyzer/models/qa_automation.dart';
import 'package:flutter_analyzer/services/network_monitor_service.dart';
import 'package:flutter_analyzer/services/security_analyzer_service.dart';
import 'package:flutter_analyzer/services/qa_automation_service.dart';
import 'package:flutter_analyzer/services/performance_monitor_service.dart';
import 'package:flutter_analyzer/services/system_performance_service.dart';

class FlutterShieldProvider with ChangeNotifier {
  final NetworkMonitorService _networkMonitor = NetworkMonitorService();
  final SecurityAnalyzerService _securityAnalyzer = SecurityAnalyzerService();
  final QaAutomationService _qaService = QaAutomationService();
  final PerformanceMonitorService _performanceMonitor = PerformanceMonitorService();
  final SystemPerformanceService _systemPerformance = SystemPerformanceService();

  List<NetworkRequest> _networkRequests = [];
  List<WidgetApiCorrelation> _widgetApiCorrelations = [];
  List<ScreenshotEvent> _screenshotEvents = [];
  List<MockRule> _mockRules = [];
  List<NetworkRule> _networkRules = [];
  List<PerformanceSession> _sessions = [];
  PerformanceSession? _currentSession;
  bool _isNetworkMonitoring = false;
  bool _isOverlayEnabled = false;
  String? _monitoredPackageName;
  SystemPerformanceMetrics? _currentSystemMetrics;
  bool _isSystemPerformanceMonitoring = false;

  List<NetworkRequest> get networkRequests => _networkRequests;
  List<WidgetApiCorrelation> get widgetApiCorrelations => _widgetApiCorrelations;
  List<ScreenshotEvent> get screenshotEvents => _screenshotEvents;
  List<MockRule> get mockRules => _mockRules;
  List<NetworkRule> get networkRules => _networkRules;
  List<PerformanceSession> get sessions => _sessions;
  PerformanceSession? get currentSession => _currentSession;
  bool get isNetworkMonitoring => _isNetworkMonitoring;
  bool get isOverlayEnabled => _isOverlayEnabled;
  String? get monitoredPackageName => _monitoredPackageName;
  SystemPerformanceMetrics? get currentSystemMetrics => _currentSystemMetrics;
  bool get isSystemPerformanceMonitoring => _isSystemPerformanceMonitoring;

  FlutterShieldProvider() {
    _networkMonitor.networkRequests.listen((request) {
      _networkRequests.insert(0, request);
      _securityAnalyzer.analyzeNetworkRequest(request).forEach((risk) {
        request = NetworkRequest(
          id: request.id,
          method: request.method,
          url: request.url,
          headers: request.headers,
          body: request.body,
          statusCode: request.statusCode,
          responseBody: request.responseBody,
          responseHeaders: request.responseHeaders,
          duration: request.duration,
          timestamp: request.timestamp,
          widgetContext: request.widgetContext,
          stackTrace: request.stackTrace,
          isMocked: request.isMocked,
          securityRisk: risk,
        );
      });
      _qaService.onNetworkRequest(request);
      notifyListeners();
    });
  }

  Future<void> startNetworkMonitoring({String? packageName}) async {
    try {
      print('🔵 [FlutterShieldProvider] Starting network monitoring for: $packageName');
      final started = await _networkMonitor.startMonitoring(packageName: packageName);
      if (started) {
        _isNetworkMonitoring = true;
        
        // If switching to a different app, optionally clear previous requests
        // or keep them but they'll be filtered by packageName
        if (_monitoredPackageName != null && _monitoredPackageName != packageName) {
          print('🔄 [FlutterShieldProvider] Switching from $_monitoredPackageName to $packageName');
          // Clear requests from previous app (optional - comment out to keep all requests)
          _networkRequests.removeWhere((req) => req.packageName == _monitoredPackageName);
        }
        
        _monitoredPackageName = packageName;
        print('✅ [FlutterShieldProvider] Network monitoring started for: $packageName');
        notifyListeners();
      } else {
        print('❌ [FlutterShieldProvider] Failed to start monitoring');
      }
    } catch (e) {
      print('❌ [FlutterShieldProvider] Error starting monitoring: $e');
      _isNetworkMonitoring = false;
      notifyListeners();
    }
  }
  
  Future<void> switchMonitoredApp(String packageName) async {
    // Switch to a different app without stopping monitoring
    await startNetworkMonitoring(packageName: packageName);
  }

  Future<void> stopNetworkMonitoring() async {
    final stopped = await _networkMonitor.stopMonitoring();
    if (stopped) {
      _isNetworkMonitoring = false;
      _monitoredPackageName = null;
      notifyListeners();
    }
  }

  Future<void> loadNetworkHistory() async {
    _networkRequests = await _networkMonitor.getNetworkHistory(limit: 100);
    _widgetApiCorrelations = await _networkMonitor.getWidgetApiCorrelations();
    notifyListeners();
  }

  Future<void> loadScreenshotEvents() async {
    _screenshotEvents = await _qaService.getScreenshotEvents();
    notifyListeners();
  }

  Future<void> loadMockRules() async {
    _mockRules = await _qaService.getMockRules();
    notifyListeners();
  }

  Future<void> addMockRule(MockRule rule) async {
    await _qaService.addMockRule(rule);
    await loadMockRules();
  }

  Future<void> loadNetworkRules() async {
    _networkRules = await _qaService.getNetworkRules();
    notifyListeners();
  }

  void trackWidgetRebuild(String widgetName, String widgetType, String reason, {String? packageName}) {
    // Only track if monitoring this app or if packageName matches monitored app
    if (packageName == null || packageName == _monitoredPackageName || _monitoredPackageName == null) {
      _performanceMonitor.trackWidgetRebuild(widgetName, widgetType, reason);
      notifyListeners();
    }
  }

  Map<String, int> getRebuildHeatmap() {
    return _performanceMonitor.getRebuildHeatmap();
  }

  Future<void> startPerformanceMonitoring({String? packageName}) async {
    _monitoredPackageName = packageName;
    
    if (packageName != null) {
      final started = await _systemPerformance.startMonitoring(packageName);
      _isSystemPerformanceMonitoring = started;
      if (!started) {
        _performanceMonitor.reset();
      }
    } else {
      _performanceMonitor.reset();
      await _systemPerformance.stopMonitoring();
      _isSystemPerformanceMonitoring = false;
    }
    
    notifyListeners();
  }

  Future<void> stopSystemPerformanceMonitoring() async {
    await _systemPerformance.stopMonitoring();
    _isSystemPerformanceMonitoring = false;
    _currentSystemMetrics = null;
    notifyListeners();
  }

  void dispose() {
    _networkMonitor.dispose();
    super.dispose();
  }
}

