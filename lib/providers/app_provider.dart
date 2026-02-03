import 'package:flutter/foundation.dart';
import 'package:flutter_analyzer/models/apk_info.dart';
import 'package:flutter_analyzer/models/analysis_result.dart';
import 'package:flutter_analyzer/models/statistics.dart';
import 'package:flutter_analyzer/services/apk_scanner_service.dart';
import 'package:flutter_analyzer/services/apk_parser_service.dart';
import 'package:flutter_analyzer/services/performance_analyzer_service.dart';
import 'package:flutter_analyzer/services/statistics_service.dart';
import 'package:flutter_analyzer/services/security_analyzer_service.dart';

class AppProvider with ChangeNotifier {
  final ApkScannerService _scannerService = ApkScannerService();
  final ApkParserService _parserService = ApkParserService();
  final PerformanceAnalyzerService _analyzerService = PerformanceAnalyzerService();
  final StatisticsService _statisticsService = StatisticsService();
  final SecurityAnalyzerService _securityAnalyzer = SecurityAnalyzerService();

  List<ApkInfo> _flutterApps = [];
  List<ApkInfo> _allScannedApps = [];
  List<AnalysisResult> _analysisResults = [];
  AnalysisResult? _currentAnalysis;
  List<PluginStatistics> _pluginStatistics = [];
  List<FlutterTrend> _flutterTrends = [];
  bool _isLoading = false;
  String? _error;

  List<ApkInfo> get flutterApps => _flutterApps;
  List<ApkInfo> get allScannedApps => _allScannedApps;
  List<AnalysisResult> get analysisResults => _analysisResults;
  AnalysisResult? get currentAnalysis => _currentAnalysis;
  List<PluginStatistics> get pluginStatistics => _pluginStatistics;
  List<FlutterTrend> get flutterTrends => _flutterTrends;
  bool get isLoading => _isLoading;
  String? get error => _error;

  Future<void> scanFlutterApps() async {
    _isLoading = true;
    _error = null;
    _flutterApps = [];
    notifyListeners();

    try {
      await Future.delayed(const Duration(milliseconds: 100));
      _allScannedApps = await _scannerService.scanInstalledApps();
      _flutterApps = await _scannerService.scanFlutterApps();
      if (_flutterApps.isEmpty) {
        _error = 'No Flutter apps found on your device';
      } else {
        _error = null;
      }
      _isLoading = false;
      notifyListeners();
    } catch (e) {
      _error = 'Failed to scan apps: ${e.toString()}';
      _isLoading = false;
      notifyListeners();
    }
  }

  Future<void> analyzeApk(ApkInfo apkInfo) async {
    _isLoading = true;
    _error = null;
    notifyListeners();

    try {
      final result = await _parserService.parseApk(apkInfo);
      if (result == null) {
        _error = 'Failed to parse APK';
        _isLoading = false;
        notifyListeners();
        return;
      }

      final recommendations = _analyzerService.analyze(result);
      final securityRisks = _securityAnalyzer.analyzeApk(apkInfo);
      final finalResult = AnalysisResult(
        apkInfo: result.apkInfo,
        plugins: result.plugins,
        assets: result.assets,
        binaries: result.binaries,
        recommendations: recommendations,
        securityRisks: securityRisks,
        totalSize: result.totalSize,
        assetsSize: result.assetsSize,
        binariesSize: result.binariesSize,
        analyzedAt: result.analyzedAt,
        metadata: result.metadata,
      );

      _currentAnalysis = finalResult;
      await _statisticsService.saveAnalysisResult(finalResult);
      await loadAnalysisResults();
      await loadStatistics();
      
      _isLoading = false;
      notifyListeners();
    } catch (e) {
      _error = 'Failed to analyze APK: $e';
      _isLoading = false;
      notifyListeners();
    }
  }

  Future<void> loadAnalysisResults() async {
    _analysisResults = await _statisticsService.getAnalyzedApps();
    notifyListeners();
  }

  Future<void> loadStatistics() async {
    _pluginStatistics = await _statisticsService.getTopPlugins(limit: 20);
    _flutterTrends = await _statisticsService.getFlutterTrends();
    notifyListeners();
  }

  void clearError() {
    _error = null;
    notifyListeners();
  }

  void setCurrentAnalysis(AnalysisResult result) {
    _currentAnalysis = result;
    notifyListeners();
  }

  Future<ApkInfo?> getAppInfo(String packageName) async {
    try {
      final app = _allScannedApps.firstWhere(
        (app) => app.packageName == packageName,
        orElse: () => _flutterApps.firstWhere(
          (app) => app.packageName == packageName,
        ),
      );
      return app;
    } catch (e) {
      return null;
    }
  }
}

