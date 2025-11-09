import 'dart:convert';
import 'dart:typed_data';
import 'package:camera/camera.dart';
import 'package:image/image.dart' as img;

import '../config/firebase_config.dart';

/// Camera Service
/// Handles camera initialization, frame capture, and image processing
class CameraService {
  CameraController? _controller;
  bool _isInitialized = false;
  bool _isProcessing = false;

  /// Get camera controller
  CameraController? get controller => _controller;

  /// Check if camera is initialized
  bool get isInitialized => _isInitialized;

  /// Initialize camera
  Future<void> initialize() async {
    try {
      // Get available cameras
      final cameras = await availableCameras();

      // Find front camera
      final frontCamera = cameras.firstWhere(
        (camera) => camera.lensDirection == CameraLensDirection.front,
        orElse: () => cameras.first,
      );

      // Initialize camera controller
      _controller = CameraController(
        frontCamera,
        ResolutionPreset.medium, // Good balance of quality and performance
        enableAudio: false,
        imageFormatGroup: ImageFormatGroup.jpeg,
      );

      await _controller!.initialize();
      _isInitialized = true;

      print('[INFO] Camera initialized: ${frontCamera.name}');
    } catch (e) {
      print('[ERROR] Camera initialization failed: $e');
      rethrow;
    }
  }

  /// Start camera preview
  Future<void> startPreview() async {
    if (_controller != null && _controller!.value.isInitialized) {
      await _controller!.startImageStream((CameraImage image) {
        // Image stream handled separately by capture method
      });
    }
  }

  /// Stop camera preview
  Future<void> stopPreview() async {
    if (_controller != null && _controller!.value.isStreamingImages) {
      await _controller!.stopImageStream();
    }
  }

  /// Capture a single frame and process it
  /// Returns base64-encoded JPEG image
  Future<String?> captureAndProcessFrame() async {
    if (!_isInitialized || _controller == null || _isProcessing) {
      return null;
    }

    try {
      _isProcessing = true;

      // Capture image
      final XFile imageFile = await _controller!.takePicture();

      // Read image bytes
      final Uint8List imageBytes = await imageFile.readAsBytes();

      // Decode image
      img.Image? image = img.decodeImage(imageBytes);
      if (image == null) {
        print('[ERROR] Failed to decode image');
        return null;
      }

      // Resize image to target dimensions
      img.Image resized = img.copyResize(
        image,
        width: FirebaseConfig.imageMaxWidth,
        height: FirebaseConfig.imageMaxHeight,
      );

      // Encode to JPEG with quality setting
      List<int> jpeg = img.encodeJpg(resized, quality: FirebaseConfig.imageQuality);

      // Convert to base64
      String base64Image = base64Encode(jpeg);

      return base64Image;
    } catch (e) {
      print('[ERROR] captureAndProcessFrame failed: $e');
      return null;
    } finally {
      _isProcessing = false;
    }
  }

  /// Dispose camera resources
  Future<void> dispose() async {
    await _controller?.dispose();
    _controller = null;
    _isInitialized = false;
  }
}
