import 'package:flutter/material.dart';

class LearningScreen extends StatelessWidget {
  const LearningScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Learning & Tutorials'),
      ),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          _buildSection(
            context,
            title: 'Performance Optimization',
            icon: Icons.speed,
            color: Colors.blue,
            topics: [
              _buildTopic(
                'Use const Constructors',
                'Mark widgets as const when possible to avoid unnecessary rebuilds.',
                '''
// ❌ Bad
Widget build(BuildContext context) {
  return MyWidget();
}

// ✅ Good
Widget build(BuildContext context) {
  return const MyWidget();
}
''',
              ),
              _buildTopic(
                'Optimize Images',
                'Use appropriate image formats and sizes to reduce app size.',
                '''
// Use WebP format for better compression
// Resize images to required dimensions
// Use cached_network_image for network images
''',
              ),
              _buildTopic(
                'Lazy Loading',
                'Load data and widgets only when needed.',
                '''
// Use ListView.builder instead of ListView
// Implement pagination for large lists
// Load images on demand
''',
              ),
            ],
          ),
          const SizedBox(height: 16),
          _buildSection(
            context,
            title: 'APK Size Optimization',
            icon: Icons.storage,
            color: Colors.green,
            topics: [
              _buildTopic(
                'Remove Unused Assets',
                'Delete unused images, fonts, and other resources.',
                '''
// Use flutter pub run flutter_launcher_icons
// Remove unused dependencies
// Enable code shrinking (ProGuard/R8)
''',
              ),
              _buildTopic(
                'Use App Bundle',
                'Android App Bundle (AAB) reduces download size.',
                '''
flutter build appbundle --release
// Delivers only required architecture binaries
''',
              ),
              _buildTopic(
                'Optimize Native Binaries',
                'Review and minimize native dependencies.',
                '''
// Check lib/ folder size
// Remove unused native plugins
// Consider alternatives with smaller footprint
''',
              ),
            ],
          ),
          const SizedBox(height: 16),
          _buildSection(
            context,
            title: 'Best Practices',
            icon: Icons.star,
            color: Colors.orange,
            topics: [
              _buildTopic(
                'State Management',
                'Choose appropriate state management solution.',
                '''
// Provider for simple apps
// Riverpod for complex apps
// BLoC for enterprise apps
''',
              ),
              _buildTopic(
                'Widget Composition',
                'Break down complex widgets into smaller ones.',
                '''
// Small, focused widgets
// Reusable components
// Better performance and maintainability
''',
              ),
              _buildTopic(
                'Memory Management',
                'Dispose resources properly to avoid memory leaks.',
                '''
@override
void dispose() {
  controller.dispose();
  super.dispose();
}
''',
              ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _buildSection(
    BuildContext context, {
    required String title,
    required IconData icon,
    required Color color,
    required List<Widget> topics,
  }) {
    return Card(
      elevation: 4,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Container(
            padding: const EdgeInsets.all(16),
            decoration: BoxDecoration(
              color: color.withOpacity(0.1),
              borderRadius: const BorderRadius.only(
                topLeft: Radius.circular(12),
                topRight: Radius.circular(12),
              ),
            ),
            child: Row(
              children: [
                Icon(icon, color: color, size: 32),
                const SizedBox(width: 12),
                Text(
                  title,
                  style: TextStyle(
                    fontSize: 20,
                    fontWeight: FontWeight.bold,
                    color: color,
                  ),
                ),
              ],
            ),
          ),
          Padding(
            padding: const EdgeInsets.all(16),
            child: Column(children: topics),
          ),
        ],
      ),
    );
  }

  Widget _buildTopic(String title, String description, String code) {
    return ExpansionTile(
      title: Text(
        title,
        style: const TextStyle(fontWeight: FontWeight.w600),
      ),
      subtitle: Text(description),
      children: [
        Padding(
          padding: const EdgeInsets.all(16),
          child: Container(
            width: double.infinity,
            padding: const EdgeInsets.all(12),
            decoration: BoxDecoration(
              color: Colors.grey[100],
              borderRadius: BorderRadius.circular(8),
            ),
            child: Text(
              code,
              style: const TextStyle(
                fontFamily: 'monospace',
                fontSize: 12,
              ),
            ),
          ),
        ),
      ],
    );
  }
}

