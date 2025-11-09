/// Command Types for Wheelchair Control
enum CommandDirection {
  forward('FORWARD'),
  left('LEFT'),
  right('RIGHT'),
  stop('STOP'),
  emergencyStop('EMERGENCY_STOP');

  const CommandDirection(this.value);
  final String value;

  /// Create from string value
  static CommandDirection fromString(String value) {
    return values.firstWhere(
      (dir) => dir.value == value,
      orElse: () => CommandDirection.stop,
    );
  }
}

/// Wheelchair Command Model
class Command {
  final CommandDirection direction;
  final double confidence;
  final DateTime timestamp;
  final String? userId;

  const Command({
    required this.direction,
    required this.confidence,
    required this.timestamp,
    this.userId,
  });

  /// Create from JSON (from Firebase RTDB)
  factory Command.fromJson(Map<String, dynamic> json) {
    return Command(
      direction: CommandDirection.fromString(json['direction'] as String? ?? 'STOP'),
      confidence: (json['confidence'] as num?)?.toDouble() ?? 0.0,
      timestamp: json['timestamp'] != null
          ? DateTime.fromMillisecondsSinceEpoch(json['timestamp'] as int)
          : DateTime.now(),
      userId: json['user_id'] as String?,
    );
  }

  /// Convert to JSON
  Map<String, dynamic> toJson() {
    return {
      'direction': direction.value,
      'confidence': confidence,
      'timestamp': timestamp.millisecondsSinceEpoch,
      if (userId != null) 'user_id': userId,
    };
  }

  /// Copy with modifications
  Command copyWith({
    CommandDirection? direction,
    double? confidence,
    DateTime? timestamp,
    String? userId,
  }) {
    return Command(
      direction: direction ?? this.direction,
      confidence: confidence ?? this.confidence,
      timestamp: timestamp ?? this.timestamp,
      userId: userId ?? this.userId,
    );
  }

  /// Check if command is emergency stop
  bool get isEmergencyStop => direction == CommandDirection.emergencyStop;

  /// Check if command is movement (not stop)
  bool get isMovement =>
      direction == CommandDirection.forward ||
      direction == CommandDirection.left ||
      direction == CommandDirection.right;

  @override
  String toString() {
    return 'Command(direction: ${direction.value}, confidence: ${confidence.toStringAsFixed(3)}, timestamp: $timestamp)';
  }

  @override
  bool operator ==(Object other) {
    if (identical(this, other)) return true;
    return other is Command &&
        other.direction == direction &&
        other.confidence == confidence &&
        other.timestamp == timestamp &&
        other.userId == userId;
  }

  @override
  int get hashCode {
    return Object.hash(direction, confidence, timestamp, userId);
  }
}
