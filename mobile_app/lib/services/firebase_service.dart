import 'dart:convert';
import 'package:firebase_database/firebase_database.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:http/http.dart' as http;

import '../config/firebase_config.dart';
import '../models/command.dart';

/// Firebase Service
/// Handles all Firebase interactions (Auth, RTDB, Cloud Functions)
class FirebaseService {
  final FirebaseDatabase _database = FirebaseDatabase.instance;
  final FirebaseAuth _auth = FirebaseAuth.instance;

  /// Get current user
  User? get currentUser => _auth.currentUser;

  /// Get current user ID
  String? get currentUserId => _auth.currentUser?.uid;

  /// Get ID token for authenticated requests
  Future<String?> getIdToken() async {
    return await _auth.currentUser?.getIdToken();
  }

  /// Send gaze image to Cloud Function for processing
  /// Returns the detected direction and confidence
  Future<Map<String, dynamic>> processGaze({
    required String imageBase64,
    required String deviceId,
  }) async {
    try {
      final idToken = await getIdToken();
      if (idToken == null) {
        throw Exception('User not authenticated');
      }

      final response = await http
          .post(
            Uri.parse(FirebaseConfig.processGazeUrl),
            headers: {
              'Authorization': 'Bearer $idToken',
              'Content-Type': 'application/json',
            },
            body: jsonEncode({
              'image': imageBase64,
              'user_id': currentUserId,
              'device_id': deviceId,
              'timestamp': DateTime.now().millisecondsSinceEpoch,
            }),
          )
          .timeout(FirebaseConfig.requestTimeout);

      if (response.statusCode == 200) {
        final data = jsonDecode(response.body) as Map<String, dynamic>;
        return data;
      } else {
        throw Exception('HTTP ${response.statusCode}: ${response.body}');
      }
    } catch (e) {
      print('[ERROR] processGaze failed: $e');
      rethrow;
    }
  }

  /// Write command to Firebase RTDB
  /// ESP32 will listen to this path and execute the command
  Future<void> writeCommand({
    required String deviceId,
    required Command command,
  }) async {
    try {
      final ref = _database.ref('devices/$deviceId/command');
      await ref.set(command.toJson());
      print('[INFO] Command written: ${command.direction.value}');
    } catch (e) {
      print('[ERROR] writeCommand failed: $e');
      rethrow;
    }
  }

  /// Listen to telemetry data from ESP32
  Stream<Map<String, dynamic>> listenToTelemetry(String deviceId) {
    final ref = _database.ref('devices/$deviceId/telemetry');
    return ref.onValue.map((event) {
      if (event.snapshot.value != null) {
        return Map<String, dynamic>.from(event.snapshot.value as Map);
      }
      return <String, dynamic>{};
    });
  }

  /// Get user preferences
  Future<Map<String, dynamic>?> getUserPreferences() async {
    if (currentUserId == null) return null;

    try {
      final ref = _database.ref('users/$currentUserId/preferences');
      final snapshot = await ref.get();

      if (snapshot.exists) {
        return Map<String, dynamic>.from(snapshot.value as Map);
      }
      return null;
    } catch (e) {
      print('[ERROR] getUserPreferences failed: $e');
      return null;
    }
  }

  /// Update user preferences
  Future<void> updateUserPreferences(Map<String, dynamic> preferences) async {
    if (currentUserId == null) return;

    try {
      final ref = _database.ref('users/$currentUserId/preferences');
      await ref.update(preferences);
      print('[INFO] Preferences updated');
    } catch (e) {
      print('[ERROR] updateUserPreferences failed: $e');
      rethrow;
    }
  }

  /// Get user's device ID
  Future<String?> getUserDeviceId() async {
    if (currentUserId == null) return null;

    try {
      final ref = _database.ref('users/$currentUserId/device_id');
      final snapshot = await ref.get();

      if (snapshot.exists) {
        return snapshot.value as String;
      }
      return FirebaseConfig.defaultDeviceId; // Fallback
    } catch (e) {
      print('[ERROR] getUserDeviceId failed: $e');
      return FirebaseConfig.defaultDeviceId;
    }
  }

  /// Set user's device ID
  Future<void> setUserDeviceId(String deviceId) async {
    if (currentUserId == null) return;

    try {
      final ref = _database.ref('users/$currentUserId/device_id');
      await ref.set(deviceId);
      print('[INFO] Device ID set: $deviceId');
    } catch (e) {
      print('[ERROR] setUserDeviceId failed: $e');
      rethrow;
    }
  }

  /// Send calibration data to Cloud Function
  Future<Map<String, dynamic>> calibrateUser({
    required List<Map<String, dynamic>> calibrationPoints,
    required Map<String, dynamic> deviceInfo,
  }) async {
    try {
      final idToken = await getIdToken();
      if (idToken == null) {
        throw Exception('User not authenticated');
      }

      final response = await http
          .post(
            Uri.parse(FirebaseConfig.calibrateUserUrl),
            headers: {
              'Authorization': 'Bearer $idToken',
              'Content-Type': 'application/json',
            },
            body: jsonEncode({
              'user_id': currentUserId,
              'calibration_data': {
                'points': calibrationPoints,
                'device_info': deviceInfo,
              },
            }),
          )
          .timeout(FirebaseConfig.requestTimeout);

      if (response.statusCode == 200) {
        return jsonDecode(response.body) as Map<String, dynamic>;
      } else {
        throw Exception('HTTP ${response.statusCode}: ${response.body}');
      }
    } catch (e) {
      print('[ERROR] calibrateUser failed: $e');
      rethrow;
    }
  }

  /// Emergency stop - immediately stop wheelchair
  Future<void> emergencyStop(String deviceId) async {
    final command = Command(
      direction: CommandDirection.emergencyStop,
      confidence: 1.0,
      timestamp: DateTime.now(),
      userId: currentUserId,
    );

    await writeCommand(deviceId: deviceId, command: command);
  }

  /// Dispose resources
  void dispose() {
    // Clean up if needed
  }
}
