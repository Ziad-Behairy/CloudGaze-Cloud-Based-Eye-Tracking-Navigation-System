# CloudGaze Setup Guide

This comprehensive guide will walk you through setting up the complete CloudGaze system from scratch.

## Table of Contents

- [Prerequisites](#prerequisites)
- [1. Firebase Project Setup](#1-firebase-project-setup)
- [2. Cloud Functions Deployment](#2-cloud-functions-deployment)
- [3. Mobile App Setup](#3-mobile-app-setup)
- [4. ESP32 Firmware Setup](#4-esp32-firmware-setup)
- [5. Hardware Assembly](#5-hardware-assembly)
- [6. Initial Calibration](#6-initial-calibration)
- [7. Testing & Verification](#7-testing--verification)
- [Troubleshooting](#troubleshooting)

---

## Prerequisites

Before starting, ensure you have the following installed and ready:

### Software Requirements

- [ ] **Flutter 3.16+**: [Install Flutter](https://flutter.dev/docs/get-started/install)
  ```bash
  flutter doctor  # Verify installation
  ```

- [ ] **Python 3.11+**: [Install Python](https://www.python.org/downloads/)
  ```bash
  python3 --version  # Should show 3.11 or higher
  ```

- [ ] **Firebase CLI**: [Install Firebase CLI](https://firebase.google.com/docs/cli)
  ```bash
  npm install -g firebase-tools
  firebase --version
  ```

- [ ] **PlatformIO**: [Install PlatformIO](https://platformio.org/install)
  ```bash
  pio --version
  ```

- [ ] **Git**: For version control
  ```bash
  git --version
  ```

- [ ] **Code Editor**: VS Code (recommended) with extensions:
  - Flutter & Dart
  - Python
  - PlatformIO IDE

### Hardware Requirements

- [ ] Smartphone with front camera (Android 8+ or iOS 12+)
- [ ] ESP32 development board (ESP32-DevKitC or similar)
- [ ] Hoverboard with UART-enabled ESC (see [HARDWARE.md](HARDWARE.md))
- [ ] USB cable for ESP32 programming
- [ ] Jumper wires for ESP32 ↔ hoverboard connection
- [ ] 36V battery for hoverboard (typically included)
- [ ] WiFi router (2.4GHz or 5GHz)

### Accounts Required

- [ ] Google account (for Firebase)
- [ ] GitHub account (for code access)

---

## 1. Firebase Project Setup

### Step 1.1: Create Firebase Project

1. Go to [Firebase Console](https://console.firebase.google.com/)
2. Click **"Add project"** or **"Create a project"**
3. Enter project name: `CloudGaze` (or your preferred name)
4. **Google Analytics**: Optional (recommended for production)
5. Click **"Create project"** and wait for setup to complete

### Step 1.2: Enable Firebase Services

#### A. Enable Authentication

1. In Firebase Console, go to **Authentication** → **Get started**
2. Click **Sign-in method** tab
3. Enable **Email/Password**:
   - Click **Email/Password**
   - Toggle **Enable**
   - Click **Save**
4. (Optional) Enable **Google** sign-in for easier login

#### B. Create Realtime Database

1. Go to **Realtime Database** → **Create Database**
2. **Location**: Choose closest to your region (e.g., `us-central1`)
3. **Security rules**: Start in **test mode** (we'll update rules later)
4. Click **Enable**

#### C. Set Up Firebase Storage

1. Go to **Storage** → **Get started**
2. **Security rules**: Start in **test mode**
3. **Location**: Same as Realtime Database
4. Click **Done**

### Step 1.3: Configure Security Rules

#### Realtime Database Rules

1. Go to **Realtime Database** → **Rules** tab
2. Replace with the following rules:

```json
{
  "rules": {
    "devices": {
      "$device_id": {
        ".read": "auth != null && (root.child('users').child(auth.uid).child('device_id').val() == $device_id || auth.token.admin == true)",
        "command": {
          ".write": "auth != null && (root.child('users').child(auth.uid).child('device_id').val() == $device_id || auth.token.admin == true)",
          ".validate": "newData.hasChildren(['direction', 'timestamp'])"
        },
        "telemetry": {
          ".write": "auth != null"
        },
        "status": {
          ".write": "auth != null"
        }
      }
    },
    "users": {
      "$user_id": {
        ".read": "auth != null && (auth.uid == $user_id || auth.token.admin == true)",
        ".write": "auth != null && auth.uid == $user_id"
      }
    },
    "sessions": {
      ".read": "auth != null",
      ".write": "auth != null"
    }
  }
}
```

3. Click **Publish**

#### Storage Rules

1. Go to **Storage** → **Rules** tab
2. Replace with:

```
service firebase.storage {
  match /b/{bucket}/o {
    match /calibrations/{userId}/{fileName} {
      allow read, write: if request.auth != null && request.auth.uid == userId;
    }
    match /telemetry_logs/{deviceId}/{fileName} {
      allow write: if request.auth != null;
      allow read: if request.auth != null;
    }
  }
}
```

3. Click **Publish**

### Step 1.4: Get Firebase Configuration

#### For Mobile App (Android)

1. In Firebase Console, click **Project Settings** (gear icon)
2. Scroll to **Your apps** section
3. Click **Android** icon
4. **Android package name**: `com.cloudgaze.wheelchair` (or your package)
5. **App nickname**: `CloudGaze Mobile`
6. **Debug signing certificate SHA-1**: Optional for now
7. Click **Register app**
8. **Download `google-services.json`**
9. Click **Next** → **Next** → **Continue to console**

#### For Mobile App (iOS)

1. In Project Settings, click **Add app** → **iOS**
2. **iOS bundle ID**: `com.cloudgaze.wheelchair`
3. **App nickname**: `CloudGaze Mobile iOS`
4. Click **Register app**
5. **Download `GoogleService-Info.plist`**
6. Click **Next** → **Next** → **Continue to console**

#### For Cloud Functions & ESP32

1. In Project Settings → **Service accounts** tab
2. Click **Generate new private key**
3. Save the JSON file securely (NEVER commit to Git!)
4. Rename to `serviceAccountKey.json`

---

## 2. Cloud Functions Deployment

### Step 2.1: Install Dependencies

```bash
cd cloud_functions/functions
python3 -m venv venv  # Create virtual environment
source venv/bin/activate  # On Windows: venv\Scripts\activate
pip install -r requirements.txt
```

### Step 2.2: Configure Firebase

```bash
cd ..  # Back to cloud_functions directory
firebase login  # Login to your Google account
firebase use --add  # Select your CloudGaze project
```

### Step 2.3: Add Service Account Key

1. Copy the `serviceAccountKey.json` (downloaded earlier) to:
   ```
   cloud_functions/functions/config/serviceAccountKey.json
   ```

2. Update `cloud_functions/functions/config/firebase_config.py`:
   ```python
   import firebase_admin
   from firebase_admin import credentials, db

   # Initialize Firebase Admin SDK
   cred = credentials.Certificate('config/serviceAccountKey.json')
   firebase_admin.initialize_app(cred, {
       'databaseURL': 'https://YOUR_PROJECT_ID.firebaseio.com',  # UPDATE THIS
       'storageBucket': 'YOUR_PROJECT_ID.appspot.com'            # UPDATE THIS
   })
   ```

   Replace `YOUR_PROJECT_ID` with your actual Firebase project ID.

### Step 2.4: Deploy Functions

```bash
firebase deploy --only functions
```

**Expected output:**
```
✔  Deploy complete!

Functions:
  - process_gaze(us-central1): https://us-central1-YOUR_PROJECT.cloudfunctions.net/process_gaze
  - calibrate_user(us-central1): https://us-central1-YOUR_PROJECT.cloudfunctions.net/calibrate_user
  - get_telemetry(us-central1): https://us-central1-YOUR_PROJECT.cloudfunctions.net/get_telemetry
```

**Save these URLs** - you'll need them for the mobile app!

### Step 2.5: Test Cloud Function

```bash
curl -X POST https://us-central1-YOUR_PROJECT.cloudfunctions.net/process_gaze \
  -H "Content-Type: application/json" \
  -d '{
    "image": "iVBORw0KGgoAAAANSUhEUgAAAAEAAAABCAYAAAAfFcSJAAAADUlEQVR42mNk+M9QDwADhgGAWjR9awAAAABJRU5ErkJggg==",
    "user_id": "test_user",
    "device_id": "test_device"
  }'
```

**Expected**: Should return an error about no face detected (since we sent a 1x1 pixel image), but this confirms the function is running.

---

## 3. Mobile App Setup

### Step 3.1: Clone Repository

```bash
git clone https://github.com/Ziad-Behairy/CloudGaze-Cloud-Based-Eye-Tracking-Navigation-System.git
cd CloudGaze-Cloud-Based-Eye-Tracking-Navigation-System/mobile_app
```

### Step 3.2: Install Flutter Dependencies

```bash
flutter pub get
```

### Step 3.3: Add Firebase Configuration Files

#### Android

1. Copy `google-services.json` (downloaded earlier) to:
   ```
   mobile_app/android/app/google-services.json
   ```

#### iOS

1. Copy `GoogleService-Info.plist` to:
   ```
   mobile_app/ios/Runner/GoogleService-Info.plist
   ```

2. Open Xcode:
   ```bash
   open ios/Runner.xcworkspace
   ```

3. Drag `GoogleService-Info.plist` into the **Runner** folder in Xcode

### Step 3.4: Configure Cloud Function URLs

Edit `mobile_app/lib/config/firebase_config.dart`:

```dart
class FirebaseConfig {
  // Cloud Function URLs (replace with your actual URLs)
  static const String processGazeUrl =
      'https://us-central1-YOUR_PROJECT.cloudfunctions.net/process_gaze';

  static const String calibrateUserUrl =
      'https://us-central1-YOUR_PROJECT.cloudfunctions.net/calibrate_user';

  static const String getTelemetryUrl =
      'https://us-central1-YOUR_PROJECT.cloudfunctions.net/get_telemetry';

  // Firebase Realtime Database URL
  static const String databaseUrl = 'https://YOUR_PROJECT_ID.firebaseio.com';
}
```

### Step 3.5: Run Mobile App

#### Android

```bash
flutter run  # With Android device/emulator connected
```

#### iOS

```bash
flutter run  # With iOS device/simulator connected
# OR
open ios/Runner.xcworkspace  # Build and run from Xcode
```

### Step 3.6: Create Test User

1. When app opens, click **"Sign Up"**
2. Enter:
   - Email: `test@cloudgaze.com`
   - Password: `Test123!`
3. Click **"Register"**
4. You should be logged in and see the main control screen

---

## 4. ESP32 Firmware Setup

### Step 4.1: Install PlatformIO

If you haven't installed PlatformIO yet:

**Via VS Code**:
1. Open VS Code
2. Install **PlatformIO IDE** extension
3. Restart VS Code

**Via CLI**:
```bash
pip install platformio
```

### Step 4.2: Configure WiFi and Firebase Credentials

1. Navigate to ESP32 project:
   ```bash
   cd esp32_controller
   ```

2. Copy example config:
   ```bash
   cp include/config.h.example include/config.h
   ```

3. Edit `include/config.h`:
   ```cpp
   #ifndef CONFIG_H
   #define CONFIG_H

   // WiFi Configuration
   #define WIFI_SSID "YourWiFiNetwork"          // Your WiFi name
   #define WIFI_PASSWORD "YourWiFiPassword"     // Your WiFi password

   // Firebase Configuration
   #define FIREBASE_HOST "YOUR_PROJECT_ID.firebaseio.com"  // Without https://
   #define FIREBASE_AUTH "YOUR_DATABASE_SECRET"             // See below for how to get this

   // Device Configuration
   #define DEVICE_ID "ESP32_001"  // Unique device identifier

   // Motor Configuration
   #define MOTOR_TX_PIN 17  // TX pin to hoverboard
   #define MOTOR_RX_PIN 16  // RX pin from hoverboard (optional)

   // Safety Configuration
   #define COMMAND_TIMEOUT_MS 5000  // Stop after 5 seconds of no commands
   #define WATCHDOG_TIMEOUT_S 10    // ESP32 watchdog timeout

   #endif
   ```

### Step 4.3: Get Firebase Database Secret

**Method 1: Legacy Database Secret (Easiest)**

1. Go to Firebase Console → **Project Settings** → **Service accounts**
2. Click **Database secrets** tab
3. Copy the secret key
4. Paste into `FIREBASE_AUTH` in `config.h`

**Method 2: Create Custom Token (More Secure)**

*For production, use custom tokens instead of database secret. See [Firebase documentation](https://firebase.google.com/docs/database/rest/auth) for details.*

### Step 4.4: Flash ESP32

#### Using PlatformIO CLI

```bash
cd esp32_controller
pio run --target upload  # Compile and flash
pio device monitor        # Open serial monitor
```

#### Using VS Code

1. Open `esp32_controller` folder in VS Code
2. Click **PlatformIO** icon in sidebar
3. Under **Project Tasks** → **esp32dev**:
   - Click **Upload** (builds and flashes)
   - Click **Monitor** (opens serial monitor)

### Step 4.5: Verify ESP32 Connection

In the serial monitor, you should see:

```
CloudGaze ESP32 Controller v1.0
================================
[WIFI] Connecting to WiFi: YourWiFiNetwork
[WIFI] .....
[WIFI] Connected! IP: 192.168.1.100
[WIFI] Signal strength: -45 dBm
[FIREBASE] Connecting to Firebase...
[FIREBASE] Connected successfully!
[FIREBASE] Listening to: /devices/ESP32_001/command
[MOTOR] Motor controller initialized
[SYSTEM] Setup complete. Ready to receive commands.
```

---

## 5. Hardware Assembly

For detailed hardware assembly, see [HARDWARE.md](HARDWARE.md). Here's a quick overview:

### Step 5.1: ESP32 to Hoverboard Wiring

```
ESP32                 Hoverboard ESC
=====                 ==============
GPIO 17 (TX) ────────▶ RX (Serial)
GPIO 16 (RX) ◀──────── TX (Serial) [Optional]
GND          ────────▶ GND
3.3V         ────────▶ VCC (if needed) [Check ESC voltage!]
```

**WARNING**: Most hoverboard ESCs use **5V logic**. You may need a **level shifter** to protect the ESP32's 3.3V pins!

### Step 5.2: Power Supply

- **Hoverboard**: Use original 36V battery (typically 10S lithium-ion)
- **ESP32**: Power via USB (during development) or 5V regulator from battery (for production)

**DO NOT** connect ESP32 directly to 36V battery!

### Step 5.3: Physical Mounting

1. Securely mount ESP32 to wheelchair frame
2. Ensure cables won't interfere with wheels or moving parts
3. Add emergency stop button (optional, GPIO 4)
4. Mount phone holder for easy camera positioning

---

## 6. Initial Calibration

### Step 6.1: Register Device in Firebase

1. Open Firebase Console → **Realtime Database**
2. Manually add device entry:

```json
{
  "devices": {
    "ESP32_001": {
      "status": "online",
      "telemetry": {
        "battery": 100,
        "speed": 0
      }
    }
  },
  "users": {
    "YOUR_USER_UID": {
      "device_id": "ESP32_001",
      "preferences": {
        "language": "en",
        "sensitivity": 0.8,
        "dwell_time": 1500
      }
    }
  }
}
```

Replace `YOUR_USER_UID` with the UID from Firebase Authentication (check **Users** tab).

### Step 6.2: Run Calibration in Mobile App

1. Open CloudGaze mobile app
2. Log in with your test account
3. Navigate to **Settings** → **Calibration**
4. Click **"Start Calibration"**
5. Follow on-screen instructions:
   - Look at each of the 9 calibration points
   - Hold your gaze steady for 2 seconds per point
   - Try to keep your head still during calibration
6. After all points are captured, click **"Finish Calibration"**
7. You should see a success message

**Calibration Tips**:
- Sit in your normal wheelchair position
- Hold phone at typical usage distance (~30-50cm)
- Ensure good lighting (not too bright or dark)
- Avoid reflections on phone screen
- Calibrate for each user individually

### Step 6.3: Test Basic Navigation

**IMPORTANT**: Have someone nearby who can physically stop the wheelchair if needed!

1. In mobile app, go to **Home** screen
2. Position yourself in wheelchair (in a SAFE, open area)
3. Hold phone so front camera can see your face
4. App should show **"Connected"** status (green)
5. Look **forward** for 2 seconds → wheelchair should move forward slowly
6. Look **left** → wheelchair should turn left
7. Look **right** → wheelchair should turn right
8. Look **down** (or tap **STOP**) → wheelchair should stop

**If something goes wrong**:
- Press **Emergency Stop** button in app (large red button)
- Physically disconnect ESP32 power
- Check serial monitor for error messages

---

## 7. Testing & Verification

### Step 7.1: Component Tests

#### Test Cloud Function

```bash
cd tests
python test_cloud_function.py
```

#### Test Mobile App

```bash
cd mobile_app
flutter test
```

#### Test ESP32 (Serial Monitor)

Send test commands manually via Firebase Console:

1. Go to Realtime Database
2. Navigate to `/devices/ESP32_001/command`
3. Set value:
   ```json
   {
     "direction": "FORWARD",
     "timestamp": 1699564800000,
     "confidence": 0.95
   }
   ```
4. Check serial monitor - should see:
   ```
   [FIREBASE] Command received: FORWARD
   [MOTOR] Executing: FORWARD (speed: 800, 800)
   ```

### Step 7.2: End-to-End Test

1. Open mobile app
2. Ensure ESP32 is powered and connected (check serial monitor)
3. Log in and go to Home screen
4. Position wheelchair in safe area
5. Start gaze control:
   - Look forward → should move
   - Look left → should turn left
   - Look right → should turn right
   - Tap STOP → should stop immediately
6. Check Dashboard for telemetry (battery, speed, WiFi signal)

### Step 7.3: Latency Test

Run latency benchmark:

```bash
cd tests
python test_latency.py
```

Expected output:
```
CloudGaze Latency Test
======================
Testing end-to-end latency (100 iterations)...

Results:
  Min latency:     127 ms
  Max latency:     284 ms
  Mean latency:    156 ms
  Median latency:  148 ms
  95th percentile: 203 ms

✓ PASS: Mean latency (156ms) is below target (200ms)
```

### Step 7.4: Safety Feature Tests

**Test 1: Command Timeout**

1. Start wheelchair moving
2. Close mobile app (simulate connection loss)
3. **Expected**: ESP32 should stop motors after 5 seconds

**Test 2: WiFi Disconnection**

1. Start wheelchair moving
2. Turn off WiFi router
3. **Expected**: ESP32 should immediately stop motors

**Test 3: Emergency Stop Button**

1. Start wheelchair moving
2. Press red **Emergency Stop** button in app
3. **Expected**: Wheelchair should stop instantly

---

## Troubleshooting

### Issue: Mobile app can't connect to Firebase

**Solutions**:
- Check `google-services.json` / `GoogleService-Info.plist` are in correct locations
- Verify Firebase Authentication is enabled
- Check internet connection
- Look for errors in app logs: `flutter logs`

### Issue: Cloud Function returns "No face detected"

**Solutions**:
- Ensure front camera has good view of your face
- Check lighting (not too dark or bright)
- Verify camera permissions are granted
- Try moving closer to camera (30-50cm distance)

### Issue: ESP32 won't connect to WiFi

**Solutions**:
- Check `WIFI_SSID` and `WIFI_PASSWORD` in `config.h`
- Ensure WiFi is 2.4GHz (ESP32 doesn't support 5GHz on some models)
- Move ESP32 closer to router
- Check serial monitor for error messages

### Issue: ESP32 won't connect to Firebase

**Solutions**:
- Verify `FIREBASE_HOST` format (no `https://`, no trailing `/`)
- Check `FIREBASE_AUTH` secret is correct
- Ensure Firebase Realtime Database is created
- Verify database rules allow writes

### Issue: Motors don't respond to commands

**Solutions**:
- Check UART wiring (TX, RX, GND)
- Verify baud rate matches (115200)
- Check hoverboard ESC firmware supports UART control
- Try reversing TX/RX if motors don't respond
- Use level shifter if ESP32 is 3.3V and ESC is 5V
- Check serial monitor for "Motor command sent" messages

### Issue: High latency (>500ms)

**Solutions**:
- Check WiFi signal strength (both phone and ESP32)
- Reduce image quality in mobile app settings
- Move closer to WiFi router
- Use 5GHz WiFi instead of 2.4GHz (for phone)
- Check Cloud Function logs for slow processing

### Issue: Gaze detection inaccurate

**Solutions**:
- Re-run calibration procedure
- Ensure consistent phone position/distance
- Check lighting conditions
- Adjust sensitivity in settings
- Clean front camera lens

---

## Next Steps

Once setup is complete:

1. **Read [CALIBRATION.md](CALIBRATION.md)** for tips on improving accuracy
2. **Review [HARDWARE.md](HARDWARE.md)** for hardware optimization
3. **See [API.md](API.md)** if you want to extend functionality
4. **Check [TROUBLESHOOTING.md](TROUBLESHOOTING.md)** for more detailed issue resolution

---

## Getting Help

If you're stuck:

1. Check serial monitors (ESP32, mobile app logs, Cloud Function logs)
2. Review [TROUBLESHOOTING.md](TROUBLESHOOTING.md)
3. Open an issue on GitHub with:
   - Detailed description of the problem
   - Steps to reproduce
   - Relevant log output
   - Hardware/software versions

---

**Congratulations!** You now have CloudGaze up and running! 🎉

Remember to always test in a safe environment with supervision until you're confident in the system's reliability.
