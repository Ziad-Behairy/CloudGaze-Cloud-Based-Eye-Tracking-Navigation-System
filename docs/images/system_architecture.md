# CloudGaze System Architecture Diagram

## High-Level Architecture

```
┌──────────────────────────────────────────────────────────────────────────────────┐
│                           CloudGaze System Architecture                           │
└──────────────────────────────────────────────────────────────────────────────────┘

    ┌─────────────────────┐
    │                     │
    │   Mobile Device     │
    │   (Flutter App)     │
    │                     │
    │  ┌───────────────┐  │
    │  │  Front Camera │  │
    │  └───────┬───────┘  │
    │          │          │
    │          ▼          │
    │  ┌───────────────┐  │
    │  │ Gaze Capture  │  │
    │  │  (30 FPS)     │  │
    │  └───────┬───────┘  │
    │          │          │
    │          ▼          │
    │  ┌───────────────┐  │
    │  │  Compress &   │  │
    │  │  Base64 Encode│  │
    │  └───────┬───────┘  │
    └──────────┼──────────┘
               │
               │ HTTPS POST
               │ (Image Data)
               ▼
    ┌──────────────────────┐
    │                      │
    │  Firebase Cloud      │
    │  Functions           │
    │  (Python 3.11)       │
    │                      │
    │  ┌────────────────┐  │
    │  │  MediaPipe     │  │
    │  │  Face Mesh     │  │
    │  │  (478 points)  │  │
    │  └────────┬───────┘  │
    │           │          │
    │           ▼          │
    │  ┌────────────────┐  │
    │  │ Gaze Detection │  │
    │  │ & Mapping      │  │
    │  └────────┬───────┘  │
    │           │          │
    │           ▼          │
    │  ┌────────────────┐  │
    │  │ Command        │  │
    │  │ Generation     │  │
    │  └────────┬───────┘  │
    └───────────┼──────────┘
                │
                │ Write Command
                ▼
    ┌──────────────────────────┐
    │                          │
    │  Firebase Realtime DB    │
    │                          │
    │  /devices/               │
    │    {device_id}/          │
    │      command/            │
    │        direction: "..."  │
    │        confidence: 0.XX  │
    │        timestamp: ...    │
    │                          │
    └──────────┬───────────────┘
               │
               │ WebSocket Stream
               │ (Real-time)
               ▼
    ┌──────────────────────┐
    │                      │
    │  ESP32 Controller    │
    │  (WiFi Connected)    │
    │                      │
    │  ┌────────────────┐  │
    │  │ Stream         │  │
    │  │ Listener       │  │
    │  └────────┬───────┘  │
    │           │          │
    │           ▼          │
    │  ┌────────────────┐  │
    │  │ Command        │  │
    │  │ Parser         │  │
    │  └────────┬───────┘  │
    │           │          │
    │           ▼          │
    │  ┌────────────────┐  │
    │  │ UART Packet    │  │
    │  │ Builder        │  │
    │  └────────┬───────┘  │
    └───────────┼──────────┘
                │
                │ UART Serial
                │ (115200 baud)
                ▼
    ┌──────────────────────────┐
    │                          │
    │  Hoverboard Motors       │
    │  (BLDC with ESC)         │
    │                          │
    │  ┌──────────┐            │
    │  │  Left    │            │
    │  │  Motor   │            │
    │  └──────────┘            │
    │                          │
    │  ┌──────────┐            │
    │  │  Right   │            │
    │  │  Motor   │            │
    │  └──────────┘            │
    │                          │
    │  Differential Steering   │
    │                          │
    └──────────────────────────┘

                ▲
                │
                │ Telemetry
                │ (Every 1 sec)
                │
    ┌───────────┴──────────────┐
    │                          │
    │  ESP32 → Firebase RTDB   │
    │  → Mobile App Display    │
    │                          │
    │  - Battery Level         │
    │  - Speed                 │
    │  - WiFi Strength         │
    │  - Error Count           │
    │                          │
    └──────────────────────────┘
```

## Detailed Component Breakdown

### Layer 1: Presentation (Mobile App)

```
┌─────────────────────────────────────────────────────────────┐
│                     Mobile Application                       │
│                                                              │
│  UI Layer:                                                   │
│  ┌──────────────┐  ┌──────────────┐  ┌──────────────┐     │
│  │ Home Screen  │  │ Calibration  │  │  Settings    │     │
│  │              │  │   Screen     │  │   Screen     │     │
│  │ - Gaze View  │  │ - 9 Points   │  │ - Preferences│     │
│  │ - E-Stop Btn │  │ - Progress   │  │ - Device Link│     │
│  └──────┬───────┘  └──────┬───────┘  └──────┬───────┘     │
│         │                 │                 │               │
│         └─────────────────┴─────────────────┘               │
│                          │                                  │
│  Business Logic:         ▼                                  │
│  ┌────────────────────────────────────────────────┐        │
│  │           State Management (Provider)           │        │
│  └────────────────────────────────────────────────┘        │
│                          │                                  │
│         ┌────────────────┼────────────────┐                │
│         │                │                │                │
│         ▼                ▼                ▼                │
│  ┌──────────┐    ┌──────────┐    ┌──────────┐            │
│  │ Camera   │    │ Firebase │    │  Image   │            │
│  │ Service  │    │ Service  │    │ Processor│            │
│  └──────────┘    └──────────┘    └──────────┘            │
│                                                            │
│  Data Layer:                                               │
│  ┌──────────────────────────────────────────────┐         │
│  │  Firebase SDK (Auth, RTDB, Storage)          │         │
│  └──────────────────────────────────────────────┘         │
└────────────────────────────────────────────────────────────┘
```

### Layer 2: Processing (Cloud Functions)

```
┌─────────────────────────────────────────────────────────────┐
│                   Cloud Functions Layer                      │
│                                                              │
│  API Gateway:                                                │
│  ┌───────────────────────────────────────────────────────┐  │
│  │  Flask HTTP Server                                     │  │
│  │  - process_gaze   POST /process_gaze                   │  │
│  │  - calibrate_user POST /calibrate_user                 │  │
│  │  - get_telemetry  GET  /get_telemetry                  │  │
│  └─────────────────────────┬─────────────────────────────┘  │
│                            │                                 │
│                            ▼                                 │
│  ML Processing:                                              │
│  ┌────────────────────────────────────────────────┐         │
│  │  MediaPipe Pipeline                             │         │
│  │                                                 │         │
│  │  Image → Face Detection → Landmark Extraction  │         │
│  │          → Iris Tracking → Gaze Vector Calc    │         │
│  │                                                 │         │
│  │  Landmarks: 478 points (Face Mesh)             │         │
│  │  Iris: 468-478 (left & right iris centers)     │         │
│  └────────────────┬───────────────────────────────┘         │
│                   │                                          │
│                   ▼                                          │
│  Command Logic:                                              │
│  ┌────────────────────────────────────────────────┐         │
│  │  Gaze → Command Mapper                         │         │
│  │                                                 │         │
│  │  If gaze_x < -threshold:    LEFT               │         │
│  │  If gaze_x > +threshold:    RIGHT              │         │
│  │  If gaze_y < -threshold:    (reserved)         │         │
│  │  If abs(gaze) < threshold:  FORWARD            │         │
│  │  Else:                      STOP               │         │
│  │                                                 │         │
│  │  + Dwell Time Logic (1.5s confirmation)        │         │
│  │  + Calibration Application                     │         │
│  └────────────────┬───────────────────────────────┘         │
│                   │                                          │
│                   ▼                                          │
│  Output:                                                     │
│  ┌────────────────────────────────────────────────┐         │
│  │  Firebase Admin SDK → RTDB Write                │         │
│  └────────────────────────────────────────────────┘         │
└─────────────────────────────────────────────────────────────┘
```

### Layer 3: Communication (Firebase)

```
┌─────────────────────────────────────────────────────────────┐
│                 Firebase Realtime Database                   │
│                                                              │
│  Data Structure:                                             │
│  ┌─────────────────────────────────────────────────────┐    │
│  │  /                                                   │    │
│  │  ├── devices/                                        │    │
│  │  │   └── {device_id}/                               │    │
│  │  │       ├── command/       ◄── Cloud writes        │    │
│  │  │       │   ├── direction                          │    │
│  │  │       │   ├── confidence                         │    │
│  │  │       │   ├── timestamp                          │    │
│  │  │       │   └── user_id                            │    │
│  │  │       │                                           │    │
│  │  │       ├── telemetry/     ◄── ESP32 writes        │    │
│  │  │       │   ├── speed                              │    │
│  │  │       │   ├── battery                            │    │
│  │  │       │   ├── wifi_strength                      │    │
│  │  │       │   └── ...                                │    │
│  │  │       │                                           │    │
│  │  │       └── status                                 │    │
│  │  │                                                   │    │
│  │  └── users/                                          │    │
│  │      └── {user_id}/                                 │    │
│  │          ├── device_id                              │    │
│  │          ├── calibration_id                         │    │
│  │          └── preferences/                           │    │
│  └─────────────────────────────────────────────────────┘    │
│                                                              │
│  Streams:                                                    │
│  ┌─────────────────────────────────────────────────────┐    │
│  │  WebSocket connections for real-time updates        │    │
│  │  - ESP32 listens to /devices/{id}/command           │    │
│  │  - Mobile app listens to /devices/{id}/telemetry    │    │
│  └─────────────────────────────────────────────────────┘    │
└─────────────────────────────────────────────────────────────┘
```

### Layer 4: Embedded Control (ESP32)

```
┌─────────────────────────────────────────────────────────────┐
│                     ESP32 Controller                         │
│                                                              │
│  Main Loop:                                                  │
│  ┌────────────────────────────────────────────────┐         │
│  │  void loop() {                                 │         │
│  │    1. Check WiFi connection                    │         │
│  │    2. Check Firebase stream                    │         │
│  │    3. Process new commands                     │         │
│  │    4. Update telemetry                         │         │
│  │    5. Check watchdog timer                     │         │
│  │    6. Handle emergency stop                    │         │
│  │  }                                              │         │
│  └────────────────────────────────────────────────┘         │
│                                                              │
│  Modules:                                                    │
│  ┌──────────────┐  ┌──────────────┐  ┌──────────────┐      │
│  │ WiFi Manager │  │  Firebase    │  │    Motor     │      │
│  │              │  │   Client     │  │   Control    │      │
│  │ - Connect    │  │              │  │              │      │
│  │ - Reconnect  │  │ - Stream     │  │ - Speed Map  │      │
│  │ - Monitor    │  │ - Listen     │  │ - UART Send  │      │
│  └──────────────┘  └──────────────┘  └──────────────┘      │
│                                                              │
│  UART Output (to motors):                                   │
│  ┌────────────────────────────────────────────────┐         │
│  │  Packet: [START][CMD][SPD][STR][CHK][END]     │         │
│  │  Frequency: On command change + every 100ms    │         │
│  │  Baud: 115200, 8N1                             │         │
│  └────────────────────────────────────────────────┘         │
└─────────────────────────────────────────────────────────────┘
```

### Layer 5: Actuation (Motors)

```
┌─────────────────────────────────────────────────────────────┐
│                  Hoverboard Motor System                     │
│                                                              │
│  Components:                                                 │
│  ┌──────────────────────┐  ┌──────────────────────┐        │
│  │  Left Motor & ESC    │  │  Right Motor & ESC   │        │
│  │                      │  │                      │        │
│  │  ┌────────────────┐  │  │  ┌────────────────┐  │        │
│  │  │ BLDC Motor     │  │  │  │ BLDC Motor     │  │        │
│  │  │ (350W)         │  │  │  │ (350W)         │  │        │
│  │  └────────┬───────┘  │  │  └────────┬───────┘  │        │
│  │           │          │  │           │          │        │
│  │  ┌────────▼───────┐  │  │  ┌────────▼───────┐  │        │
│  │  │ ESC Controller │  │  │  │ ESC Controller │  │        │
│  │  │ (FOC Firmware) │  │  │  │ (FOC Firmware) │  │        │
│  │  └────────────────┘  │  │  └────────────────┘  │        │
│  └──────────────────────┘  └──────────────────────┘        │
│                                                              │
│  Control:                                                    │
│  ┌────────────────────────────────────────────────┐         │
│  │  Differential Steering                         │         │
│  │                                                 │         │
│  │  FORWARD:  Left=800,  Right=800                │         │
│  │  LEFT:     Left=400,  Right=800                │         │
│  │  RIGHT:    Left=800,  Right=400                │         │
│  │  STOP:     Left=0,    Right=0                  │         │
│  └────────────────────────────────────────────────┘         │
└─────────────────────────────────────────────────────────────┘
```

## Communication Protocols

```
┌──────────────────────────────────────────────────────────────────────┐
│                     Protocol Details                                  │
├──────────────────────────────────────────────────────────────────────┤
│                                                                       │
│  Mobile ←→ Cloud Functions:                                          │
│  ┌────────────────────────────────────────────────────┐              │
│  │  Protocol: HTTPS (REST-like)                       │              │
│  │  Format: JSON                                      │              │
│  │  Request:                                          │              │
│  │    POST /process_gaze                              │              │
│  │    Body: {"image": "base64...", ...}               │              │
│  │  Response:                                         │              │
│  │    {"direction": "FORWARD", "confidence": 0.95}    │              │
│  └────────────────────────────────────────────────────┘              │
│                                                                       │
│  Cloud Functions ←→ Firebase:                                        │
│  ┌────────────────────────────────────────────────────┐              │
│  │  Protocol: HTTPS (Firebase Admin SDK)              │              │
│  │  Operations:                                        │              │
│  │    db.reference('/path').set(data)                 │              │
│  │    db.reference('/path').get()                     │              │
│  └────────────────────────────────────────────────────┘              │
│                                                                       │
│  ESP32 ←→ Firebase:                                                  │
│  ┌────────────────────────────────────────────────────┐              │
│  │  Protocol: WebSocket (Firebase Streaming)          │              │
│  │  Library: FirebaseESP32                            │              │
│  │  Operations:                                        │              │
│  │    Firebase.beginStream(path)                      │              │
│  │    Firebase.setStreamCallback(callback)            │              │
│  └────────────────────────────────────────────────────┘              │
│                                                                       │
│  ESP32 ←→ Motors:                                                    │
│  ┌────────────────────────────────────────────────────┐              │
│  │  Protocol: UART Serial                             │              │
│  │  Baud: 115200, 8-N-1                               │              │
│  │  Packet: [0x02][CMD][DATA...][CHK][0x0A]          │              │
│  │  Direction: Unidirectional (ESP32 → Motors)       │              │
│  └────────────────────────────────────────────────────┘              │
└──────────────────────────────────────────────────────────────────────┘
```

---

*This is an ASCII representation. For an interactive version, see the web dashboard (coming in v1.5).*
