@echo off
echo ========================================
echo Flutter Setup Helper for Windows
echo ========================================
echo.

echo This script will help you set up Flutter for building the Advanced WebView App
echo.

REM Check if Flutter is already installed
flutter --version >nul 2>&1
if %errorlevel% equ 0 (
    echo Flutter is already installed!
    flutter --version
    echo.
    echo You can now run build.bat to build the APK
    pause
    exit /b 0
)

echo Flutter is not installed. Let's set it up...
echo.

echo Step 1: Download Flutter SDK
echo Please download Flutter SDK from: https://flutter.dev/docs/get-started/install/windows
echo Extract it to C:\flutter (or your preferred location)
echo.
echo Step 2: Add Flutter to PATH
echo 1. Open System Properties
echo 2. Click Environment Variables
echo 3. Under System Variables, find and select PATH
echo 4. Click Edit
echo 5. Click New and add: C:\flutter\bin
echo 6. Click OK to save
echo.
echo Step 3: Install Android Studio
echo Download from: https://developer.android.com/studio
echo Install with default settings
echo.
echo Step 4: Configure Android SDK
echo 1. Open Android Studio
echo 2. Go to Tools → SDK Manager
echo 3. Install Android SDK Platform 33 (API Level 33)
echo 4. Install Android SDK Build-Tools 33.0.0
echo 5. Install Android SDK Command-line Tools
echo.
echo Step 5: Set Environment Variables
echo Add these environment variables:
echo ANDROID_HOME=C:\Users\%USERNAME%\AppData\Local\Android\Sdk
echo JAVA_HOME=C:\Program Files\Android\Android Studio\jre
echo.
echo After completing these steps:
echo 1. Restart your command prompt/terminal
echo 2. Run: flutter doctor
echo 3. Run: build.bat
echo.

echo Would you like to open the Flutter installation page?
set /p choice="Open Flutter installation page? (y/n): "
if /i "%choice%"=="y" (
    start https://flutter.dev/docs/get-started/install/windows
)

echo.
echo Would you like to open the Android Studio download page?
set /p choice="Open Android Studio download page? (y/n): "
if /i "%choice%"=="y" (
    start https://developer.android.com/studio
)

echo.
echo Setup instructions completed!
echo Please follow the steps above and then run build.bat
pause
