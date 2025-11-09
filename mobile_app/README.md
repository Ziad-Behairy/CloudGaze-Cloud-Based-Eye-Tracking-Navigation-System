# CloudGaze Mobile App

Flutter mobile application for CloudGaze eye-tracking wheelchair control.

## Setup

1. Install Flutter 3.16+ ([Installation Guide](https://flutter.dev/docs/get-started/install))

2. Install dependencies:
   ```bash
   flutter pub get
   ```

3. Add Firebase configuration files:
   - **Android**: Place `google-services.json` in `android/app/`
   - **iOS**: Place `GoogleService-Info.plist` in `ios/Runner/`

4. Update Cloud Function URLs in `lib/config/firebase_config.dart`:
   ```dart
   static const String processGazeUrl = 'https://YOUR_REGION-YOUR_PROJECT.cloudfunctions.net/process_gaze';
   ```

## Running

### Android
```bash
flutter run
```

### iOS
```bash
open ios/Runner.xcworkspace
# Build and run from Xcode
```

## Building

### Android APK
```bash
flutter build apk --release
```

### iOS IPA
```bash
flutter build ios --release
# Then archive in Xcode
```

## Architecture

- **Presentation Layer**: Screens and Widgets
- **Business Logic**: Services and State Management (Provider)
- **Data Layer**: Firebase SDK (Auth, RTDB, Storage)

## Key Files

- `lib/main.dart` - App entry point
- `lib/config/firebase_config.dart` - Firebase configuration
- `lib/services/` - Service layer (Camera, Firebase, Command)
- `lib/models/` - Data models
- `lib/screens/` - UI screens

## Troubleshooting

See [docs/TROUBLESHOOTING.md](../docs/TROUBLESHOOTING.md) for common issues.
