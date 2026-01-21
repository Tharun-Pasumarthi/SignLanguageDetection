# Testing Guide for HandTalk Mobile App

## 🧪 Test Coverage

This project includes comprehensive automated testing:

- **Unit Tests**: Service logic, ML predictions, typing functionality
- **Widget Tests**: UI components, user interactions
- **Integration Tests**: End-to-end user flows
- **Device Tests**: Multi-device compatibility

## 📋 Test Files

```
test/
├── widget_test.dart          # Main widget & UI tests
├── services_test.dart        # Service layer tests
└── models_test.dart          # Data model tests

integration_test/
└── app_test.dart            # E2E integration tests

test_driver/
└── integration_test.dart    # Integration test driver
```

## 🚀 Running Tests

### 1. Unit & Widget Tests

```powershell
# Run all tests
flutter test

# Run specific test file
flutter test test/services_test.dart

# Run with coverage
flutter test --coverage

# View coverage report
genhtml coverage/lcov.info -o coverage/html
# Open coverage/html/index.html in browser
```

### 2. Integration Tests

```powershell
# On Android device/emulator
flutter test integration_test/app_test.dart

# On iOS device/simulator
flutter test integration_test/app_test.dart -d iPhone

# On Windows
flutter test integration_test/app_test.dart -d windows

# On Chrome (web)
flutter test integration_test/app_test.dart -d chrome
```

### 3. Device-Specific Tests

```powershell
# List available devices
flutter devices

# Run on specific device
flutter test integration_test/app_test.dart -d <device-id>

# Run on all devices
flutter test integration_test/app_test.dart -d all
```

## 📊 Test Categories

### Service Tests
- ✅ ML model initialization
- ✅ Gesture prediction (39 classes)
- ✅ Smart typing logic
- ✅ TTS functionality
- ✅ Data storage/retrieval

### UI Tests
- ✅ Splash screen animations
- ✅ Onboarding flow
- ✅ Home screen layout
- ✅ Camera view
- ✅ Control buttons
- ✅ Navigation

### Integration Tests
- ✅ Complete user flows
- ✅ Camera → ML → Typing → TTS
- ✅ Settings persistence
- ✅ Memory management
- ✅ Offline functionality

### Device Tests
- ✅ Small screens (iPhone SE)
- ✅ Large screens (tablets)
- ✅ Landscape orientation
- ✅ Android compatibility
- ✅ iOS compatibility
- ✅ Windows compatibility

## 🎯 Continuous Integration

### GitHub Actions (Recommended)

Create `.github/workflows/test.yml`:

```yaml
name: Flutter Tests

on: [push, pull_request]

jobs:
  test:
    runs-on: ${{ matrix.os }}
    strategy:
      matrix:
        os: [ubuntu-latest, windows-latest, macos-latest]
    
    steps:
      - uses: actions/checkout@v3
      - uses: subosito/flutter-action@v2
        with:
          flutter-version: '3.16.0'
      
      - run: flutter pub get
      - run: flutter test --coverage
      - run: flutter analyze
      
      - name: Upload coverage
        uses: codecov/codecov-action@v3
        with:
          files: coverage/lcov.info
```

## 📱 Testing on Physical Devices

### Android
```powershell
# Enable USB debugging on device
# Connect device via USB

flutter devices  # Verify device appears
flutter test integration_test/app_test.dart
```

### iOS
```powershell
# Connect iPhone/iPad via USB
# Trust computer when prompted

flutter devices  # Verify device appears
flutter test integration_test/app_test.dart
```

### Windows
```powershell
# Enable Developer Mode
# Run tests locally

flutter test integration_test/app_test.dart -d windows
```

## 🔍 Test Results

Expected output:
```
00:02 +1: ML Service Tests ML Service initializes correctly
00:03 +2: ML Service Tests ML Service predicts gesture from landmarks
00:04 +3: Smart Typing Service Tests Processes letter gestures
...
00:45 +127: All tests passed!
```

## 📈 Coverage Goals

- **Unit Tests**: 90%+ coverage
- **Widget Tests**: 80%+ coverage  
- **Integration Tests**: Key user flows covered

## 🐛 Debugging Failed Tests

```powershell
# Run single test with verbose output
flutter test test/services_test.dart --verbose

# Run with debug mode
flutter test --debug

# Update goldens (for widget tests)
flutter test --update-goldens
```

## ⚡ Performance Testing

```powershell
# Profile app performance
flutter run --profile

# Measure frame rendering
flutter run --trace-skia

# Memory profiling
flutter run --observatory-port=8888
# Open DevTools at http://localhost:8888
```

## ✅ Pre-Deployment Checklist

Before deploying, ensure:
- [ ] All unit tests pass
- [ ] All widget tests pass
- [ ] All integration tests pass
- [ ] Tested on Android device
- [ ] Tested on iOS device
- [ ] Tested on Windows
- [ ] Coverage > 80%
- [ ] No lint warnings
- [ ] Performance benchmarks met

## 🎭 Mock Data for Testing

```dart
// Example: Mock ML predictions
final mockPrediction = {
  'className': 'A',
  'confidence': 0.95,
};

// Example: Mock camera frames
final mockLandmarks = List<double>.filled(63, 0.5);
```

## 📚 Testing Best Practices

1. **Isolate Tests**: Each test should be independent
2. **Clean Setup/Teardown**: Always reset state
3. **Descriptive Names**: Clear test descriptions
4. **Fast Execution**: Optimize test speed
5. **Consistent Results**: No flaky tests

## 🚨 Common Issues

### Issue: Tests timeout
**Solution**: Increase timeout
```dart
testWidgets('My test', (tester) async {
  // ...
}, timeout: const Timeout(Duration(minutes: 2)));
```

### Issue: Camera tests fail
**Solution**: Use mocks for camera
```dart
// Mock camera controller
final mockController = MockCameraController();
```

### Issue: ML model not found
**Solution**: Ensure model in assets
```yaml
flutter:
  assets:
    - assets/models/sign_language_model.tflite
```

## 📞 Test Support

For test-related issues:
1. Check test output
2. Review stack traces
3. Verify dependencies
4. Check device compatibility

## 🎯 Next Steps

After all tests pass:
1. Run `flutter analyze` (code quality)
2. Run `flutter build` (verify builds)
3. Deploy to test devices
4. Gather user feedback

---

**Test often, test early, deploy confidently!** 🚀
