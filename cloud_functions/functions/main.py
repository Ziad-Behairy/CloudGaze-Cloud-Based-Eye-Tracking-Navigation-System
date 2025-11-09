"""
CloudGaze Cloud Functions
Handles gaze detection and wheelchair command processing
"""

import base64
import time
import logging
from flask import jsonify
import functions_framework
from firebase_admin import credentials, initialize_app, db

# Initialize Firebase Admin SDK
# NOTE: In production, use Application Default Credentials
# For development, place serviceAccountKey.json in config/
try:
    cred = credentials.Certificate('config/serviceAccountKey.json')
    initialize_app(cred, {
        'databaseURL': 'https://YOUR_PROJECT_ID.firebaseio.com',  # TODO: Update this
        'storageBucket': 'YOUR_PROJECT_ID.appspot.com'
    })
    logging.info('[INFO] Firebase Admin SDK initialized')
except Exception as e:
    logging.error(f'[ERROR] Firebase initialization failed: {e}')
    # In production on Cloud Functions, this will use Application Default Credentials
    initialize_app()

# Import models
from models.gaze_detector import GazeDetector
from models.command_mapper import CommandMapper

# Initialize gaze detector (singleton)
gaze_detector = GazeDetector()
command_mapper = CommandMapper()

logging.basicConfig(level=logging.INFO)
logger = logging.getLogger(__name__)


@functions_framework.http
def process_gaze(request):
    """
    Process gaze detection from mobile app

    Request body:
        {
            "image": "base64_encoded_jpeg",
            "user_id": "firebase_user_uid",
            "device_id": "ESP32_device_id",
            "timestamp": 1699564800000
        }

    Response:
        {
            "status": "success",
            "direction": "FORWARD|LEFT|RIGHT|STOP",
            "confidence": 0.95,
            "processing_time_ms": 82,
            "timestamp": 1699564800100
        }
    """
    start_time = time.time()

    try:
        # CORS headers for web clients
        if request.method == 'OPTIONS':
            headers = {
                'Access-Control-Allow-Origin': '*',
                'Access-Control-Allow-Methods': 'POST',
                'Access-Control-Allow-Headers': 'Content-Type, Authorization',
                'Access-Control-Max-Age': '3600'
            }
            return ('', 204, headers)

        headers = {
            'Access-Control-Allow-Origin': '*'
        }

        # Validate request
        if not request.is_json:
            return jsonify({
                'status': 'error',
                'error': 'Invalid content type, expected application/json',
                'timestamp': int(time.time() * 1000)
            }), 400, headers

        data = request.get_json()

        # Validate required fields
        if 'image' not in data:
            return jsonify({
                'status': 'error',
                'error': 'Missing required field: image',
                'timestamp': int(time.time() * 1000)
            }), 400, headers

        if 'device_id' not in data:
            return jsonify({
                'status': 'error',
                'error': 'Missing required field: device_id',
                'timestamp': int(time.time() * 1000)
            }), 400, headers

        # Decode base64 image
        try:
            image_data = base64.b64decode(data['image'])
        except Exception as e:
            logger.error(f'Failed to decode base64 image: {e}')
            return jsonify({
                'status': 'error',
                'error': 'Invalid base64 image data',
                'timestamp': int(time.time() * 1000)
            }), 400, headers

        # Detect gaze using MediaPipe
        try:
            detection_result = gaze_detector.detect_gaze(image_data)

            if detection_result is None:
                return jsonify({
                    'status': 'error',
                    'error': 'No face detected in image',
                    'timestamp': int(time.time() * 1000)
                }), 400, headers

            # Extract gaze coordinates and confidence
            gaze_x, gaze_y, confidence = detection_result

            # Map gaze to wheelchair command
            direction = command_mapper.map_gaze_to_command(gaze_x, gaze_y)

        except Exception as e:
            logger.error(f'Gaze detection failed: {e}')
            return jsonify({
                'status': 'error',
                'error': f'Gaze processing failed: {str(e)}',
                'timestamp': int(time.time() * 1000)
            }), 500, headers

        # Write command to Firebase Realtime Database
        try:
            device_id = data['device_id']
            user_id = data.get('user_id')

            command_data = {
                'direction': direction,
                'confidence': confidence,
                'timestamp': int(time.time() * 1000),
                'user_id': user_id
            }

            # Write to /devices/{device_id}/command
            command_ref = db.reference(f'/devices/{device_id}/command')
            command_ref.set(command_data)

            logger.info(f'Command written: {direction} (confidence: {confidence:.2f})')

        except Exception as e:
            logger.error(f'Failed to write command to Firebase: {e}')
            # Don't fail the request if Firebase write fails
            # The command was still detected successfully

        # Calculate processing time
        processing_time_ms = int((time.time() - start_time) * 1000)

        # Return response
        return jsonify({
            'status': 'success',
            'direction': direction,
            'confidence': confidence,
            'processing_time_ms': processing_time_ms,
            'timestamp': int(time.time() * 1000)
        }), 200, headers

    except Exception as e:
        logger.error(f'Unexpected error in process_gaze: {e}')
        return jsonify({
            'status': 'error',
            'error': 'Internal server error',
            'timestamp': int(time.time() * 1000)
        }), 500, headers


@functions_framework.http
def calibrate_user(request):
    """
    Calibrate user gaze mapping

    Request body:
        {
            "user_id": "firebase_user_uid",
            "calibration_data": {
                "points": [
                    {
                        "screen_position": {"x": 0.5, "y": 0.5},
                        "gaze_position": {"x": 0.52, "y": 0.48},
                        ...
                    }
                ],
                "device_info": {...}
            }
        }
    """
    try:
        # CORS
        if request.method == 'OPTIONS':
            return ('', 204, {'Access-Control-Allow-Origin': '*'})

        # TODO: Implement calibration logic
        # 1. Validate calibration points
        # 2. Calculate transformation matrix
        # 3. Save calibration to Firebase Storage

        return jsonify({
            'status': 'success',
            'calibration_id': 'calib_' + str(int(time.time())),
            'message': 'Calibration not yet fully implemented'
        }), 200, {'Access-Control-Allow-Origin': '*'}

    except Exception as e:
        logger.error(f'Calibration failed: {e}')
        return jsonify({
            'status': 'error',
            'error': str(e)
        }), 500, {'Access-Control-Allow-Origin': '*'}


@functions_framework.http
def get_telemetry(request):
    """
    Get telemetry data from ESP32

    Query parameters:
        device_id: ESP32 device ID
        duration_minutes: How far back to fetch (default: 5)
    """
    try:
        # CORS
        if request.method == 'OPTIONS':
            return ('', 204, {'Access-Control-Allow-Origin': '*'})

        device_id = request.args.get('device_id')
        if not device_id:
            return jsonify({
                'status': 'error',
                'error': 'Missing device_id parameter'
            }), 400, {'Access-Control-Allow-Origin': '*'}

        # Get telemetry from Firebase
        telemetry_ref = db.reference(f'/devices/{device_id}/telemetry')
        telemetry_data = telemetry_ref.get()

        return jsonify({
            'status': 'success',
            'device_id': device_id,
            'telemetry': telemetry_data or {},
            'timestamp': int(time.time() * 1000)
        }), 200, {'Access-Control-Allow-Origin': '*'}

    except Exception as e:
        logger.error(f'Get telemetry failed: {e}')
        return jsonify({
            'status': 'error',
            'error': str(e)
        }), 500, {'Access-Control-Allow-Origin': '*'}
