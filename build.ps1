# Advanced WebView Flutter App - PowerShell Build Script

Write-Host "========================================" -ForegroundColor Cyan
Write-Host "Advanced WebView Flutter App - Build Script" -ForegroundColor Cyan
Write-Host "========================================" -ForegroundColor Cyan
Write-Host ""

# Check if Flutter is installed
try {
    $flutterVersion = flutter --version 2>$null
    if ($LASTEXITCODE -ne 0) {
        throw "Flutter not found"
    }
    Write-Host "Flutter found!" -ForegroundColor Green
    Write-Host "Checking Flutter doctor..."
    flutter doctor
    Write-Host ""
} catch {
    Write-Host "ERROR: Flutter is not installed or not in PATH" -ForegroundColor Red
    Write-Host "Please install Flutter and add it to your PATH" -ForegroundColor Yellow
    Write-Host "Download from: https://flutter.dev/docs/get-started/install/windows" -ForegroundColor Yellow
    Read-Host "Press Enter to exit"
    exit 1
}

# Clean project
Write-Host "Cleaning project..." -ForegroundColor Yellow
flutter clean
if ($LASTEXITCODE -ne 0) {
    Write-Host "ERROR: Failed to clean project" -ForegroundColor Red
    Read-Host "Press Enter to exit"
    exit 1
}

# Get dependencies
Write-Host "Getting dependencies..." -ForegroundColor Yellow
flutter pub get
if ($LASTEXITCODE -ne 0) {
    Write-Host "ERROR: Failed to get dependencies" -ForegroundColor Red
    Read-Host "Press Enter to exit"
    exit 1
}

# Build debug APK
Write-Host ""
Write-Host "Building debug APK..." -ForegroundColor Yellow
flutter build apk --debug
if ($LASTEXITCODE -ne 0) {
    Write-Host "ERROR: Failed to build debug APK" -ForegroundColor Red
    Read-Host "Press Enter to exit"
    exit 1
}

# Build release APK
Write-Host ""
Write-Host "Building release APK..." -ForegroundColor Yellow
flutter build apk --release
if ($LASTEXITCODE -ne 0) {
    Write-Host "ERROR: Failed to build release APK" -ForegroundColor Red
    Read-Host "Press Enter to exit"
    exit 1
}

# Build app bundle
Write-Host ""
Write-Host "Building app bundle (for Play Store)..." -ForegroundColor Yellow
flutter build appbundle --release
if ($LASTEXITCODE -ne 0) {
    Write-Host "WARNING: Failed to build app bundle, but APK was successful" -ForegroundColor Yellow
}

Write-Host ""
Write-Host "========================================" -ForegroundColor Green
Write-Host "Build completed successfully!" -ForegroundColor Green
Write-Host "========================================" -ForegroundColor Green
Write-Host ""

Write-Host "APK locations:" -ForegroundColor Cyan
Write-Host "Debug APK:   build\app\outputs\flutter-apk\app-debug.apk" -ForegroundColor White
Write-Host "Release APK: build\app\outputs\flutter-apk\app-release.apk" -ForegroundColor White
Write-Host "App Bundle:  build\app\outputs\bundle\release\app-release.aab" -ForegroundColor White
Write-Host ""

Write-Host "You can now install the APK on your Android device or emulator." -ForegroundColor Green
Write-Host ""

# Check if APK files exist and show sizes
if (Test-Path "build\app\outputs\flutter-apk\app-release.apk") {
    $releaseApk = Get-Item "build\app\outputs\flutter-apk\app-release.apk"
    Write-Host "Release APK size: $([math]::Round($releaseApk.Length / 1MB, 2)) MB" -ForegroundColor Green
    Write-Host ""
}

if (Test-Path "build\app\outputs\flutter-apk\app-debug.apk") {
    $debugApk = Get-Item "build\app\outputs\flutter-apk\app-debug.apk"
    Write-Host "Debug APK size: $([math]::Round($debugApk.Length / 1MB, 2)) MB" -ForegroundColor Green
    Write-Host ""
}

if (Test-Path "build\app\outputs\bundle\release\app-release.aab") {
    $appBundle = Get-Item "build\app\outputs\bundle\release\app-release.aab"
    Write-Host "App Bundle size: $([math]::Round($appBundle.Length / 1MB, 2)) MB" -ForegroundColor Green
    Write-Host ""
}

Write-Host "Press Enter to exit..."
Read-Host
