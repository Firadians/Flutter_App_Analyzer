# Flutter Analyzer

A comprehensive Flutter application for analyzing Flutter APKs installed on Android devices. This project combines technical analysis with developer education to help developers understand Flutter app performance, optimization opportunities, and industry trends.

## Features

### 🔍 APK Scanning & Analysis
- **Automatic Flutter App Detection**: Scans your device for installed Flutter applications
- **Package Information**: Extracts package name, version, and app metadata
- **Size Analysis**: 
  - Total APK size breakdown
  - Assets size and count
  - Native binary size and architecture analysis
- **Plugin Detection**: Identifies all Flutter plugins and dependencies used in the app

### 📊 Performance Analysis
- **Optimization Recommendations**: 
  - Identifies large assets and suggests compression
  - Detects multiple native architectures and recommends App Bundle format
  - Flags performance-critical plugins
  - Suggests const constructors and other best practices
- **Severity Levels**: Recommendations are categorized by severity (Low, Medium, High, Critical)
- **Actionable Suggestions**: Each recommendation includes fix suggestions and code examples

### 📈 Statistics & Trends
- **Plugin Popularity**: Tracks the most popular plugins across all analyzed apps
- **Usage Statistics**: Shows adoption rates and usage counts for each plugin
- **Flutter Trends**: Identifies emerging technologies and popular plugin categories
- **Historical Data**: Maintains analysis history for trend tracking

### 🎓 Learning & Education
- **Performance Optimization Tutorials**: Learn about const constructors, image optimization, and lazy loading
- **APK Size Optimization**: Best practices for reducing app size
- **Code Examples**: Practical examples showing good vs. bad practices
- **Best Practices Guide**: Comprehensive guide covering state management, widget composition, and memory management

### 📱 User Interface
- **Modern Material Design**: Clean, intuitive interface
- **Analysis History**: View and revisit previous analyses
- **Detailed Reports**: Comprehensive breakdown of each analyzed app
- **Interactive Recommendations**: Expandable cards with detailed explanations

## Architecture

### Models
- `ApkInfo`: Represents basic APK information
- `AnalysisResult`: Complete analysis result with plugins, assets, binaries, and recommendations
- `PluginInfo`: Plugin metadata and performance indicators
- `Recommendation`: Optimization suggestions with severity and examples
- `Statistics`: Plugin popularity and trend data

### Services
- `ApkScannerService`: Scans device for installed Flutter apps
- `ApkParserService`: Parses APK files to extract Flutter-specific information
- `PerformanceAnalyzerService`: Analyzes performance and generates recommendations
- `StatisticsService`: Tracks and aggregates statistics across analyses

### Screens
- `HomeScreen`: Main navigation hub
- `ScannerScreen`: Lists and scans Flutter apps
- `AnalysisResultScreen`: Displays detailed analysis results
- `StatisticsScreen`: Shows plugin popularity and trends
- `LearningScreen`: Educational content and tutorials
- `AnalysisHistoryScreen`: Historical analysis records

## Getting Started

### Prerequisites
- Flutter SDK (3.7.2 or higher)
- Android device or emulator
- Android SDK with API level 21+

### Installation

1. Clone the repository:
```bash
git clone <repository-url>
cd flutter_analyzer
```

2. Install dependencies:
```bash
flutter pub get
```

3. Run the app:
```bash
flutter run
```

### Permissions

The app requires the following Android permissions:
- `READ_EXTERNAL_STORAGE`: To access APK files
- `QUERY_ALL_PACKAGES`: To scan installed applications
- `READ_MEDIA_*`: For media file access (Android 13+)

## Usage

1. **Scan Apps**: Tap "Scan APKs" to find all Flutter apps on your device
2. **Analyze**: Select an app to analyze its structure, plugins, and performance
3. **Review Recommendations**: Check the optimization suggestions and implement them
4. **Learn**: Explore the Learning section for best practices and tutorials
5. **Track Trends**: View Statistics to see popular plugins and Flutter trends

## Technical Details

### APK Detection
The app identifies Flutter applications by:
- Checking for `assets/flutter_assets/` directory
- Looking for Flutter native libraries (`libflutter.so`, `libapp.so`)
- Parsing AndroidManifest.xml for Flutter metadata

### Plugin Detection
Plugins are detected from:
- AndroidManifest.xml metadata
- pubspec.yaml and pubspec.lock files (if available in APK)

### Performance Analysis
The analyzer evaluates:
- Total APK size (thresholds: 50MB warning, 100MB critical)
- Individual asset sizes (flags assets > 1MB)
- Native binary sizes and architecture count
- Performance-critical plugins (camera, video, location, etc.)

## Contributing

This is a learning project. Contributions, suggestions, and improvements are welcome!

## License

This project is for educational purposes.

## Acknowledgments

Inspired by FlutterShark and similar analysis tools, this project aims to provide real insights into installed Flutter applications while combining technical analysis with developer education.
