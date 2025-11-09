import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:camera/camera.dart';
import 'dart:async';

import '../services/camera_service.dart';
import '../services/firebase_service.dart';
import '../services/command_service.dart';
import '../models/command.dart';

class HomeScreen extends StatefulWidget {
  const HomeScreen({super.key});

  @override
  State<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends State<HomeScreen> {
  bool _isInitialized = false;
  bool _isTracking = false;
  Timer? _gazeProcessingTimer;

  String _currentDirection = 'STOP';
  double _currentConfidence = 0.0;
  String _connectionStatus = 'Disconnected';

  @override
  void initState() {
    super.initState();
    _initializeCamera();
  }

  Future<void> _initializeCamera() async {
    try {
      final cameraService = context.read<CameraService>();
      await cameraService.initialize();

      setState(() {
        _isInitialized = true;
        _connectionStatus = 'Connected';
      });
    } catch (e) {
      print('[ERROR] Camera initialization failed: $e');
      _showError('Failed to initialize camera: $e');
    }
  }

  void _startTracking() {
    setState(() => _isTracking = true);

    // Start processing gaze at ~10 Hz (every 100ms)
    // Adjust frequency based on performance
    _gazeProcessingTimer = Timer.periodic(
      const Duration(milliseconds: 100),
      (timer) => _processGazeFrame(),
    );
  }

  void _stopTracking() {
    setState(() => _isTracking = false);

    _gazeProcessingTimer?.cancel();
    _gazeProcessingTimer = null;

    // Send stop command
    _sendStopCommand();
  }

  Future<void> _processGazeFrame() async {
    try {
      final cameraService = context.read<CameraService>();
      final firebaseService = context.read<FirebaseService>();
      final commandService = context.read<CommandService>();

      // Capture and process frame
      final imageBase64 = await cameraService.captureAndProcessFrame();
      if (imageBase64 == null) return;

      // Get device ID
      final deviceId = await commandService.getDeviceId();

      // Send to Cloud Function for gaze processing
      final result = await firebaseService.processGaze(
        imageBase64: imageBase64,
        deviceId: deviceId,
      );

      if (result['status'] == 'success') {
        final direction = result['direction'] as String;
        final confidence = (result['confidence'] as num).toDouble();

        setState(() {
          _currentDirection = direction;
          _currentConfidence = confidence;
        });

        // Create and send command
        final command = Command(
          direction: CommandDirection.fromString(direction),
          confidence: confidence,
          timestamp: DateTime.now(),
          userId: firebaseService.currentUserId,
        );

        await commandService.sendCommand(command);
      }
    } catch (e) {
      print('[ERROR] Gaze processing failed: $e');
      // Don't stop tracking on error, just skip this frame
    }
  }

  Future<void> _sendStopCommand() async {
    try {
      final commandService = context.read<CommandService>();
      await commandService.stop();
    } catch (e) {
      print('[ERROR] Stop command failed: $e');
    }
  }

  Future<void> _emergencyStop() async {
    try {
      // Stop tracking
      _stopTracking();

      // Send emergency stop
      final commandService = context.read<CommandService>();
      await commandService.emergencyStop();

      _showMessage('Emergency stop executed');
    } catch (e) {
      print('[ERROR] Emergency stop failed: $e');
      _showError('Emergency stop failed: $e');
    }
  }

  void _showError(String message) {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(message),
        backgroundColor: Colors.red,
      ),
    );
  }

  void _showMessage(String message) {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(content: Text(message)),
    );
  }

  @override
  void dispose() {
    _gazeProcessingTimer?.cancel();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final cameraService = context.watch<CameraService>();

    return Scaffold(
      appBar: AppBar(
        title: const Text('CloudGaze Control'),
        actions: [
          // Connection status indicator
          Padding(
            padding: const EdgeInsets.all(8.0),
            child: Center(
              child: Container(
                padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
                decoration: BoxDecoration(
                  color: _connectionStatus == 'Connected'
                      ? Colors.green
                      : Colors.red,
                  borderRadius: BorderRadius.circular(12),
                ),
                child: Text(
                  _connectionStatus,
                  style: const TextStyle(color: Colors.white, fontSize: 12),
                ),
              ),
            ),
          ),
          IconButton(
            icon: const Icon(Icons.settings),
            onPressed: () {
              Navigator.pushNamed(context, '/settings');
            },
          ),
        ],
      ),
      body: _isInitialized
          ? Column(
              children: [
                // Camera Preview
                Expanded(
                  flex: 3,
                  child: Stack(
                    children: [
                      // Camera view
                      if (cameraService.controller != null &&
                          cameraService.isInitialized)
                        CameraPreview(cameraService.controller!),

                      // Gaze overlay (optional - show detected gaze position)
                      if (_isTracking)
                        Positioned.fill(
                          child: CustomPaint(
                            painter: GazeOverlayPainter(
                              direction: _currentDirection,
                              confidence: _currentConfidence,
                            ),
                          ),
                        ),

                      // Direction indicator
                      Positioned(
                        top: 16,
                        left: 16,
                        child: Container(
                          padding: const EdgeInsets.all(12),
                          decoration: BoxDecoration(
                            color: Colors.black54,
                            borderRadius: BorderRadius.circular(8),
                          ),
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                'Direction: $_currentDirection',
                                style: const TextStyle(
                                  color: Colors.white,
                                  fontWeight: FontWeight.bold,
                                ),
                              ),
                              Text(
                                'Confidence: ${(_currentConfidence * 100).toStringAsFixed(1)}%',
                                style: const TextStyle(color: Colors.white),
                              ),
                            ],
                          ),
                        ),
                      ),
                    ],
                  ),
                ),

                // Control Panel
                Expanded(
                  flex: 2,
                  child: Container(
                    color: Theme.of(context).cardColor,
                    padding: const EdgeInsets.all(16),
                    child: Column(
                      mainAxisAlignment: MainAxisAlignment.spaceEvenly,
                      children: [
                        // Start/Stop Tracking Button
                        ElevatedButton.icon(
                          onPressed: _isTracking ? _stopTracking : _startTracking,
                          icon: Icon(_isTracking ? Icons.stop : Icons.play_arrow),
                          label: Text(_isTracking ? 'Stop Tracking' : 'Start Tracking'),
                          style: ElevatedButton.styleFrom(
                            padding: const EdgeInsets.symmetric(
                              horizontal: 32,
                              vertical: 16,
                            ),
                            backgroundColor: _isTracking ? Colors.orange : Colors.blue,
                          ),
                        ),

                        // Emergency Stop Button
                        SizedBox(
                          width: double.infinity,
                          height: 80,
                          child: ElevatedButton(
                            onPressed: _emergencyStop,
                            style: ElevatedButton.styleFrom(
                              backgroundColor: Colors.red,
                              foregroundColor: Colors.white,
                            ),
                            child: const Column(
                              mainAxisAlignment: MainAxisAlignment.center,
                              children: [
                                Icon(Icons.warning, size: 32),
                                SizedBox(height: 8),
                                Text(
                                  'EMERGENCY STOP',
                                  style: TextStyle(
                                    fontSize: 20,
                                    fontWeight: FontWeight.bold,
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ),

                        // Quick Actions
                        Row(
                          mainAxisAlignment: MainAxisAlignment.spaceEvenly,
                          children: [
                            ElevatedButton(
                              onPressed: () {
                                Navigator.pushNamed(context, '/calibration');
                              },
                              child: const Text('Calibration'),
                            ),
                            ElevatedButton(
                              onPressed: () {
                                Navigator.pushNamed(context, '/dashboard');
                              },
                              child: const Text('Dashboard'),
                            ),
                          ],
                        ),
                      ],
                    ),
                  ),
                ),
              ],
            )
          : const Center(
              child: CircularProgressIndicator(),
            ),
    );
  }
}

/// Custom painter for gaze overlay
class GazeOverlayPainter extends CustomPainter {
  final String direction;
  final double confidence;

  GazeOverlayPainter({
    required this.direction,
    required this.confidence,
  });

  @override
  void paint(Canvas canvas, Size size) {
    if (confidence < 0.5) return; // Don't draw if confidence is too low

    final paint = Paint()
      ..color = Colors.green.withOpacity(0.3)
      ..style = PaintingStyle.fill;

    final center = Offset(size.width / 2, size.height / 2);
    final radius = 40.0;

    Offset gazeCenter = center;

    // Adjust position based on direction
    switch (direction) {
      case 'FORWARD':
        // Center
        break;
      case 'LEFT':
        gazeCenter = Offset(center.dx - 100, center.dy);
        break;
      case 'RIGHT':
        gazeCenter = Offset(center.dx + 100, center.dy);
        break;
    }

    // Draw gaze indicator
    canvas.drawCircle(gazeCenter, radius, paint);

    // Draw border
    final borderPaint = Paint()
      ..color = Colors.green
      ..style = PaintingStyle.stroke
      ..strokeWidth = 3;
    canvas.drawCircle(gazeCenter, radius, borderPaint);
  }

  @override
  bool shouldRepaint(GazeOverlayPainter oldDelegate) {
    return oldDelegate.direction != direction ||
        oldDelegate.confidence != confidence;
  }
}
