# FlutterShield Monitor Package

This package allows your Flutter app to send network request data to FlutterShield for monitoring and analysis.

## Installation

### Option 1: Copy the package to your project

1. Copy the `flutter_shield_monitor` folder to your project root (same level as `lib/`, `android/`, etc.)

2. Add to your `pubspec.yaml`:
```yaml
dependencies:
  flutter_shield_monitor:
    path: ./flutter_shield_monitor
```

3. Run:
```bash
flutter pub get
```

### Option 2: Use as a local package

If you have multiple apps, you can place this package in a shared location and reference it from multiple projects.

## Setup in Your App (e.g., pclub)

### 1. Add to AndroidManifest.xml

Add this permission in `android/app/src/main/AndroidManifest.xml`:

```xml
<uses-permission android:name="android.permission.INTERNET" />
```

### 2. Initialize in your app

In your `main.dart` or wherever you initialize your HTTP client:

```dart
import 'package:flutter_shield_monitor/flutter_shield_monitor.dart';

void main() {
  // Initialize FlutterShield Monitor
  FlutterShieldMonitor.initialize();
  
  runApp(MyApp());
}
```

### 3. Wrap your HTTP client

#### For Dio:

```dart
import 'package:dio/dio.dart';
import 'package:flutter_shield_monitor/flutter_shield_monitor.dart';

final dio = Dio();

// Add the interceptor
dio.interceptors.add(FlutterShieldMonitorInterceptor());

// Now use dio as normal
final response = await dio.get('https://api.example.com/data');
```

#### For http package:

```dart
import 'package:http/http.dart' as http;
import 'package:flutter_shield_monitor/flutter_shield_monitor.dart';

// Wrap your HTTP calls
final client = FlutterShieldHttpClient(http.Client());

// Use it like normal http.Client
final response = await client.get(Uri.parse('https://api.example.com/data'));
```

### 4. That's it!

Now when you make network requests, they will automatically be sent to FlutterShield (if it's running and monitoring your app).

## How It Works

1. Your app makes an HTTP request
2. The interceptor captures the request details
3. Data is sent via Android BroadcastReceiver to FlutterShield
4. FlutterShield receives and displays the network requests

## Notes

- Network monitoring only works when FlutterShield is running
- The target app must be selected in FlutterShield's network monitor
- No VPN or special permissions needed - uses Android's BroadcastReceiver system
- Works for apps you develop yourself (you control the code)

