@echo off
echo ========================================
echo Advanced WebView Flutter App - Build Script
echo ========================================
echo.

REM Check if Flutter is installed
flutter --version >nul 2>&1
if %errorlevel% neq 0 (
    echo ERROR: Flutter is not installed or not in PATH
    echo Please install Flutter and add it to your PATH
    echo Download from: https://flutter.dev/docs/get-started/install/windows
    pause
    exit /b 1
)

echo Flutter found! Checking Flutter doctor...
flutter doctor
echo.

echo Cleaning project...
flutter clean
if %errorlevel% neq 0 (
    echo ERROR: Failed to clean project
    pause
    exit /b 1
)

echo Getting dependencies...
flutter pub get
if %errorlevel% neq 0 (
    echo ERROR: Failed to get dependencies
    pause
    exit /b 1
)

echo.
echo Building debug APK...
flutter build apk --debug
if %errorlevel% neq 0 (
    echo ERROR: Failed to build debug APK
    pause
    exit /b 1
)

echo.
echo Building release APK...
flutter build apk --release
if %errorlevel% neq 0 (
    echo ERROR: Failed to build release APK
    pause
    exit /b 1
)

echo.
echo Building app bundle (for Play Store)...
flutter build appbundle --release
if %errorlevel% neq 0 (
    echo WARNING: Failed to build app bundle, but APK was successful
)

echo.
echo ========================================
echo Build completed successfully!
echo ========================================
echo.
echo APK locations:
echo Debug APK:   build\app\outputs\flutter-apk\app-debug.apk
echo Release APK: build\app\outputs\flutter-apk\app-release.apk
echo App Bundle:  build\app\outputs\bundle\release\app-release.aab
echo.
echo You can now install the APK on your Android device or emulator.
echo.

REM Check if APK files exist
if exist "build\app\outputs\flutter-apk\app-release.apk" (
    echo Release APK size:
    dir "build\app\outputs\flutter-apk\app-release.apk" | findstr "app-release.apk"
    echo.
)

if exist "build\app\outputs\flutter-apk\app-debug.apk" (
    echo Debug APK size:
    dir "build\app\outputs\flutter-apk\app-debug.apk" | findstr "app-debug.apk"
    echo.
)

echo Press any key to exit...
pause >nul
