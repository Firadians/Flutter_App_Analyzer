# Setup Instructions: Monitor Your Own Apps with FlutterShield

This guide explains how to monitor network requests from your own Flutter apps (like "pclub") using FlutterShield.

## How It Works

Instead of using VPN (which is complex and unreliable), we use a **BroadcastReceiver** approach:
1. Your app (pclub) sends network request data via Android BroadcastReceiver
2. FlutterShield receives the broadcasts and displays them
3. No VPN needed - works reliably!

## Step 1: Add FlutterShield Monitor to Your App (pclub)

### 1.1 Copy the Package

Copy the `flutter_shield_monitor` folder from FlutterShield project to your pclub project root (same level as `lib/`, `android/`, etc.)

### 1.2 Add to pubspec.yaml

In your pclub project's `pubspec.yaml`:

```yaml
dependencies:
  flutter_shield_monitor:
    path: ./flutter_shield_monitor
  dio: ^5.0.0  # If you use Dio
  # OR
  http: ^1.0.0  # If you use http package
```

Then run:
```bash
flutter pub get
```

### 1.3 Initialize in main.dart

In your pclub app's `main.dart`:

```dart
import 'package:flutter_shield_monitor/flutter_shield_monitor.dart';

void main() {
  // Initialize FlutterShield Monitor
  FlutterShieldMonitor.initialize();
  
  runApp(MyApp());
}
```

### 1.4 Add Interceptor to Your HTTP Client

#### If you use Dio:

```dart
import 'package:dio/dio.dart';
import 'package:flutter_shield_monitor/flutter_shield_monitor.dart';

final dio = Dio();

// Add the interceptor
dio.interceptors.add(FlutterShieldMonitorInterceptor());

// Now use dio as normal - all requests will be monitored
final response = await dio.get('https://api.example.com/data');
```

#### If you use http package:

```dart
import 'package:http/http.dart' as http;
import 'package:flutter_shield_monitor/flutter_shield_monitor.dart';

// Wrap your HTTP client
final client = FlutterShieldHttpClient(http.Client());

// Use it like normal http.Client
final response = await client.get(Uri.parse('https://api.example.com/data'));
```

### 1.5 Update AndroidManifest.xml

Make sure your pclub app has internet permission (usually already there):

```xml
<uses-permission android:name="android.permission.INTERNET" />
```

## Step 2: Use FlutterShield to Monitor

1. **Open FlutterShield app**
2. **Go to Network Monitor screen**
3. **Select your app (pclub)** from the app selection button
4. **Enable monitoring** with the switch
5. **Use your pclub app** - all network requests will appear in FlutterShield!

## That's It!

Now when you:
- Make API calls in pclub
- Browse the app
- Perform any network operations

All network requests will automatically appear in FlutterShield's Network Monitor screen, showing:
- Request method (GET, POST, etc.)
- URL
- Headers
- Request body
- Response status code
- Response body
- Duration
- Security analysis

## Troubleshooting

### Network requests not showing?

1. Make sure FlutterShield is running
2. Make sure you selected the correct app in FlutterShield
3. Make sure monitoring is enabled (switch is ON)
4. Check that you added the interceptor correctly
5. Try restarting both apps

### App crashes?

- Make sure you added the package correctly to `pubspec.yaml`
- Make sure you ran `flutter pub get`
- Check that you initialized `FlutterShieldMonitor.initialize()` in `main()`

## Benefits Over VPN Approach

✅ **Reliable** - No complex packet parsing  
✅ **Simple** - Just add an interceptor  
✅ **Accurate** - Captures exact request/response data  
✅ **No Permissions** - No VPN permission needed  
✅ **Works for Your Apps** - Perfect for monitoring your own development apps  

## Notes

- This only works for apps **you develop yourself** (you control the code)
- Both apps must be installed on the same device
- FlutterShield must be running to receive network data
- Network data is only sent when monitoring is enabled

