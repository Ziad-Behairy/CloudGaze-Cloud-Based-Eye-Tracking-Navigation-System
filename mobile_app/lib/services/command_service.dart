import 'dart:async';
import '../models/command.dart';
import 'firebase_service.dart';

/// Command Service
/// Manages wheelchair command execution and state
class CommandService {
  final FirebaseService _firebaseService;
  String? _deviceId;

  Command? _lastCommand;
  DateTime? _lastCommandTime;
  bool _isActive = false;

  // Command history for analytics
  final List<Command> _commandHistory = [];
  static const int maxHistoryLength = 100;

  CommandService(this._firebaseService);

  /// Get device ID
  Future<String> getDeviceId() async {
    if (_deviceId != null) return _deviceId!;

    _deviceId = await _firebaseService.getUserDeviceId();
    return _deviceId!;
  }

  /// Send command to wheelchair
  Future<void> sendCommand(Command command) async {
    try {
      final deviceId = await getDeviceId();

      // Write to Firebase
      await _firebaseService.writeCommand(
        deviceId: deviceId,
        command: command,
      );

      // Update state
      _lastCommand = command;
      _lastCommandTime = DateTime.now();

      // Add to history
      _addToHistory(command);

      print('[INFO] Command sent: ${command.direction.value}');
    } catch (e) {
      print('[ERROR] Failed to send command: $e');
      rethrow;
    }
  }

  /// Emergency stop
  Future<void> emergencyStop() async {
    try {
      final deviceId = await getDeviceId();
      await _firebaseService.emergencyStop(deviceId);

      print('[INFO] Emergency stop executed');
    } catch (e) {
      print('[ERROR] Emergency stop failed: $e');
      rethrow;
    }
  }

  /// Stop (normal stop command)
  Future<void> stop() async {
    final command = Command(
      direction: CommandDirection.stop,
      confidence: 1.0,
      timestamp: DateTime.now(),
      userId: _firebaseService.currentUserId,
    );

    await sendCommand(command);
  }

  /// Forward
  Future<void> forward({double confidence = 1.0}) async {
    final command = Command(
      direction: CommandDirection.forward,
      confidence: confidence,
      timestamp: DateTime.now(),
      userId: _firebaseService.currentUserId,
    );

    await sendCommand(command);
  }

  /// Turn left
  Future<void> left({double confidence = 1.0}) async {
    final command = Command(
      direction: CommandDirection.left,
      confidence: confidence,
      timestamp: DateTime.now(),
      userId: _firebaseService.currentUserId,
    );

    await sendCommand(command);
  }

  /// Turn right
  Future<void> right({double confidence = 1.0}) async {
    final command = Command(
      direction: CommandDirection.right,
      confidence: confidence,
      timestamp: DateTime.now(),
      userId: _firebaseService.currentUserId,
    );

    await sendCommand(command);
  }

  /// Get last command
  Command? get lastCommand => _lastCommand;

  /// Get last command time
  DateTime? get lastCommandTime => _lastCommandTime;

  /// Get command history
  List<Command> get commandHistory => List.unmodifiable(_commandHistory);

  /// Add command to history
  void _addToHistory(Command command) {
    _commandHistory.add(command);

    // Keep history size manageable
    if (_commandHistory.length > maxHistoryLength) {
      _commandHistory.removeAt(0);
    }
  }

  /// Clear command history
  void clearHistory() {
    _commandHistory.clear();
  }

  /// Get command statistics
  Map<String, int> getCommandStats() {
    final stats = <String, int>{};

    for (final command in _commandHistory) {
      final dir = command.direction.value;
      stats[dir] = (stats[dir] ?? 0) + 1;
    }

    return stats;
  }

  /// Check if service is active
  bool get isActive => _isActive;

  /// Activate service
  void activate() {
    _isActive = true;
  }

  /// Deactivate service
  void deactivate() async {
    _isActive = false;
    await stop(); // Send stop command when deactivating
  }

  /// Dispose resources
  void dispose() {
    _isActive = false;
    _commandHistory.clear();
  }
}
