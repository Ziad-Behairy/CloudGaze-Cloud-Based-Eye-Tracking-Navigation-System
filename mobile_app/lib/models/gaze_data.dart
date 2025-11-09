/// Gaze Data Model
/// Represents gaze detection data from eye tracking
class GazeData {
  final double x; // Normalized X coordinate (0.0 - 1.0)
  final double y; // Normalized Y coordinate (0.0 - 1.0)
  final double confidence; // Confidence score (0.0 - 1.0)
  final DateTime timestamp;

  const GazeData({
    required this.x,
    required this.y,
    required this.confidence,
    required this.timestamp,
  });

  /// Create from JSON (from Cloud Function response)
  factory GazeData.fromJson(Map<String, dynamic> json) {
    return GazeData(
      x: (json['x'] as num?)?.toDouble() ?? 0.5,
      y: (json['y'] as num?)?.toDouble() ?? 0.5,
      confidence: (json['confidence'] as num?)?.toDouble() ?? 0.0,
      timestamp: json['timestamp'] != null
          ? DateTime.fromMillisecondsSinceEpoch(json['timestamp'] as int)
          : DateTime.now(),
    );
  }

  /// Convert to JSON
  Map<String, dynamic> toJson() {
    return {
      'x': x,
      'y': y,
      'confidence': confidence,
      'timestamp': timestamp.millisecondsSinceEpoch,
    };
  }

  /// Copy with modifications
  GazeData copyWith({
    double? x,
    double? y,
    double? confidence,
    DateTime? timestamp,
  }) {
    return GazeData(
      x: x ?? this.x,
      y: y ?? this.y,
      confidence: confidence ?? this.confidence,
      timestamp: timestamp ?? this.timestamp,
    );
  }

  @override
  String toString() {
    return 'GazeData(x: ${x.toStringAsFixed(3)}, y: ${y.toStringAsFixed(3)}, '
        'confidence: ${confidence.toStringAsFixed(3)}, timestamp: $timestamp)';
  }

  @override
  bool operator ==(Object other) {
    if (identical(this, other)) return true;
    return other is GazeData &&
        other.x == x &&
        other.y == y &&
        other.confidence == confidence &&
        other.timestamp == timestamp;
  }

  @override
  int get hashCode {
    return Object.hash(x, y, confidence, timestamp);
  }
}
