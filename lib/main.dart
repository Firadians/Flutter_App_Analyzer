import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:flutter_analyzer/providers/app_provider.dart';
import 'package:flutter_analyzer/providers/flutter_shield_provider.dart';
import 'package:flutter_analyzer/screens/home_screen.dart';
import 'package:flutter_analyzer/widgets/performance_tracker.dart';

void main() {
  runApp(const MyApp());
}

class MyApp extends StatelessWidget {
  const MyApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MultiProvider(
      providers: [
        ChangeNotifierProvider(create: (_) => AppProvider()),
        ChangeNotifierProvider(create: (_) => FlutterShieldProvider()),
      ],
      child: PerformanceTracker(
        widgetName: 'MyApp',
        child: MaterialApp(
          title: 'FlutterShield',
          theme: ThemeData(
            colorScheme: ColorScheme.fromSeed(seedColor: Colors.blue),
            useMaterial3: true,
          ),
          home: const PerformanceTracker(
            widgetName: 'HomeScreen',
            child: HomeScreen(),
          ),
          debugShowCheckedModeBanner: false,
        ),
      ),
    );
  }
}
