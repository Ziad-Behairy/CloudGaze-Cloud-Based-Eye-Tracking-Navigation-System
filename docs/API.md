# CloudGaze API Documentation

This document provides complete API reference for CloudGaze Cloud Functions.

## Base URL

```
https://us-central1-[YOUR_PROJECT_ID].cloudfunctions.net
```

Replace `[YOUR_PROJECT_ID]` with your Firebase project ID.

## Authentication

All API endpoints require Firebase Authentication.

**Headers:**
```http
Authorization: Bearer [FIREBASE_ID_TOKEN]
Content-Type: application/json
```

To obtain ID token (from mobile app):
```dart
final user = FirebaseAuth.instance.currentUser;
final idToken = await user?.getIdToken();
```

---

## Endpoints

### 1. Process Gaze

Process a camera frame and detect gaze direction.

**Endpoint:** `POST /process_gaze`

**Request Body:**
```json
{
  "image": "base64_encoded_jpeg_string",
  "user_id": "firebase_user_uid",
  "device_id": "ESP32_001",
  "timestamp": 1699564800000
}
```

**Field Descriptions:**
- `image` (required): Base64-encoded JPEG image from front camera
- `user_id` (required): Firebase Authentication UID
- `device_id` (required): Target wheelchair device ID
- `timestamp` (required): Client timestamp in milliseconds since epoch

**Success Response (200 OK):**
```json
{
  "status": "success",
  "direction": "FORWARD",
  "confidence": 0.95,
  "processing_time_ms": 82,
  "timestamp": 1699564800100,
  "debug": {
    "face_detected": true,
    "num_landmarks": 478,
    "iris_detected": true
  }
}
```

**Direction Values:**
- `FORWARD`: Move straight ahead
- `LEFT`: Turn left
- `RIGHT`: Turn right
- `STOP`: Stop movement
- `EMERGENCY_STOP`: Immediate stop (high priority)

**Error Responses:**

```json
// 400 Bad Request - Invalid input
{
  "status": "error",
  "error": "Missing required field: image",
  "timestamp": 1699564800100
}

// 400 Bad Request - No face detected
{
  "status": "error",
  "error": "No face detected in image",
  "timestamp": 1699564800100
}

// 401 Unauthorized
{
  "status": "error",
  "error": "Invalid or expired authentication token",
  "timestamp": 1699564800100
}

// 403 Forbidden
{
  "status": "error",
  "error": "User does not own this device",
  "timestamp": 1699564800100
}

// 500 Internal Server Error
{
  "status": "error",
  "error": "Internal processing error",
  "timestamp": 1699564800100
}
```

**Example (cURL):**
```bash
curl -X POST \
  https://us-central1-cloudgaze-demo.cloudfunctions.net/process_gaze \
  -H "Authorization: Bearer eyJhbGciOiJSUzI1NiIsInR5cCI6IkpXVCJ9..." \
  -H "Content-Type: application/json" \
  -d '{
    "image": "/9j/4AAQSkZJRgABAQAAAQABAAD...",
    "user_id": "abc123xyz",
    "device_id": "ESP32_001",
    "timestamp": 1699564800000
  }'
```

**Example (Python):**
```python
import requests
import base64
from PIL import Image
from io import BytesIO

# Read and encode image
with open('face_image.jpg', 'rb') as f:
    image_data = f.read()
    image_b64 = base64.b64encode(image_data).decode('utf-8')

# Make request
response = requests.post(
    'https://us-central1-cloudgaze-demo.cloudfunctions.net/process_gaze',
    headers={
        'Authorization': f'Bearer {id_token}',
        'Content-Type': 'application/json'
    },
    json={
        'image': image_b64,
        'user_id': 'abc123xyz',
        'device_id': 'ESP32_001',
        'timestamp': int(time.time() * 1000)
    }
)

if response.status_code == 200:
    data = response.json()
    print(f"Direction: {data['direction']}, Confidence: {data['confidence']}")
else:
    print(f"Error: {response.json()['error']}")
```

---

### 2. Calibrate User

Create or update user calibration profile.

**Endpoint:** `POST /calibrate_user`

**Request Body:**
```json
{
  "user_id": "firebase_user_uid",
  "calibration_data": {
    "points": [
      {
        "screen_position": {"x": 0.5, "y": 0.5},
        "gaze_position": {"x": 0.52, "y": 0.48},
        "iris_left": {"x": 100, "y": 150, "z": 5},
        "iris_right": {"x": 120, "y": 150, "z": 5},
        "timestamp": 1699564800000
      }
      // ... 8 more points (total 9 points)
    ],
    "device_info": {
      "screen_width": 1080,
      "screen_height": 2400,
      "camera_distance_cm": 40
    }
  }
}
```

**Success Response (200 OK):**
```json
{
  "status": "success",
  "calibration_id": "calib_abc123_20231109_143022",
  "quality_score": 0.89,
  "storage_url": "gs://cloudgaze-demo.appspot.com/calibrations/abc123/calib_abc123_20231109_143022.json",
  "timestamp": 1699564800100
}
```

**Error Responses:**

```json
// 400 Bad Request - Insufficient points
{
  "status": "error",
  "error": "Calibration requires at least 9 points, got 5",
  "timestamp": 1699564800100
}

// 400 Bad Request - Poor quality
{
  "status": "error",
  "error": "Calibration quality too low (0.45), minimum is 0.60",
  "timestamp": 1699564800100
}
```

**Example (Dart):**
```dart
final response = await http.post(
  Uri.parse('$baseUrl/calibrate_user'),
  headers: {
    'Authorization': 'Bearer $idToken',
    'Content-Type': 'application/json',
  },
  body: jsonEncode({
    'user_id': userId,
    'calibration_data': {
      'points': calibrationPoints.map((p) => p.toJson()).toList(),
      'device_info': {
        'screen_width': MediaQuery.of(context).size.width,
        'screen_height': MediaQuery.of(context).size.height,
        'camera_distance_cm': 40,
      }
    }
  }),
);
```

---

### 3. Get Telemetry

Retrieve device telemetry data.

**Endpoint:** `GET /get_telemetry`

**Query Parameters:**
- `device_id` (required): Device identifier
- `duration_minutes` (optional): How far back to fetch data (default: 5)

**Example URL:**
```
GET /get_telemetry?device_id=ESP32_001&duration_minutes=10
```

**Success Response (200 OK):**
```json
{
  "status": "success",
  "device_id": "ESP32_001",
  "telemetry": {
    "current": {
      "speed": 750,
      "battery": 85,
      "wifi_strength": -45,
      "uptime": 3600000,
      "motor_left": 800,
      "motor_right": 800,
      "error_count": 0,
      "last_update": 1699564800000
    },
    "history": [
      {
        "timestamp": 1699564740000,
        "speed": 720,
        "battery": 86
      }
      // ... more historical data points
    ]
  },
  "timestamp": 1699564800100
}
```

**Example (JavaScript):**
```javascript
const response = await fetch(
  `${baseUrl}/get_telemetry?device_id=ESP32_001&duration_minutes=10`,
  {
    headers: {
      'Authorization': `Bearer ${idToken}`
    }
  }
);

const data = await response.json();
console.log('Battery:', data.telemetry.current.battery + '%');
```

---

### 4. Get User Profile

Retrieve user preferences and settings.

**Endpoint:** `GET /get_user_profile`

**Query Parameters:**
- `user_id` (required): Firebase user UID

**Success Response (200 OK):**
```json
{
  "status": "success",
  "user_id": "abc123xyz",
  "profile": {
    "device_id": "ESP32_001",
    "calibration_id": "calib_abc123_20231109_143022",
    "preferences": {
      "language": "en",
      "sensitivity": 0.8,
      "dwell_time": 1500,
      "speed_limit": 1000,
      "emergency_contact": "+1234567890"
    },
    "stats": {
      "total_sessions": 42,
      "total_distance_m": 12500,
      "last_session": 1699564800000
    }
  },
  "timestamp": 1699564800100
}
```

---

### 5. Update User Preferences

Update user preferences.

**Endpoint:** `POST /update_preferences`

**Request Body:**
```json
{
  "user_id": "abc123xyz",
  "preferences": {
    "language": "ar",
    "sensitivity": 0.9,
    "dwell_time": 2000,
    "speed_limit": 800
  }
}
```

**Success Response (200 OK):**
```json
{
  "status": "success",
  "message": "Preferences updated successfully",
  "timestamp": 1699564800100
}
```

---

## Rate Limits

To prevent abuse and ensure fair usage:

- **process_gaze**: 60 requests/second per user (sufficient for 30 FPS with headroom)
- **calibrate_user**: 10 requests/hour per user
- **get_telemetry**: 60 requests/minute per user
- **update_preferences**: 30 requests/hour per user

**Rate Limit Response (429 Too Many Requests):**
```json
{
  "status": "error",
  "error": "Rate limit exceeded. Try again in 5 seconds.",
  "retry_after": 5,
  "timestamp": 1699564800100
}
```

---

## Error Codes

| HTTP Status | Error Code | Description |
|-------------|-----------|-------------|
| 200 | - | Success |
| 400 | `INVALID_REQUEST` | Missing or malformed request data |
| 400 | `NO_FACE_DETECTED` | No face found in image |
| 400 | `POOR_IMAGE_QUALITY` | Image too dark, blurry, or low resolution |
| 400 | `INVALID_CALIBRATION` | Calibration data invalid or insufficient |
| 401 | `UNAUTHORIZED` | Missing or invalid authentication token |
| 403 | `FORBIDDEN` | User doesn't have permission to access resource |
| 404 | `NOT_FOUND` | Resource not found (device, user, etc.) |
| 429 | `RATE_LIMIT_EXCEEDED` | Too many requests |
| 500 | `INTERNAL_ERROR` | Server error during processing |
| 503 | `SERVICE_UNAVAILABLE` | Service temporarily unavailable |

---

## Firebase Realtime Database Structure

While not a REST API, the Firebase Realtime Database is central to CloudGaze. Here's the structure:

### Read/Write Paths

**Command Path (Cloud Function writes, ESP32 reads):**
```
/devices/{device_id}/command
{
  "direction": "FORWARD",
  "confidence": 0.95,
  "timestamp": 1699564800000,
  "user_id": "abc123xyz"
}
```

**Telemetry Path (ESP32 writes, Mobile App reads):**
```
/devices/{device_id}/telemetry
{
  "speed": 750,
  "battery": 85,
  "wifi_strength": -45,
  "uptime": 3600000,
  "motor_left": 800,
  "motor_right": 800,
  "error_count": 0,
  "last_update": 1699564800000
}
```

**User Profile Path:**
```
/users/{user_id}
{
  "device_id": "ESP32_001",
  "calibration_id": "calib_abc123_20231109",
  "preferences": { ... },
  "stats": { ... }
}
```

### Database Rules

See [SETUP.md](SETUP.md) for complete security rules configuration.

---

## WebSocket Streaming (Advanced)

For lower latency, you can use WebSockets instead of HTTP polling.

**Not yet implemented** - planned for v1.5

---

## SDK Examples

### Flutter/Dart

```dart
class CloudGazeAPI {
  final String baseUrl;
  final FirebaseAuth auth;

  CloudGazeAPI(this.baseUrl, this.auth);

  Future<Map<String, dynamic>> processGaze(
    Uint8List imageData,
    String deviceId,
  ) async {
    final user = auth.currentUser;
    if (user == null) throw Exception('User not authenticated');

    final idToken = await user.getIdToken();
    final imageB64 = base64Encode(imageData);

    final response = await http.post(
      Uri.parse('$baseUrl/process_gaze'),
      headers: {
        'Authorization': 'Bearer $idToken',
        'Content-Type': 'application/json',
      },
      body: jsonEncode({
        'image': imageB64,
        'user_id': user.uid,
        'device_id': deviceId,
        'timestamp': DateTime.now().millisecondsSinceEpoch,
      }),
    );

    if (response.statusCode == 200) {
      return jsonDecode(response.body);
    } else {
      throw Exception('API error: ${response.body}');
    }
  }
}
```

### Python

```python
import requests
import base64
import time

class CloudGazeAPI:
    def __init__(self, base_url, id_token):
        self.base_url = base_url
        self.id_token = id_token

    def process_gaze(self, image_path, user_id, device_id):
        with open(image_path, 'rb') as f:
            image_data = f.read()
            image_b64 = base64.b64encode(image_data).decode('utf-8')

        response = requests.post(
            f'{self.base_url}/process_gaze',
            headers={
                'Authorization': f'Bearer {self.id_token}',
                'Content-Type': 'application/json'
            },
            json={
                'image': image_b64,
                'user_id': user_id,
                'device_id': device_id,
                'timestamp': int(time.time() * 1000)
            }
        )

        response.raise_for_status()
        return response.json()

# Usage
api = CloudGazeAPI(
    base_url='https://us-central1-cloudgaze-demo.cloudfunctions.net',
    id_token='your_firebase_id_token'
)

result = api.process_gaze(
    image_path='test_face.jpg',
    user_id='abc123xyz',
    device_id='ESP32_001'
)

print(f"Direction: {result['direction']}")
```

---

## Monitoring & Logging

### Cloud Function Logs

View logs in Firebase Console:
1. Go to **Functions** tab
2. Click on function name (e.g., `process_gaze`)
3. Click **Logs** tab

Or use Firebase CLI:
```bash
firebase functions:log --only process_gaze
```

### Performance Monitoring

Track API performance metrics:
- **Invocations**: Total number of calls
- **Execution time**: Processing duration
- **Error rate**: Percentage of failed requests
- **Active instances**: Number of function instances running

Access via Firebase Console → **Functions** → **Details**

---

## Best Practices

1. **Optimize Image Size**: Send 640x480 JPEG at 85% quality for best balance
2. **Handle Errors Gracefully**: Always check response status and handle errors
3. **Implement Retry Logic**: Retry failed requests with exponential backoff
4. **Cache Calibration**: Don't recalibrate on every app launch
5. **Monitor Latency**: Track end-to-end latency and optimize if >200ms
6. **Batch Requests** (if needed): Group multiple frames if network is slow
7. **Use HTTPS**: Always use secure connections

---

## Support

For API issues:
- Check [TROUBLESHOOTING.md](TROUBLESHOOTING.md)
- Open GitHub issue with API endpoint, request, and response
- Include Cloud Function logs if available

---

## Changelog

### v1.0.0 (2024-01-15)
- Initial API release
- `process_gaze` endpoint
- `calibrate_user` endpoint
- `get_telemetry` endpoint

### Planned (v1.5)
- WebSocket streaming for lower latency
- Batch processing endpoint
- Historical analytics API
- Real-time monitoring webhooks
