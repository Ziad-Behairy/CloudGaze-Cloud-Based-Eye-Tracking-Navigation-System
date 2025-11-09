# CloudGaze System Architecture

This document provides a comprehensive overview of the CloudGaze system architecture, including component design, data flow, communication protocols, and technical implementation details.

## Table of Contents

- [System Overview](#system-overview)
- [Component Architecture](#component-architecture)
- [Data Flow](#data-flow)
- [Communication Protocols](#communication-protocols)
- [Latency Analysis](#latency-analysis)
- [Scalability Considerations](#scalability-considerations)
- [Security Architecture](#security-architecture)
- [Error Handling & Fault Tolerance](#error-handling--fault-tolerance)

---

## System Overview

CloudGaze is a distributed system composed of four main components:

```
┌──────────────┐     ┌──────────────┐     ┌──────────────┐     ┌──────────────┐
│              │     │              │     │              │     │              │
│  Mobile App  │────▶│   Cloud      │────▶│   Firebase   │────▶│     ESP32    │
│  (Flutter)   │     │  Functions   │     │   RTDB       │     │  Controller  │
│              │     │  (Python)    │     │              │     │              │
└──────────────┘     └──────────────┘     └──────────────┘     └──────┬───────┘
                                                                       │
                                                                       ▼
                                                                ┌──────────────┐
                                                                │   Hoverboard │
                                                                │    Motors    │
                                                                └──────────────┘
```

### Design Principles

1. **Cloud-First**: Offload compute-intensive ML processing to the cloud
2. **Real-Time**: Sub-200ms end-to-end latency for responsive control
3. **Fault-Tolerant**: Graceful degradation and automatic recovery
4. **Secure**: Authentication, encryption, and access control throughout
5. **Scalable**: Support for multiple concurrent users
6. **Modular**: Components can be upgraded/replaced independently

---

## Component Architecture

### 1. Mobile Application (Flutter)

**Role**: User interface, camera capture, and initial data preprocessing

**Architecture**:
```
mobile_app/
├── Presentation Layer (UI)
│   ├── Screens (Home, Calibration, Settings, Dashboard)
│   └── Widgets (Gaze Overlay, Command Buttons, Status Indicators)
│
├── Business Logic Layer
│   ├── State Management (Provider)
│   ├── Services (Camera, Firebase, Command)
│   └── Models (GazeData, Command, UserProfile)
│
└── Data Layer
    ├── Firebase Client (Auth, RTDB, Storage)
    ├── Local Storage (SharedPreferences)
    └── Image Processing (Compression, Encoding)
```

**Key Responsibilities**:
- **Video Capture**: 30 FPS from front camera (640x480 resolution)
- **Image Preprocessing**:
  - Downscale to optimize bandwidth
  - Compress as JPEG (quality 85)
  - Base64 encode for HTTP transport
- **UI Rendering**:
  - Real-time gaze overlay
  - Emergency stop button (always visible)
  - Connection status indicator
  - Telemetry display
- **Authentication**: Firebase Auth (email/password, Google Sign-In)
- **Local State**: User preferences, calibration data cache
- **Telemetry Monitoring**: Real-time updates from Firebase RTDB

**Technology Stack**:
- **Framework**: Flutter 3.16+ (Dart)
- **State Management**: Provider 6.1.0
- **Camera**: camera plugin 0.10.5
- **Firebase**: firebase_core 2.24.0, firebase_database 10.4.0
- **Image Processing**: image 4.1.0

**Performance Targets**:
- Camera frame capture: 30 FPS
- Image compression time: <30ms per frame
- UI render time: 60 FPS (16.67ms per frame)
- Network request time: <100ms (with good connection)

---

### 2. Cloud Functions (Firebase)

**Role**: Real-time gaze detection and command mapping using MediaPipe

**Architecture**:
```
cloud_functions/functions/
├── API Layer (Flask/Firebase Functions)
│   ├── process_gaze() - Main gaze processing endpoint
│   ├── calibrate_user() - User calibration
│   └── get_telemetry() - Telemetry retrieval
│
├── ML Processing Layer
│   ├── GazeDetector (MediaPipe Face Mesh)
│   ├── CommandMapper (Gaze → Command logic)
│   └── CalibrationManager (Per-user calibration)
│
└── Data Access Layer
    ├── Firebase Admin SDK (RTDB, Storage)
    ├── User Profile Cache
    └── Logging & Monitoring
```

**Key Responsibilities**:
- **Face Detection**: MediaPipe Face Mesh (478 landmarks)
- **Iris Tracking**:
  - Left iris: landmarks 468-473
  - Right iris: landmarks 473-478
  - Extract 3D iris center position
- **Gaze Vector Calculation**:
  ```python
  # Simplified gaze calculation
  iris_center = (left_iris_center + right_iris_center) / 2
  eye_center = (left_eye_corner + right_eye_corner) / 2
  gaze_vector = iris_center - eye_center

  # Map to direction based on vector magnitude and angle
  if abs(gaze_vector.x) < threshold and abs(gaze_vector.y) < threshold:
      direction = "FORWARD"
  elif gaze_vector.x < -threshold:
      direction = "LEFT"
  elif gaze_vector.x > threshold:
      direction = "RIGHT"
  else:
      direction = "STOP"
  ```
- **Dwell-Time Logic**:
  - Track gaze direction over time
  - Command only confirmed after 1.5 seconds of consistent gaze
  - Prevents accidental triggers
- **Command Output**:
  - Direction: `FORWARD`, `LEFT`, `RIGHT`, `STOP`, `EMERGENCY_STOP`
  - Confidence score: 0.0 - 1.0
  - Timestamp: Milliseconds since epoch
- **Firebase Write**: Update `/devices/{device_id}/command` node

**Technology Stack**:
- **Runtime**: Python 3.11 (Firebase Functions 2nd gen)
- **ML Framework**: MediaPipe 0.10.9
- **Computer Vision**: OpenCV 4.8.1
- **Linear Algebra**: NumPy 1.24.0
- **API Framework**: Flask 3.0.0
- **Backend**: Firebase Admin SDK 6.3.0

**Performance Optimization**:
1. **Model Caching**: Load MediaPipe model once, reuse across invocations
2. **Image Downscaling**: Process 640x480 instead of full resolution
3. **Early Exit**: Skip processing if no face detected
4. **Batch Processing**: Process multiple frames if queue builds up
5. **Warm Instances**: Keep 1-2 instances warm to avoid cold starts

**Performance Targets**:
- Face mesh detection: <60ms
- Gaze calculation: <10ms
- Firebase write: <20ms
- **Total processing time**: <100ms (target), <150ms (acceptable)

---

### 3. Firebase Realtime Database

**Role**: Real-time data synchronization hub

**Database Schema**:
```json
{
  "devices": {
    "ESP32_ABC123": {
      "command": {
        "direction": "FORWARD",
        "confidence": 0.95,
        "timestamp": 1699564800000,
        "user_id": "user123"
      },
      "telemetry": {
        "speed": 750,
        "battery": 85,
        "wifi_strength": -45,
        "uptime": 3600000,
        "last_update": 1699564800000,
        "motor_left": 800,
        "motor_right": 800,
        "error_count": 0
      },
      "status": "online",
      "last_heartbeat": 1699564800000
    }
  },
  "users": {
    "user123": {
      "device_id": "ESP32_ABC123",
      "calibration_id": "calib_xyz_20231109",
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
    }
  },
  "sessions": {
    "session_abc": {
      "user_id": "user123",
      "device_id": "ESP32_ABC123",
      "start_time": 1699561200000,
      "end_time": 1699564800000,
      "duration_ms": 3600000,
      "commands_issued": 142,
      "avg_confidence": 0.93,
      "errors": []
    }
  }
}
```

**Security Rules**:
```json
{
  "rules": {
    "devices": {
      "$device_id": {
        ".read": "auth != null && (
          root.child('users').child(auth.uid).child('device_id').val() == $device_id
        )",
        "command": {
          ".write": "auth != null && (
            root.child('users').child(auth.uid).child('device_id').val() == $device_id
          )"
        },
        "telemetry": {
          ".write": "auth != null"
        }
      }
    },
    "users": {
      "$user_id": {
        ".read": "auth != null && auth.uid == $user_id",
        ".write": "auth != null && auth.uid == $user_id"
      }
    }
  }
}
```

**Data Flow Patterns**:
1. **Command Flow**: Cloud Functions → RTDB → ESP32 (stream listener)
2. **Telemetry Flow**: ESP32 → RTDB → Mobile App (stream listener)
3. **Calibration Flow**: Mobile App → Cloud Functions → Firebase Storage

---

### 4. ESP32 Microcontroller

**Role**: Bridge between cloud and physical wheelchair motors

**Architecture**:
```
esp32_controller/src/
├── Main Loop
│   ├── WiFi Connection Manager
│   ├── Firebase Stream Listener
│   └── Watchdog Timer
│
├── Motor Control Module
│   ├── Command Executor
│   ├── Speed Ramping (smooth acceleration)
│   └── Emergency Stop Handler
│
├── UART Protocol Module
│   ├── Packet Builder
│   ├── Checksum Calculator
│   └── Serial TX/RX
│
└── Telemetry Module
    ├── Data Collector (speed, battery, WiFi)
    ├── Firebase Uploader
    └── Error Logger
```

**Key Responsibilities**:
- **WiFi Management**:
  - Auto-connect on boot
  - Auto-reconnect if connection lost
  - LED status indicator (blinking = connecting, solid = connected)
- **Firebase Stream**:
  - Listen to `/devices/{device_id}/command` path
  - React to changes in real-time (<50ms typical)
  - Handle connection interruptions gracefully
- **Command Execution**:
  ```cpp
  void executeCommand(String direction) {
      if (direction == "FORWARD") {
          setMotorSpeeds(800, 800);
      } else if (direction == "LEFT") {
          setMotorSpeeds(400, 800);  // Slower left motor
      } else if (direction == "RIGHT") {
          setMotorSpeeds(800, 400);  // Slower right motor
      } else if (direction == "STOP" || direction == "EMERGENCY_STOP") {
          setMotorSpeeds(0, 0);
      }
      lastCommandTime = millis();
  }
  ```
- **Watchdog Timer**:
  - If no command received for 5 seconds → automatic stop
  - Prevents runaway wheelchair if connection lost
- **Telemetry Upload**:
  - Every 1 second, upload current status to Firebase
  - Battery level, WiFi strength, speed, uptime, errors
- **UART Communication**:
  - Send motor commands to hoverboard ESC
  - 115200 baud rate
  - Custom packet protocol (see below)

**Technology Stack**:
- **Microcontroller**: ESP32-DevKitC (dual-core 240 MHz, 520 KB RAM)
- **Framework**: Arduino/PlatformIO
- **WiFi**: Built-in 802.11 b/g/n
- **Firebase Client**: Firebase ESP32 Client 4.3.0
- **UART**: HardwareSerial (built-in)

**Pin Configuration**:
```cpp
#define MOTOR_TX_PIN    17  // TX to hoverboard
#define MOTOR_RX_PIN    16  // RX from hoverboard (optional)
#define LED_PIN         2   // Status LED (built-in)
#define EMERGENCY_PIN   4   // Physical emergency stop button (optional)
```

**Performance Targets**:
- Firebase stream latency: <50ms
- Command execution time: <10ms
- UART transmission time: <5ms
- Watchdog interval: 5000ms
- Telemetry upload: Every 1000ms

---

### 5. Hoverboard Motors

**Role**: Physical propulsion system

**Specifications**:
- **Motor Type**: Brushless DC (BLDC)
- **ESC**: Built-in electronic speed controller (hoverboard board)
- **Control**: UART serial communication (115200 baud)
- **Steering**: Differential (independent left/right speed control)
- **Power**: 36V battery (typical), 350W per motor
- **Speed Range**: -1000 to +1000 (arbitrary units)

**UART Protocol**:

*Note: Protocol varies by hoverboard firmware. This is a common format.*

**Packet Structure** (10 bytes):
```
┌──────┬──────┬──────┬──────┬──────┬──────┬──────┬──────┬──────┬──────┐
│ 0x02 │ CMD  │ SPD_H│ SPD_L│ STR_H│ STR_L│ CHK_H│ CHK_L│ 0x0D │ 0x0A │
└──────┴──────┴──────┴──────┴──────┴──────┴──────┴──────┴──────┴──────┘
  START  TYPE   SPEED (16-bit)  STEER (16-bit)  CHECKSUM    END BYTES
```

**Field Descriptions**:
- `START`: Start byte (0x02 or 0x03 depending on firmware)
- `CMD`: Command type (0x01 for speed control)
- `SPD`: Speed value, 16-bit signed integer (-1000 to +1000)
- `STR`: Steer value, 16-bit signed integer (-1000 to +1000)
- `CHK`: Checksum (XOR of all previous bytes, or CRC16)
- `END`: End bytes (0x0D 0x0A or 0x0A 0x0D)

**Example C++ Implementation**:
```cpp
void sendMotorCommand(int16_t speed, int16_t steer) {
    uint8_t packet[10];

    packet[0] = 0x02;  // START
    packet[1] = 0x01;  // CMD (speed control)
    packet[2] = (speed >> 8) & 0xFF;   // SPD_H
    packet[3] = speed & 0xFF;          // SPD_L
    packet[4] = (steer >> 8) & 0xFF;   // STR_H
    packet[5] = steer & 0xFF;          // STR_L

    // Calculate checksum (XOR)
    uint16_t checksum = 0;
    for (int i = 0; i < 6; i++) {
        checksum ^= packet[i];
    }
    packet[6] = (checksum >> 8) & 0xFF;  // CHK_H
    packet[7] = checksum & 0xFF;         // CHK_L
    packet[8] = 0x0D;  // END1
    packet[9] = 0x0A;  // END2

    Serial2.write(packet, 10);
}

// Convert direction to differential speeds
void executeDirection(String dir) {
    if (dir == "FORWARD") {
        sendMotorCommand(800, 0);  // Both forward
    } else if (dir == "LEFT") {
        sendMotorCommand(600, -400);  // Turn left
    } else if (dir == "RIGHT") {
        sendMotorCommand(600, 400);   // Turn right
    } else {
        sendMotorCommand(0, 0);  // Stop
    }
}
```

---

## Data Flow

### End-to-End Flow (Normal Operation)

```
┌──────────────────────────────────────────────────────────────────────────────┐
│                          Complete Data Flow Pipeline                          │
└──────────────────────────────────────────────────────────────────────────────┘

1. CAPTURE (Mobile App)
   │
   ├─ Camera captures frame (30 FPS)
   ├─ Downscale to 640x480
   ├─ Compress to JPEG (quality 85)
   ├─ Base64 encode
   │  Time: ~30ms
   │
   ▼

2. TRANSMIT (Mobile → Cloud)
   │
   ├─ HTTPS POST request to Cloud Function
   ├─ Payload: { image: base64, user_id: "...", timestamp: ... }
   │  Time: ~50ms (depends on network)
   │
   ▼

3. PROCESS (Cloud Functions)
   │
   ├─ Decode base64 → image bytes
   ├─ MediaPipe Face Mesh detection (478 landmarks)
   ├─ Extract iris positions (landmarks 468-478)
   ├─ Calculate gaze vector
   ├─ Map to direction (FORWARD/LEFT/RIGHT/STOP)
   ├─ Apply dwell-time logic (1.5s threshold)
   ├─ Generate command with confidence score
   │  Time: ~80ms
   │
   ▼

4. WRITE (Cloud → Firebase RTDB)
   │
   ├─ Update /devices/{device_id}/command node
   ├─ Payload: { direction: "FORWARD", confidence: 0.95, timestamp: ... }
   │  Time: ~20ms
   │
   ▼

5. STREAM (Firebase → ESP32)
   │
   ├─ ESP32 stream listener detects change
   ├─ Retrieve new command from RTDB
   │  Time: ~30ms (WebSocket notification)
   │
   ▼

6. EXECUTE (ESP32)
   │
   ├─ Parse command direction
   ├─ Map to motor speeds (differential steering)
   ├─ Build UART packet
   ├─ Send to hoverboard ESC
   │  Time: ~10ms
   │
   ▼

7. MOVE (Hoverboard Motors)
   │
   ├─ ESC receives UART command
   ├─ Motors accelerate to target speed
   │  Time: ~50ms (motor response)
   │
   ▼

8. FEEDBACK (Telemetry Loop)
   │
   ├─ ESP32 reads motor status (optional, depends on ESC)
   ├─ Collect telemetry (speed, battery, WiFi)
   ├─ Upload to Firebase RTDB every 1 second
   ├─ Mobile app displays real-time status
   │
   └─ Continuous monitoring

┌────────────────────────────────────────────────────────────────┐
│ TOTAL END-TO-END LATENCY                                       │
│ Capture (30ms) + Transmit (50ms) + Process (80ms) +           │
│ Write (20ms) + Stream (30ms) + Execute (10ms) + Move (50ms)   │
│ = ~270ms (worst case)                                          │
│ = ~150ms (typical with good network)                          │
└────────────────────────────────────────────────────────────────┘
```

### Telemetry Flow (Monitoring)

```
ESP32 ──(every 1s)──▶ Firebase RTDB ──(stream)──▶ Mobile App
                           │
                           └──▶ Web Dashboard (optional)

Telemetry Data:
{
  "speed": 750,              // Current speed
  "battery": 85,             // Battery percentage
  "wifi_strength": -45,      // WiFi RSSI (dBm)
  "uptime": 3600000,         // Milliseconds since boot
  "motor_left": 800,         // Left motor speed
  "motor_right": 800,        // Right motor speed
  "error_count": 0,          // Cumulative errors
  "last_update": 1699564800000
}
```

### Calibration Flow

```
1. Mobile App: User taps calibration points (9 positions on screen)
   │
   ▼
2. Mobile App: Capture gaze data for each point
   {
     point: { x: 0.5, y: 0.5 },  // Screen coordinates (normalized)
     gaze: { x: 0.52, y: 0.48 }, // Detected gaze (raw)
     iris_left: { x: ..., y: ..., z: ... },
     iris_right: { x: ..., y: ..., z: ... }
   }
   │
   ▼
3. Mobile App → Cloud Function: calibrate_user(calibration_data)
   │
   ▼
4. Cloud Function: Calculate transformation matrix
   - Map raw gaze coordinates to screen coordinates
   - Fit polynomial or linear model
   - Generate calibration profile
   │
   ▼
5. Cloud Function → Firebase Storage: Save calibration
   /calibrations/{user_id}_{timestamp}.json
   │
   ▼
6. Update user profile in RTDB
   /users/{user_id}/calibration_id = "calib_xyz_20231109"
   │
   ▼
7. Future gaze processing uses this calibration profile
```

---

## Communication Protocols

### 1. Mobile App ↔ Cloud Functions

**Protocol**: HTTPS (REST-like)

**Endpoint**: `process_gaze`

**Request**:
```http
POST /process_gaze HTTP/1.1
Host: us-central1-cloudgaze-12345.cloudfunctions.net
Content-Type: application/json
Authorization: Bearer {firebase_id_token}

{
  "image": "base64_encoded_jpeg_string...",
  "user_id": "user123",
  "timestamp": 1699564800000,
  "device_id": "ESP32_ABC123"
}
```

**Response** (Success):
```http
HTTP/1.1 200 OK
Content-Type: application/json

{
  "status": "success",
  "direction": "FORWARD",
  "confidence": 0.95,
  "processing_time_ms": 82,
  "timestamp": 1699564800100
}
```

**Response** (Error):
```http
HTTP/1.1 400 Bad Request
Content-Type: application/json

{
  "status": "error",
  "error": "No face detected in image",
  "timestamp": 1699564800100
}
```

---

### 2. Cloud Functions ↔ Firebase RTDB

**Protocol**: Firebase Admin SDK (REST over HTTPS)

**Write Operation**:
```python
from firebase_admin import db

ref = db.reference(f'/devices/{device_id}/command')
ref.set({
    'direction': 'FORWARD',
    'confidence': 0.95,
    'timestamp': int(time.time() * 1000),
    'user_id': user_id
})
```

---

### 3. ESP32 ↔ Firebase RTDB

**Protocol**: WebSocket (Firebase Realtime Database streaming)

**Stream Listener**:
```cpp
#include <FirebaseESP32.h>

FirebaseData stream;

void setup() {
    // Setup Firebase stream
    Firebase.beginStream(stream, "/devices/ESP32_ABC123/command");
    Firebase.setStreamCallback(stream, streamCallback, streamTimeoutCallback);
}

void streamCallback(StreamData data) {
    if (data.dataType() == "json") {
        FirebaseJson json = data.jsonObject();
        String direction;
        json.get("direction", direction);

        // Execute command
        executeCommand(direction);
    }
}

void streamTimeoutCallback(bool timeout) {
    if (timeout) {
        Serial.println("Stream timeout, reconnecting...");
        Firebase.beginStream(stream, "/devices/ESP32_ABC123/command");
    }
}
```

---

### 4. ESP32 ↔ Hoverboard Motors

**Protocol**: UART Serial (Custom binary protocol)

**Configuration**:
- Baud rate: 115200
- Data bits: 8
- Parity: None
- Stop bits: 1

**See section "5. Hoverboard Motors" above for packet format**

---

## Latency Analysis

### Breakdown by Component

| Stage | Component | Typical | Target | Max Acceptable |
|-------|-----------|---------|--------|----------------|
| 1. Capture | Mobile App | 30ms | <35ms | 50ms |
| 2. Compress | Mobile App | 20ms | <30ms | 40ms |
| 3. Network Upload | Mobile → Cloud | 50ms | <80ms | 150ms |
| 4. Face Detection | Cloud Function | 60ms | <70ms | 100ms |
| 5. Gaze Calculation | Cloud Function | 10ms | <15ms | 20ms |
| 6. DB Write | Cloud → Firebase | 20ms | <30ms | 50ms |
| 7. Stream Notify | Firebase → ESP32 | 30ms | <50ms | 100ms |
| 8. Command Execute | ESP32 | 10ms | <15ms | 20ms |
| 9. Motor Response | Hoverboard | 50ms | <80ms | 150ms |
| **TOTAL** | **End-to-End** | **280ms** | **<405ms** | **680ms** |

### Optimization Strategies

1. **Reduce Image Size**: 640x480 is a good balance (smaller = faster but less accurate)
2. **Use WiFi 5GHz**: Lower latency than 2.4GHz
3. **Firebase Region**: Deploy functions in region closest to users
4. **Warm Functions**: Keep Cloud Function instances warm (min instances = 1)
5. **Local Processing** (Future): Run MediaPipe on-device with TensorFlow Lite
6. **Predictive Commands** (Future): Predict next command based on patterns

---

## Scalability Considerations

### Current Architecture (Single User)

- Mobile App: 1 user
- Cloud Function: Processes ~30 requests/sec (30 FPS)
- Firebase RTDB: 1 device stream
- ESP32: 1 wheelchair

**Cost**: ~$5-10/month (Firebase free tier covers most usage)

### Multi-User Scaling

**Horizontal Scaling**:
- Each user has their own device ID
- Cloud Functions auto-scale (up to quota limits)
- Firebase RTDB supports 100,000+ concurrent connections
- Each wheelchair has independent ESP32

**Cost Scaling**:
- Firebase Functions: ~$0.40 per million invocations
- At 30 FPS, 24/7 usage = ~78M invocations/month = ~$31/user/month
- **Optimization**: Reduce to 15 FPS = ~$15.50/user/month
- **Optimization**: On-device processing = near $0 (just RTDB cost)

**Database Scaling**:
- Firebase RTDB: $1/GB stored, $5/GB downloaded
- Each user profile: ~10 KB
- 1000 users = ~10 MB storage = minimal cost
- Telemetry data should be pruned regularly (keep last 7 days)

### Performance at Scale

| Users | Cloud Function Instances | RTDB Connections | Monthly Cost (Est.) |
|-------|-------------------------|------------------|---------------------|
| 1 | 1-2 | 1 | ~$5 (free tier) |
| 10 | 5-10 | 10 | ~$50 |
| 100 | 50-100 | 100 | ~$500 |
| 1000 | 500-1000 | 1000 | ~$5,000 |

**Note**: Costs significantly reduced with on-device ML (future version)

---

## Security Architecture

### Authentication Flow

```
1. User opens Mobile App
   │
   ▼
2. Firebase Auth: Email/Password or Google Sign-In
   │
   ▼
3. App receives ID token (JWT)
   │
   ▼
4. All requests to Cloud Functions include:
   Authorization: Bearer {id_token}
   │
   ▼
5. Cloud Function verifies token:
   decoded_token = auth.verify_id_token(id_token)
   user_id = decoded_token['uid']
   │
   ▼
6. Check user owns device:
   user_device = db.reference(f'/users/{user_id}/device_id').get()
   if request.device_id != user_device:
       return 403 Forbidden
   │
   ▼
7. Process request if authorized
```

### Firebase Security Rules

**Realtime Database Rules**:
```json
{
  "rules": {
    "devices": {
      "$device_id": {
        // Only owner can read their device data
        ".read": "auth != null && root.child('users').child(auth.uid).child('device_id').val() == $device_id",

        "command": {
          // Only owner can write commands
          ".write": "auth != null && root.child('users').child(auth.uid).child('device_id').val() == $device_id",

          // Validate command structure
          ".validate": "newData.hasChildren(['direction', 'timestamp', 'confidence'])"
        },

        "telemetry": {
          // Device can write telemetry (requires device auth)
          ".write": "auth != null"
        }
      }
    },

    "users": {
      "$user_id": {
        // Users can only read/write their own profile
        ".read": "auth != null && auth.uid == $user_id",
        ".write": "auth != null && auth.uid == $user_id"
      }
    }
  }
}
```

**Storage Rules** (for calibration files):
```
service firebase.storage {
  match /b/{bucket}/o {
    match /calibrations/{userId}/{fileName} {
      // Only owner can read/write their calibration
      allow read, write: if request.auth != null && request.auth.uid == userId;
    }
  }
}
```

### Data Encryption

- **In Transit**: All communication over HTTPS/WSS (TLS 1.3)
- **At Rest**: Firebase encrypts all data at rest by default
- **Credentials**: ESP32 WiFi/Firebase credentials stored in flash (encrypted)

### Privacy Considerations

- **Video Frames**: Processed in cloud but **NOT stored** (ephemeral)
- **Calibration Data**: Stored in Firebase Storage (private to user)
- **Telemetry**: Stored for 7 days, then auto-deleted
- **User Profiles**: Minimal PII (email, device ID)

### Threat Model & Mitigations

| Threat | Impact | Mitigation |
|--------|--------|------------|
| Unauthorized command injection | High | Firebase Auth + Security Rules |
| Man-in-the-middle attack | High | TLS encryption (HTTPS/WSS) |
| WiFi eavesdropping | Medium | WPA2 encryption, HTTPS |
| Physical access to ESP32 | Medium | Flash encryption (optional) |
| DoS attack on Cloud Functions | Medium | Firebase rate limiting |
| User data leak | High | Security Rules, minimal PII |

---

## Error Handling & Fault Tolerance

### Mobile App Error Handling

```dart
Future<void> sendGazeFrame(Uint8List imageData) async {
  try {
    final response = await http.post(
      Uri.parse(cloudFunctionUrl),
      headers: {'Authorization': 'Bearer $idToken'},
      body: jsonEncode({'image': base64Encode(imageData)}),
    );

    if (response.statusCode == 200) {
      // Success
      final data = jsonDecode(response.body);
      updateUI(data['direction'], data['confidence']);
    } else {
      // HTTP error
      showError('Server error: ${response.statusCode}');
      fallbackToLocalProcessing(); // Future: on-device ML
    }
  } on SocketException {
    // Network error
    showError('Network connection lost');
    queueCommandForRetry(imageData);
  } on TimeoutException {
    // Request timeout
    showError('Request timed out');
  } catch (e) {
    // Unexpected error
    logError('Unexpected error: $e');
    showError('An error occurred');
  }
}
```

### Cloud Function Error Handling

```python
@functions_framework.http
def process_gaze(request):
    try:
        # Validate request
        if not request.is_json:
            return {'error': 'Invalid content type'}, 400

        data = request.get_json()

        if 'image' not in data:
            return {'error': 'Missing image field'}, 400

        # Process image
        image_bytes = base64.b64decode(data['image'])
        direction, confidence = gaze_detector.detect(image_bytes)

        # Write to Firebase
        device_id = data.get('device_id')
        db.reference(f'/devices/{device_id}/command').set({
            'direction': direction,
            'confidence': confidence,
            'timestamp': int(time.time() * 1000)
        })

        return {
            'status': 'success',
            'direction': direction,
            'confidence': confidence
        }, 200

    except ValueError as e:
        # Invalid input
        logger.warning(f'Invalid input: {str(e)}')
        return {'error': str(e)}, 400

    except Exception as e:
        # Unexpected error
        logger.error(f'Processing error: {str(e)}')
        return {'error': 'Internal server error'}, 500
```

### ESP32 Fault Tolerance

```cpp
// Watchdog timer implementation
unsigned long lastCommandTime = 0;
const unsigned long COMMAND_TIMEOUT = 5000; // 5 seconds

void loop() {
    // Check for command timeout
    if (millis() - lastCommandTime > COMMAND_TIMEOUT) {
        emergencyStop();
        Serial.println("WARNING: Command timeout, stopping motors");
    }

    // Check WiFi connection
    if (WiFi.status() != WL_CONNECTED) {
        emergencyStop();
        Serial.println("ERROR: WiFi disconnected, stopping motors");
        reconnectWiFi();
    }

    // Check Firebase connection
    if (!Firebase.ready()) {
        emergencyStop();
        Serial.println("ERROR: Firebase disconnected, stopping motors");
        reconnectFirebase();
    }
}

void emergencyStop() {
    sendMotorCommand(0, 0); // Stop motors
    digitalWrite(LED_PIN, HIGH); // Visual indicator
}
```

### Graceful Degradation

| Failure Scenario | System Behavior |
|------------------|-----------------|
| Cloud Function down | App shows error, suggests manual control mode |
| Firebase RTDB down | ESP32 stops motors after 5s timeout |
| WiFi disconnected | ESP32 stops immediately, app queues commands |
| Camera failure | App shows error, disables gaze control |
| Low battery (<10%) | System reduces max speed, alerts user |
| High latency (>1s) | App shows warning, suggests checking connection |

---

## Conclusion

The CloudGaze architecture is designed for:
- **Reliability**: Multiple layers of error handling and fault tolerance
- **Performance**: Sub-300ms end-to-end latency for responsive control
- **Security**: Authentication, authorization, and encryption throughout
- **Scalability**: Can support multiple users with cloud auto-scaling
- **Modularity**: Components can be upgraded independently

Future enhancements will focus on:
1. On-device ML processing (TensorFlow Lite) to reduce latency and cost
2. Predictive navigation based on learned patterns
3. Multi-modal input (gaze + voice + head tilt)
4. Enhanced obstacle detection using phone camera

For more details on specific components, see other documentation files.
