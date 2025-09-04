# Quick Start - Build APK

## 🚀 **Fastest Way to Build APK**

### Option 1: Automated Build (Recommended)
1. **Run the build script:**
   ```bash
   # Windows Command Prompt
   build.bat
   
   # PowerShell
   .\build.ps1
   ```

### Option 2: Manual Build
1. **Install Flutter** (if not installed):
   ```bash
   # Run setup helper
   setup_flutter.bat
   ```

2. **Build APK:**
   ```bash
   flutter clean
   flutter pub get
   flutter build apk --release
   ```

## 📱 **Install APK on Device**

### Method 1: ADB (Android Debug Bridge)
```bash
adb install build/app/outputs/flutter-apk/app-release.apk
```

### Method 2: Direct Installation
1. Copy `app-release.apk` to your Android device
2. Enable "Install from unknown sources" in device settings
3. Tap the APK file to install

### Method 3: Flutter Install
```bash
flutter install
```

## 📊 **APK Information**

- **Debug APK**: `build/app/outputs/flutter-apk/app-debug.apk`
- **Release APK**: `build/app/outputs/flutter-apk/app-release.apk`
- **App Bundle**: `build/app/outputs/bundle/release/app-release.aab`

## 🔧 **Troubleshooting**

### Flutter Not Found
```bash
# Add Flutter to PATH
# Windows: Add C:\flutter\bin to PATH
# Restart terminal after adding to PATH
```

### Android SDK Not Found
```bash
# Set environment variables
ANDROID_HOME=C:\Users\%USERNAME%\AppData\Local\Android\Sdk
JAVA_HOME=C:\Program Files\Android\Android Studio\jre
```

### Build Fails
```bash
# Clean and rebuild
flutter clean
flutter pub get
flutter build apk --release
```

## 📋 **Prerequisites Checklist**

- [ ] Flutter SDK installed
- [ ] Android Studio installed
- [ ] Android SDK configured
- [ ] Environment variables set
- [ ] Device/Emulator connected (for testing)

## 🎯 **Build Variants**

| Variant | Command | Use Case |
|---------|---------|----------|
| Debug | `flutter build apk --debug` | Development & Testing |
| Release | `flutter build apk --release` | Production |
| Profile | `flutter build apk --profile` | Performance Testing |

## 📈 **Build Optimization**

The release APK includes:
- ✅ Code obfuscation (ProGuard/R8)
- ✅ Resource shrinking
- ✅ MultiDex support
- ✅ Hardware acceleration
- ✅ Performance optimizations
- ✅ Security hardening

## 🚀 **Ready to Deploy**

Your APK is production-ready with:
- Advanced WebView features
- Security validation
- Performance optimizations
- Accessibility support
- Comprehensive error handling
- Multi-level caching
- Push notifications
- Offline support

## 📞 **Need Help?**

1. Check `BUILD_INSTRUCTIONS.md` for detailed setup
2. Run `flutter doctor` to diagnose issues
3. Check build logs for specific errors
4. Ensure all prerequisites are installed
