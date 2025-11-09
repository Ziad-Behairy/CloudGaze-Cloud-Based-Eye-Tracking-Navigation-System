# CloudGaze Troubleshooting Guide

Common issues and solutions for CloudGaze system.

## Table of Contents

- [Quick Diagnostics](#quick-diagnostics)
- [Mobile App Issues](#mobile-app-issues)
- [Cloud Functions Issues](#cloud-functions-issues)
- [ESP32 Issues](#esp32-issues)
- [Motor Control Issues](#motor-control-issues)
- [Connectivity Issues](#connectivity-issues)
- [Performance Issues](#performance-issues)
- [Gaze Detection Issues](#gaze-detection-issues)
- [Getting Help](#getting-help)

---

## Quick Diagnostics

### System Health Checklist

Run through this checklist first:

**Mobile App**:
- [ ] App launches without crashes
- [ ] Firebase authentication successful (logged in)
- [ ] Camera permission granted
- [ ] Internet connection active (WiFi or cellular)
- [ ] Green "Connected" indicator visible

**Cloud Functions**:
- [ ] Functions deployed successfully
- [ ] No errors in Firebase Console logs
- [ ] Test API call returns valid response

**ESP32**:
- [ ] ESP32 powered on (LED blinking/solid)
- [ ] Connected to WiFi (check serial monitor)
- [ ] Firebase connection established
- [ ] Serial monitor shows "Ready to receive commands"

**Motors**:
- [ ] Hoverboard battery charged (>20%)
- [ ] UART wiring secure
- [ ] Motors respond to manual Firebase test

**If all checked**: System should be working. If not, see specific sections below.

**If some unchecked**: Focus on failed items first.

---

## Mobile App Issues

### App Won't Launch / Crashes on Startup

**Symptom**: App closes immediately after opening

**Possible Causes**:
1. Missing Firebase configuration files
2. Incompatible Flutter version
3. Corrupted installation

**Solutions**:

1. **Check Firebase config**:
   ```bash
   # Android
   ls mobile_app/android/app/google-services.json

   # iOS
   ls mobile_app/ios/Runner/GoogleService-Info.plist
   ```
   If missing, download from Firebase Console and place in correct location.

2. **Check Flutter version**:
   ```bash
   flutter --version  # Should be 3.16+
   flutter clean
   flutter pub get
   flutter run
   ```

3. **Check logs**:
   ```bash
   flutter logs
   # or
   adb logcat | grep Flutter  # Android
   ```

### "Camera Permission Denied"

**Symptom**: App asks for camera permission, but it's not granted

**Solutions**:

**Android**:
1. Settings → Apps → CloudGaze → Permissions → Camera → Allow
2. If option is grayed out, reinstall app:
   ```bash
   flutter clean
   flutter run
   ```

**iOS**:
1. Settings → Privacy → Camera → CloudGaze → Enable
2. If not listed, reinstall app

### "Firebase Auth Failed"

**Symptom**: Cannot log in, error message about authentication

**Possible Causes**:
- Firebase Authentication not enabled
- Invalid email/password
- Network connection issues

**Solutions**:

1. **Enable Firebase Auth**:
   - Firebase Console → Authentication → Get Started
   - Enable Email/Password sign-in method

2. **Reset password**:
   - Click "Forgot Password" in app
   - Check email for reset link

3. **Check network**:
   ```bash
   ping firebase.google.com
   ```

### "Connection to Server Failed"

**Symptom**: App shows "Disconnected" or red indicator

**Solutions**:

1. **Check Cloud Function URL** in `mobile_app/lib/config/firebase_config.dart`:
   - Must match deployed function URL
   - Must start with `https://`
   - No trailing slash

2. **Test Cloud Function directly**:
   ```bash
   curl https://us-central1-YOUR_PROJECT.cloudfunctions.net/process_gaze
   ```
   Should return error (missing image) but confirms function is running.

3. **Check Firebase RTDB URL** in same file:
   - Format: `https://YOUR_PROJECT.firebaseio.com`

### App is Slow / Laggy

**Causes**: Device performance, network latency

**Solutions**:
- Close background apps
- Restart phone
- Check WiFi speed (should be >5 Mbps)
- Reduce image quality in settings

---

## Cloud Functions Issues

### "Function Not Found" Error

**Symptom**: HTTP 404 when calling Cloud Function

**Solutions**:

1. **Verify deployment**:
   ```bash
   cd cloud_functions
   firebase deploy --only functions
   ```

2. **Check function names**:
   ```bash
   firebase functions:list
   ```
   Should show: `process_gaze`, `calibrate_user`, `get_telemetry`

3. **Check region** (must match in app config):
   - Firebase Console → Functions → Check region (e.g., `us-central1`)

### "Internal Server Error" (500)

**Symptom**: Cloud Function returns 500 error

**Solutions**:

1. **Check logs**:
   ```bash
   firebase functions:log --only process_gaze
   ```

2. **Common errors**:
   - **ModuleNotFoundError**: Missing dependency
     ```bash
     cd cloud_functions/functions
     pip install -r requirements.txt
     firebase deploy --only functions
     ```

   - **Permission Denied**: Service account issue
     - Verify `serviceAccountKey.json` is in correct location
     - Check Firebase Admin SDK initialized correctly

   - **MediaPipe Error**: Model loading failure
     - Ensure `mediapipe` version is 0.10.9
     - May need to increase Cloud Function memory (2GB recommended)

3. **Increase timeout/memory**:
   In `cloud_functions/functions/main.py`:
   ```python
   @functions_framework.http
   @firebase_fn.options(timeout_sec=60, memory=2048)
   def process_gaze(request):
       ...
   ```

### Slow Processing (>500ms)

**Symptom**: High latency in gaze detection

**Solutions**:

1. **Check Cloud Function logs** for processing time
2. **Increase memory** (see above)
3. **Keep function warm**:
   ```python
   # In firebase.json
   {
     "functions": {
       "runtime": "python311",
       "minInstances": 1  # Keeps 1 instance always running
     }
   }
   ```
4. **Optimize image size** in mobile app (reduce to 480x360 if needed)

---

## ESP32 Issues

### ESP32 Won't Connect to WiFi

**Symptom**: Serial monitor shows "Connecting to WiFi..." indefinitely

**Solutions**:

1. **Check credentials** in `esp32_controller/include/config.h`:
   ```cpp
   #define WIFI_SSID "YourNetworkName"  // Exact name, case-sensitive
   #define WIFI_PASSWORD "YourPassword"  // Exact password
   ```

2. **Check WiFi frequency**:
   - ESP32 supports **2.4 GHz only** (some models)
   - If router is 5GHz only, enable 2.4GHz band or use different network

3. **Check distance**:
   - Move ESP32 closer to router
   - Check serial monitor for signal strength: `RSSI: -XX dBm`
     - Good: -30 to -60 dBm
     - Fair: -60 to -75 dBm
     - Poor: -75 to -90 dBm

4. **Check router settings**:
   - Disable MAC address filtering (or whitelist ESP32)
   - Ensure DHCP is enabled
   - Try static IP if DHCP fails

5. **Debugging**:
   Add debug prints in `wifi_manager.cpp`:
   ```cpp
   Serial.println("SSID: " + String(WIFI_SSID));
   Serial.println("Attempting connection...");
   ```

### ESP32 Won't Connect to Firebase

**Symptom**: "WiFi connected" but "Firebase connection failed"

**Solutions**:

1. **Check Firebase credentials** in `config.h`:
   ```cpp
   #define FIREBASE_HOST "YOUR_PROJECT.firebaseio.com"  // No https://, no /
   #define FIREBASE_AUTH "YOUR_DATABASE_SECRET"
   ```

2. **Get Database Secret**:
   - Firebase Console → Project Settings → Service Accounts → Database Secrets
   - Copy secret and paste into `FIREBASE_AUTH`

3. **Check Firebase Database**:
   - Ensure Realtime Database is created
   - Database URL matches `FIREBASE_HOST`

4. **Check Security Rules**:
   - Database rules may be blocking writes
   - Temporarily set rules to (for testing only!):
     ```json
     {
       "rules": {
         ".read": true,
         ".write": true
       }
     }
     ```
   - **IMPORTANT**: Reset rules to secure version after testing!

5. **Update Firebase library**:
   In `platformio.ini`, ensure:
   ```ini
   lib_deps =
       mobizt/Firebase ESP32 Client@^4.3.0
   ```

### ESP32 Keeps Resetting/Crashing

**Symptom**: Serial monitor shows continuous "rst:0x10 (RTCWDT_RTC_RESET)" or similar

**Causes**:
1. Watchdog timer trigger (no commands for >10 seconds)
2. Power supply instability
3. Memory overflow
4. Motor electrical noise

**Solutions**:

1. **Increase watchdog timeout**:
   ```cpp
   #define WATCHDOG_TIMEOUT_S 30  // Increase from 10 to 30
   ```

2. **Stabilize power**:
   - Use quality USB cable
   - Add capacitor (100µF) across ESP32 VCC/GND
   - Use separate power supply for motors

3. **Check memory usage**:
   ```cpp
   void loop() {
       Serial.printf("Free heap: %d bytes\n", ESP.getFreeHeap());
       // Should be >50000 bytes minimum
   }
   ```

4. **Reduce motor electrical noise**:
   - Move ESP32 away from motors
   - Add ferrite beads on motor wires
   - Use shielded cables for UART

### Serial Monitor Shows Garbage Characters

**Symptom**: Random characters or symbols instead of readable text

**Cause**: Baud rate mismatch

**Solution**:

1. **Check serial monitor baud rate**: Must be **115200**
2. **In PlatformIO**:
   ```bash
   pio device monitor --baud 115200
   ```
3. **In Arduino IDE**: Set dropdown to 115200 baud

---

## Motor Control Issues

### Motors Don't Respond to Commands

**Symptom**: ESP32 sends commands but motors don't move

**Solutions**:

1. **Check wiring**:
   ```
   ESP32 GPIO17 (TX) → Hoverboard RX
   ESP32 GPIO16 (RX) → Hoverboard TX (if used)
   ESP32 GND        → Hoverboard GND
   ```
   - Try swapping TX/RX if motors don't respond

2. **Check voltage levels**:
   - Use multimeter to measure hoverboard RX pin
   - If 5V: Use logic level shifter (ESP32 is 3.3V)

3. **Check UART baud rate**:
   In `uart_protocol.cpp`:
   ```cpp
   Serial2.begin(115200, SERIAL_8N1, RX_PIN, TX_PIN);
   ```

4. **Test with oscilloscope** (if available):
   - Verify data is being sent on TX pin
   - Check for proper square wave

5. **Verify hoverboard firmware**:
   - Hoverboard must have UART-enabled firmware
   - May need to flash custom firmware (see HARDWARE.md)

### Motors Move Erratically

**Symptom**: Motors start/stop randomly, don't follow commands

**Possible Causes**:
1. Incorrect UART packet structure
2. Bad checksum calculation
3. Electrical noise
4. Timing issues

**Solutions**:

1. **Verify packet structure**:
   Check `uart_protocol.cpp` matches your hoverboard's protocol.
   Common formats:
   - **Format 1**: `[START][CMD][SPEED_H][SPEED_L][STEER_H][STEER_L][CHK][END]`
   - **Format 2**: `[START][SPEED_H][SPEED_L][CHK_H][CHK_L][END]`

   Consult your hoverboard ESC documentation.

2. **Fix checksum**:
   ```cpp
   uint16_t calculateChecksum(uint8_t* packet, int length) {
       uint16_t checksum = 0;
       for (int i = 0; i < length; i++) {
           checksum ^= packet[i];  // XOR method
           // OR
           // checksum += packet[i];  // Sum method
       }
       return checksum;
   }
   ```
   Try both XOR and SUM methods.

3. **Add delays between packets**:
   ```cpp
   sendMotorCommand(left_speed, right_speed);
   delay(20);  // 20ms delay between commands
   ```

4. **Reduce electrical noise**: See ESP32 crashing solutions above

### Motors Only Move in One Direction

**Symptom**: FORWARD works, but LEFT/RIGHT don't

**Cause**: Differential steering not implemented correctly

**Solution**:

Check command mapping in `motor_control.cpp`:
```cpp
if (command == "FORWARD") {
    setMotorSpeeds(800, 800);   // Both motors same speed
} else if (command == "LEFT") {
    setMotorSpeeds(400, 800);   // Left slower than right
} else if (command == "RIGHT") {
    setMotorSpeeds(800, 400);   // Right slower than left
}
```

Adjust speed differentials as needed for your wheelchair.

---

## Connectivity Issues

### High Latency (>500ms end-to-end)

**Symptom**: Long delay between gaze and wheelchair movement

**Diagnosis**:

Measure latency at each stage:

1. **Mobile → Cloud**: Check network ping
   ```bash
   ping us-central1-YOUR_PROJECT.cloudfunctions.net
   ```
   Should be <100ms

2. **Cloud Processing**: Check function logs
   Should be <150ms

3. **Firebase → ESP32**: Check serial monitor
   Should be <50ms

**Solutions** based on bottleneck:

- **Network slow**: Use 5GHz WiFi, move closer to router
- **Cloud slow**: Increase function memory, reduce image size
- **ESP32 slow**: Optimize code, check WiFi signal

### Intermittent Disconnections

**Symptom**: Connection drops randomly

**Causes**:
- WiFi interference
- Router issues
- Firebase quota limits

**Solutions**:

1. **Check WiFi stability**:
   ```bash
   # From ESP32 serial monitor
   RSSI: -XX dBm  # Check this value over time
   ```
   If fluctuating wildly, move closer or change channel.

2. **Router settings**:
   - Disable "WiFi Power Saving"
   - Set lease time to 24 hours (DHCP settings)
   - Reserve IP for ESP32 (static DHCP)

3. **Firebase quotas**:
   - Free tier: 100 concurrent connections
   - If exceeded, upgrade plan

---

## Performance Issues

### Low Frame Rate (<15 FPS)

**Cause**: Phone camera or processing limitations

**Solutions**:
- Close background apps
- Reduce camera resolution in app settings
- Use newer/faster phone
- Disable debug logging

### Battery Drain

**Mobile App**:
- Camera usage is intensive
- Expected: 20-30% battery per hour
- Solution: Use phone charger during sessions

**Hoverboard**:
- Expected: 30-60 minutes continuous use
- Solution: Charge after each session

---

## Gaze Detection Issues

### "No Face Detected" Frequently

**Solutions**:
- Improve lighting
- Move closer to camera (30-50cm)
- Keep face centered in frame
- Clean camera lens
- Remove obstructions (masks, scarves)

### Gaze Tracking Inaccurate

**Solutions**:
1. **Recalibrate**: See [CALIBRATION.md](CALIBRATION.md)
2. **Check lighting**: Even, moderate lighting works best
3. **Adjust sensitivity**: Settings → Sensitivity → Adjust slider
4. **Increase dwell time**: Settings → Dwell Time → 2000ms

### One Eye Not Detected

**Causes**:
- Eye obscured (hair, glasses glare)
- Lighting issues (shadows)
- Unusual eye shape/size difference

**Solutions**:
- Adjust lighting to illuminate both eyes evenly
- Move hair away from face
- Adjust glasses to reduce glare
- Recalibrate with current conditions

---

## Getting Help

### Before Requesting Support

1. **Collect diagnostic info**:
   - App version (Settings → About)
   - ESP32 serial monitor output
   - Cloud Function logs
   - Screenshot of issue

2. **Try basic troubleshooting**:
   - Restart app
   - Restart ESP32
   - Recalibrate
   - Check all connections

### How to Request Help

**GitHub Issues**: Best for bugs and feature requests
- Go to: https://github.com/Ziad-Behairy/CloudGaze-Cloud-Based-Eye-Tracking-Navigation-System/issues
- Click "New Issue"
- Include:
  - Clear description of problem
  - Steps to reproduce
  - Expected vs actual behavior
  - Diagnostic info (logs, screenshots)
  - Component affected (Mobile/Cloud/ESP32/Motors)

**Email**: For private concerns
- Contact: [Insert email]
- Include same diagnostic info as above

### Useful Debugging Commands

**Check all logs**:
```bash
# Mobile app
flutter logs

# Cloud Functions
firebase functions:log

# ESP32
pio device monitor

# Firebase Realtime DB (check values manually)
# Go to Firebase Console → Realtime Database
```

**Test each component independently**:
```bash
# Test Cloud Function
curl -X POST [FUNCTION_URL] -H "Content-Type: application/json" -d '{"test": true}'

# Test Firebase connection
# Firebase Console → Realtime Database → Manually set /devices/ESP32_001/command

# Test motors directly
# Run scripts/test_motors.py
```

---

## Common Error Codes

| Code | Component | Meaning | Solution |
|------|-----------|---------|----------|
| 400 | Cloud Function | Bad request | Check request format |
| 401 | Cloud Function | Unauthorized | Check Firebase Auth token |
| 403 | Firebase | Permission denied | Check Security Rules |
| 404 | Cloud Function | Function not found | Verify deployment |
| 500 | Cloud Function | Internal error | Check function logs |
| -1 | ESP32 | WiFi connection failed | Check credentials |
| -2 | ESP32 | Firebase connection failed | Check database URL |

---

## Emergency Procedures

### Wheelchair Won't Stop

**Immediate Actions**:
1. Press emergency stop in app (red button)
2. Physically disconnect ESP32 power
3. Turn off hoverboard main switch
4. Physically block wheels if needed

**After stopping**:
- Check logs to identify cause
- Test emergency stop functionality before resuming
- Ensure watchdog timer is functioning

### System Behaving Dangerously

**DO NOT USE** if:
- Motors activate without commands
- Emergency stop doesn't work
- Latency exceeds 2 seconds
- Frequent unexpected stops/starts

**Recovery**:
- Full system reset (redeploy all components)
- Hardware inspection (check all wiring)
- Fresh calibration
- Supervised testing in safe area

---

For issues not covered here, please open a GitHub issue with full details.

**Safety First**: When in doubt, stop using the system and seek assistance!
