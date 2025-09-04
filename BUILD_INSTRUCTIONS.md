# Building APK for Advanced WebView Flutter App

## Prerequisites

### 1. Install Flutter SDK
1. Download Flutter SDK from: https://flutter.dev/docs/get-started/install/windows
2. Extract to `C:\flutter` (or your preferred location)
3. Add Flutter to your PATH:
   - Open System Properties → Environment Variables
   - Add `C:\flutter\bin` to your PATH
   - Restart your terminal/command prompt

### 2. Install Android Studio
1. Download from: https://developer.android.com/studio
2. Install with default settings
3. Open Android Studio and install Android SDK
4. Accept all license agreements

### 3. Configure Android SDK
1. Open Android Studio
2. Go to Tools → SDK Manager
3. Install Android SDK Platform 33 (API Level 33)
4. Install Android SDK Build-Tools 33.0.0
5. Install Android SDK Command-line Tools

### 4. Set Environment Variables
Add these to your system environment variables:
```
ANDROID_HOME=C:\Users\%USERNAME%\AppData\Local\Android\Sdk
JAVA_HOME=C:\Program Files\Android\Android Studio\jre
```

## Build Commands

### 1. Check Flutter Installation
```bash
flutter doctor
```

### 2. Get Dependencies
```bash
flutter pub get
```

### 3. Build Debug APK
```bash
flutter build apk --debug
```

### 4. Build Release APK
```bash
flutter build apk --release
```

### 5. Build App Bundle (Recommended for Play Store)
```bash
flutter build appbundle --release
```

## Build Configuration Files

The following files are already configured in your project:

### Android Configuration
- `android/app/build.gradle` - Build configuration
- `android/app/src/main/AndroidManifest.xml` - App permissions and settings
- `android/app/proguard-rules.pro` - Code obfuscation rules
- `android/app/google-services.json` - Firebase configuration

### Build Variants
- **Debug**: For development and testing
- **Release**: For production deployment
- **Profile**: For performance testing

## Troubleshooting

### Common Issues

1. **Flutter not found**
   - Ensure Flutter is in your PATH
   - Restart terminal after adding to PATH

2. **Android SDK not found**
   - Set ANDROID_HOME environment variable
   - Install Android SDK through Android Studio

3. **Java not found**
   - Set JAVA_HOME environment variable
   - Install JDK 11 or higher

4. **Gradle build failed**
   - Clean project: `flutter clean`
   - Get dependencies: `flutter pub get`
   - Try building again

5. **Signing issues**
   - Generate signing key (see below)
   - Configure signing in `android/app/build.gradle`

## Signing Configuration

### Generate Signing Key
```bash
keytool -genkey -v -keystore android/app/upload-keystore.jks -keyalg RSA -keysize 2048 -validity 10000 -alias upload
```

### Configure Signing
Add to `android/app/build.gradle`:
```gradle
android {
    signingConfigs {
        release {
            keyAlias keystoreProperties['keyAlias']
            keyPassword keystoreProperties['keyPassword']
            storeFile keystoreProperties['storeFile'] ? file(keystoreProperties['storeFile']) : null
            storePassword keystoreProperties['storePassword']
        }
    }
    buildTypes {
        release {
            signingConfig signingConfigs.release
        }
    }
}
```

## Output Locations

- **Debug APK**: `build/app/outputs/flutter-apk/app-debug.apk`
- **Release APK**: `build/app/outputs/flutter-apk/app-release.apk`
- **App Bundle**: `build/app/outputs/bundle/release/app-release.aab`

## Performance Optimization

### Release Build Optimizations
- Code obfuscation enabled
- Resource shrinking enabled
- R8 full mode enabled
- ProGuard rules configured
- MultiDex enabled for large apps

### APK Size Optimization
- Unused resources removed
- Code obfuscation applied
- Native libraries optimized
- Images compressed

## Testing the APK

### Install on Device
```bash
flutter install
```

### Install Specific APK
```bash
adb install build/app/outputs/flutter-apk/app-release.apk
```

### Test on Emulator
1. Start Android emulator
2. Run: `flutter run --release`

## Deployment

### Google Play Store
1. Build app bundle: `flutter build appbundle --release`
2. Upload to Google Play Console
3. Configure store listing
4. Submit for review

### Direct Distribution
1. Build APK: `flutter build apk --release`
2. Distribute APK file
3. Users enable "Install from unknown sources"

## Build Scripts

### Windows Batch Script
Create `build.bat`:
```batch
@echo off
echo Building Advanced WebView App...
flutter clean
flutter pub get
flutter build apk --release
echo Build complete! APK location: build/app/outputs/flutter-apk/app-release.apk
pause
```

### PowerShell Script
Create `build.ps1`:
```powershell
Write-Host "Building Advanced WebView App..." -ForegroundColor Green
flutter clean
flutter pub get
flutter build apk --release
Write-Host "Build complete! APK location: build/app/outputs/flutter-apk/app-release.apk" -ForegroundColor Green
```

## Advanced Build Options

### Build with Specific Target
```bash
flutter build apk --target-platform android-arm64
```

### Build with Split APKs
```bash
flutter build apk --split-per-abi
```

### Build with Custom Build Number
```bash
flutter build apk --build-number=2
```

### Build with Custom Version
```bash
flutter build apk --build-name=1.0.1
```

## Monitoring Build Performance

### Build Time Analysis
```bash
flutter build apk --verbose
```

### APK Analysis
```bash
flutter build apk --analyze-size
```

## Security Considerations

### Code Obfuscation
- ProGuard rules configured
- R8 full mode enabled
- Sensitive strings obfuscated

### Signing Security
- Use strong keystore passwords
- Store keystore securely
- Use different keys for debug/release

### Runtime Security
- Certificate pinning enabled
- Network security config applied
- Permissions minimized

## Support

If you encounter issues:
1. Check Flutter doctor output
2. Review build logs
3. Clean and rebuild
4. Check environment variables
5. Verify Android SDK installation
