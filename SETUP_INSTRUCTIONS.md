# Advanced WebView Flutter App - Setup Instructions

## Quick Start

### 1. Prerequisites
- Flutter SDK (>=3.10.0)
- Dart SDK (>=3.0.0)
- Android Studio / Xcode
- Firebase account

### 2. Installation Steps

1. **Clone and setup**
   ```bash
   git clone <your-repo>
   cd advanced-webview-app
   flutter pub get
   ```

2. **Firebase Setup**
   - Create a Firebase project at https://console.firebase.google.com
   - Enable Analytics, Crashlytics, and Cloud Messaging
   - Download `google-services.json` for Android
   - Download `GoogleService-Info.plist` for iOS
   - Replace the placeholder files in the project

3. **Configure the app**
   - Edit `assets/config/app_config.json`
   - Set your default URL and allowed domains
   - Adjust cache and notification settings

4. **Run the app**
   ```bash
   flutter run
   ```

## Key Features Implemented

### ✅ Advanced WebView
- Hardware-accelerated WebView with custom settings
- Smart caching with configurable policies
- Offline support for cached content
- Custom user agent and security configurations
- JavaScript bridge for native communication

### ✅ Notifications System
- Firebase Cloud Messaging integration
- Local notifications with custom channels
- Background message handling
- Permission management

### ✅ Performance Optimizations
- Multi-level caching (memory, disk, network)
- Resource preloading
- Automatic cache cleanup
- Memory management and leak prevention
- Network request optimization

### ✅ Native Platform Support
- iOS-specific optimizations with WKWebView
- Android-specific optimizations with Chrome Custom Tabs
- Platform-specific UI adaptations
- Native permission handling

### ✅ User Experience
- Modern Material Design interface
- Custom app bar with URL display
- Side navigation drawer
- Bottom navigation bar
- Settings screen with comprehensive options
- Loading states and error handling

## Configuration Options

### App Settings (`assets/config/app_config.json`)
```json
{
  "defaultUrl": "https://your-website.com",
  "allowedDomains": ["your-domain.com"],
  "cacheEnabled": true,
  "cacheMaxAge": 7,
  "notificationsEnabled": true,
  "offlineMode": true,
  "performanceMonitoring": true
}
```

### Performance Settings
- Hardware acceleration enabled
- WebGL and WebRTC support
- Optimized resource loading
- Background task scheduling

### Security Settings
- HTTPS enforcement
- Domain whitelisting
- Content security policies
- Safe file access controls

## File Structure

```
lib/
├── main.dart                 # App entry point
├── providers/               # State management
│   └── app_state_provider.dart
├── services/                # Business logic
│   ├── config_service.dart
│   ├── cache_service.dart
│   └── notification_service.dart
├── screens/                 # UI screens
│   ├── splash_screen.dart
│   ├── home_screen.dart
│   └── settings_screen.dart
├── widgets/                 # Reusable widgets
│   ├── advanced_webview.dart
│   ├── app_bar_widget.dart
│   ├── bottom_navigation.dart
│   ├── side_drawer.dart
│   ├── loading_overlay.dart
│   └── error_widget.dart
└── utils/                   # Utility functions
    └── performance_monitor.dart
```

## Platform-Specific Files

### Android
- `android/app/src/main/AndroidManifest.xml` - Permissions and configurations
- `android/app/src/main/res/xml/network_security_config.xml` - Network security
- `android/app/src/main/res/xml/file_paths.xml` - File provider paths
- `android/app/build.gradle` - Build configuration
- `android/app/proguard-rules.pro` - Code obfuscation rules

### iOS
- `ios/Runner/Info.plist` - iOS-specific configurations
- `ios/Runner/GoogleService-Info.plist` - Firebase configuration

## Dependencies

### Core Flutter
- `webview_flutter` - Advanced WebView implementation
- `provider` - State management
- `shared_preferences` - Local storage

### Caching & Performance
- `flutter_cache_manager` - Advanced caching
- `sqflite` - Local database
- `workmanager` - Background tasks
- `flutter_offline` - Offline detection

### Notifications
- `firebase_messaging` - Push notifications
- `flutter_local_notifications` - Local notifications
- `permission_handler` - Permission management

### UI & Utilities
- `flutter_spinkit` - Loading animations
- `url_launcher` - External URL handling
- `device_info_plus` - Device information
- `connectivity_plus` - Network connectivity

## Troubleshooting

### Common Issues

1. **WebView not loading**
   - Check network permissions in AndroidManifest.xml
   - Verify URL format and allowed domains
   - Ensure proper internet connectivity

2. **Notifications not working**
   - Verify Firebase configuration files
   - Check notification permissions
   - Ensure proper service registration

3. **Build errors**
   - Run `flutter clean && flutter pub get`
   - Check Flutter and Dart SDK versions
   - Verify all dependencies are compatible

### Debug Commands
```bash
# Clean and rebuild
flutter clean
flutter pub get
flutter run

# Check for issues
flutter doctor
flutter analyze
flutter test
```

## Next Steps

1. **Customize the app**
   - Update branding and colors
   - Modify the default URL
   - Adjust cache policies

2. **Add features**
   - Bookmark functionality
   - History tracking
   - Download management
   - Custom themes

3. **Deploy**
   - Configure signing for Android
   - Set up App Store Connect for iOS
   - Test on real devices

## Support

For issues and questions:
- Check the troubleshooting section
- Review Flutter documentation
- Check Firebase documentation
- Create an issue in the repository

## License

This project is licensed under the MIT License.
