# HandTalk - Flutter Setup Instructions

## 📋 Prerequisites Installation

### 1. Install Flutter SDK (Required)

**Windows:**
```powershell
# Download Flutter SDK
# Visit: https://docs.flutter.dev/get-started/install/windows

# Or use chocolatey (if installed):
choco install flutter

# Add Flutter to PATH (if manual install):
# Download: https://storage.googleapis.com/flutter_infra_release/releases/stable/windows/flutter_windows_3.16.9-stable.zip
# Extract to: C:\src\flutter
# Add to PATH: C:\src\flutter\bin
```

**Verify Installation:**
```powershell
flutter --version
flutter doctor
```

### 2. Install Android Studio (for Android development)

1. Download: https://developer.android.com/studio
2. Install Android SDK
3. Setup Android Emulator or connect physical device
4. Run: `flutter doctor --android-licenses` (accept all)

### 3. Install VS Code Flutter Extension (Optional but recommended)

```
1. Open VS Code
2. Extensions → Search "Flutter"
3. Install "Flutter" by Dart Code
```

---

## 🚀 Project Setup

### Step 1: Create Flutter Project

```powershell
cd D:\HandTalk

# Create Flutter app
flutter create handtalk --org com.handtalk --platforms android,ios

cd handtalk
```

### Step 2: Copy Project Files

Copy all files from this folder structure into `handtalk/` directory.

### Step 3: Install Dependencies

```powershell
cd D:\HandTalk\handtalk
flutter pub get
```

### Step 4: Convert TensorFlow Model

```powershell
# Go back to original Python project
cd D:\Hand_Sign_Language

# Activate virtual environment
.\.venv\Scripts\Activate.ps1

# Install converter
pip install tensorflowjs

# Convert model to TFLite
python convert_model_to_tflite.py
```

The converted model will be at: `D:\Hand_Sign_Language\models\sign_language_model.tflite`

### Step 5: Copy Model to Flutter App

```powershell
# Copy the .tflite model
Copy-Item D:\Hand_Sign_Language\models\sign_language_model.tflite D:\HandTalk\handtalk\assets\models\
```

---

## ▶️ Run the App

### Run on Android Emulator:
```powershell
cd D:\HandTalk\handtalk
flutter emulators  # List available emulators
flutter emulators --launch <emulator_id>  # Start emulator
flutter run
```

### Run on Physical Device:
```powershell
# 1. Enable Developer Options on Android phone
# 2. Enable USB Debugging
# 3. Connect via USB
# 4. Run:
flutter devices  # Check device is detected
flutter run
```

### Build APK:
```powershell
flutter build apk --release
# APK location: build/app/outputs/flutter-apk/app-release.apk
```

---

## 📱 Testing Without Device

If you don't have Android device/emulator:

1. **Chrome (Web build):**
```powershell
flutter run -d chrome
```

2. **Windows Desktop:**
```powershell
flutter config --enable-windows-desktop
flutter run -d windows
```

---

## 🐛 Troubleshooting

**Issue: "Android sdkmanager not found" / "cmdline-tools component is missing"**

This means Android SDK Command-line Tools are not installed. Fix it:

1. Open Android Studio (e.g., `C:\Program Files\Android\Android Studio`)
2. Click **More Actions** → **SDK Manager** (or **Tools** → **SDK Manager** if project is open)
3. Click the **SDK Tools** tab
4. Check ✅ **Android SDK Command-line Tools (latest)**
5. Click **Apply** → **OK** and let it install
6. Restart your terminal
7. Run: `flutter doctor --android-licenses` (accept all)

**Issue: "No devices found"**
```powershell
flutter doctor  # Check setup
flutter devices  # List devices
```

**Issue: "SDK not found"**
```powershell
flutter config --android-sdk <path-to-android-sdk>
```

**Issue: Model not loading**
- Ensure model is in `assets/models/` folder
- Check `pubspec.yaml` has assets declared
- Run `flutter clean` then `flutter pub get`

---

## 📚 Next Steps

1. ✅ Install Flutter SDK
2. ✅ Run `flutter doctor` and fix any issues
3. ✅ Create Flutter project
4. ✅ Convert TensorFlow model
5. ✅ Copy all files
6. ✅ Run `flutter pub get`
7. ✅ Connect device or start emulator
8. ✅ Run `flutter run`

---

## 🎯 Quick Start Commands

```powershell
# Complete setup in one go:
cd D:\HandTalk
flutter create handtalk --org com.handtalk
cd handtalk
flutter pub get
flutter run
```

Good luck! 🚀
