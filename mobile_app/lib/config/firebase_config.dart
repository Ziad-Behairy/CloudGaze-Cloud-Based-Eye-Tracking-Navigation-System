/// Firebase Configuration
/// Contains Cloud Function URLs and Firebase settings
class FirebaseConfig {
  // TODO: Replace these URLs with your actual Firebase project URLs

  /// Cloud Function URLs
  /// Get these from: firebase deploy --only functions
  static const String processGazeUrl =
      'https://us-central1-YOUR_PROJECT_ID.cloudfunctions.net/process_gaze';

  static const String calibrateUserUrl =
      'https://us-central1-YOUR_PROJECT_ID.cloudfunctions.net/calibrate_user';

  static const String getTelemetryUrl =
      'https://us-central1-YOUR_PROJECT_ID.cloudfunctions.net/get_telemetry';

  /// Firebase Realtime Database URL
  /// Format: https://YOUR_PROJECT_ID.firebaseio.com
  static const String databaseUrl = 'https://YOUR_PROJECT_ID.firebaseio.com';

  /// Firebase Storage Bucket
  /// Format: YOUR_PROJECT_ID.appspot.com
  static const String storageBucket = 'YOUR_PROJECT_ID.appspot.com';

  /// Default device ID
  /// This should be set per user in production
  static const String defaultDeviceId = 'ESP32_001';

  /// App Configuration
  static const int cameraFPS = 30;
  static const int imageMaxWidth = 640;
  static const int imageMaxHeight = 480;
  static const int imageQuality = 85; // JPEG quality 0-100

  /// Gaze Detection Settings
  static const double defaultSensitivity = 0.8;
  static const int defaultDwellTime = 1500; // milliseconds
  static const int defaultSpeedLimit = 1000;

  /// Network Settings
  static const Duration requestTimeout = Duration(seconds: 10);
  static const int maxRetries = 3;

  /// Logging
  static const bool enableDebugLogs = true;

  /// Validate configuration
  static bool isConfigured() {
    return !processGazeUrl.contains('YOUR_PROJECT_ID');
  }

  /// Get configuration status message
  static String getConfigStatus() {
    if (isConfigured()) {
      return 'Firebase configured ✓';
    } else {
      return 'Firebase not configured! Edit lib/config/firebase_config.dart';
    }
  }
}
