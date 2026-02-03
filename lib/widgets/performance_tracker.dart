import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:flutter_analyzer/providers/flutter_shield_provider.dart';

class PerformanceTracker extends StatefulWidget {
  final Widget child;
  final String? widgetName;

  const PerformanceTracker({
    super.key,
    required this.child,
    this.widgetName,
  });

  @override
  State<PerformanceTracker> createState() => _PerformanceTrackerState();
}

class _PerformanceTrackerState extends State<PerformanceTracker> {
  String? _widgetName;

  @override
  void initState() {
    super.initState();
    _widgetName = widget.widgetName ?? widget.child.runtimeType.toString();
    _trackRebuild('initState');
  }

  @override
  void didUpdateWidget(PerformanceTracker oldWidget) {
    super.didUpdateWidget(oldWidget);
    _trackRebuild('didUpdateWidget');
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    _trackRebuild('didChangeDependencies');
  }

  void _trackRebuild(String reason) {
    WidgetsBinding.instance.addPostFrameCallback((_) {
      final provider = Provider.of<FlutterShieldProvider>(context, listen: false);
      provider.trackWidgetRebuild(
        _widgetName ?? 'Unknown',
        widget.child.runtimeType.toString(),
        reason,
      );
    });
  }

  @override
  Widget build(BuildContext context) {
    _trackRebuild('build');
    return widget.child;
  }
}

