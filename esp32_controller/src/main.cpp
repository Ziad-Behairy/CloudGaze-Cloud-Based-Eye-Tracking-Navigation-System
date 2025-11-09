/**
 * CloudGaze ESP32 Controller
 *
 * Receives commands from Firebase and controls wheelchair motors via UART
 *
 * Hardware:
 * - ESP32-DevKitC
 * - Hoverboard with UART-enabled ESC
 *
 * Author: CloudGaze Team
 * Version: 1.0.0
 */

#include <Arduino.h>
#include <WiFi.h>
#include <FirebaseESP32.h>

// Configuration
#include "config.h"

// Serial for debugging
#define DEBUG_SERIAL Serial
// Serial for motor communication
#define MOTOR_SERIAL Serial2

// Pin definitions
#define LED_PIN 2           // Built-in LED
#define MOTOR_TX_PIN 17     // TX to hoverboard
#define MOTOR_RX_PIN 16     // RX from hoverboard (optional)
#define EMERGENCY_PIN 4     // Emergency stop button (optional)

// Timing constants
#define WATCHDOG_TIMEOUT_MS 5000   // Stop if no command for 5 seconds
#define TELEMETRY_INTERVAL_MS 1000 // Upload telemetry every 1 second
#define COMMAND_CHECK_INTERVAL_MS 50 // Check for new commands every 50ms

// Firebase objects
FirebaseData firebaseData;
FirebaseData streamData;
FirebaseAuth auth;
FirebaseConfig config;

// State variables
String currentCommand = "STOP";
unsigned long lastCommandTime = 0;
unsigned long lastTelemetryTime = 0;
bool wifiConnected = false;
bool firebaseConnected = false;

// Motor speeds (-1000 to 1000)
int leftMotorSpeed = 0;
int rightMotorSpeed = 0;

// Telemetry data
int batteryLevel = 100; // TODO: Read from ADC
int wifiStrength = 0;
unsigned long uptime = 0;
int errorCount = 0;

// Function prototypes
void connectWiFi();
void connectFirebase();
void streamCallback(StreamData data);
void streamTimeoutCallback(bool timeout);
void executeCommand(String command);
void setMotorSpeeds(int left, int right);
void sendUARTCommand(int speed, int steer);
void emergencyStop();
void uploadTelemetry();
void checkWatchdog();
void blinkLED(int times);

/**
 * Setup
 */
void setup() {
  // Initialize Serial for debugging
  DEBUG_SERIAL.begin(115200);
  delay(1000);

  DEBUG_SERIAL.println("\n\n");
  DEBUG_SERIAL.println("================================");
  DEBUG_SERIAL.println("CloudGaze ESP32 Controller v1.0");
  DEBUG_SERIAL.println("================================");

  // Initialize pins
  pinMode(LED_PIN, OUTPUT);
  pinMode(EMERGENCY_PIN, INPUT_PULLUP);

  // Initialize UART for motors
  MOTOR_SERIAL.begin(115200, SERIAL_8N1, MOTOR_RX_PIN, MOTOR_TX_PIN);
  DEBUG_SERIAL.println("[MOTOR] UART initialized (115200 baud)");

  // Connect to WiFi
  connectWiFi();

  // Connect to Firebase
  connectFirebase();

  // Initial LED indication
  blinkLED(3);

  DEBUG_SERIAL.println("[SYSTEM] Setup complete. Ready to receive commands.");
}

/**
 * Main loop
 */
void loop() {
  // Check WiFi connection
  if (WiFi.status() != WL_CONNECTED) {
    wifiConnected = false;
    DEBUG_SERIAL.println("[WIFI] Connection lost! Reconnecting...");
    emergencyStop();
    connectWiFi();
  }

  // Check emergency stop button
  if (digitalRead(EMERGENCY_PIN) == LOW) {
    DEBUG_SERIAL.println("[SAFETY] Emergency stop button pressed!");
    emergencyStop();
    while (digitalRead(EMERGENCY_PIN) == LOW) {
      delay(100); // Wait for release
    }
  }

  // Check watchdog timer
  checkWatchdog();

  // Upload telemetry periodically
  if (millis() - lastTelemetryTime >= TELEMETRY_INTERVAL_MS) {
    uploadTelemetry();
    lastTelemetryTime = millis();
  }

  // Small delay to prevent overwhelming the system
  delay(10);
}

/**
 * Connect to WiFi
 */
void connectWiFi() {
  DEBUG_SERIAL.println("[WIFI] Connecting to: " + String(WIFI_SSID));

  WiFi.begin(WIFI_SSID, WIFI_PASSWORD);

  int attempts = 0;
  while (WiFi.status() != WL_CONNECTED && attempts < 20) {
    delay(500);
    DEBUG_SERIAL.print(".");
    attempts++;
  }

  if (WiFi.status() == WL_CONNECTED) {
    wifiConnected = true;
    DEBUG_SERIAL.println("\n[WIFI] Connected!");
    DEBUG_SERIAL.print("[WIFI] IP Address: ");
    DEBUG_SERIAL.println(WiFi.localIP());
    DEBUG_SERIAL.print("[WIFI] Signal Strength: ");
    DEBUG_SERIAL.print(WiFi.RSSI());
    DEBUG_SERIAL.println(" dBm");

    wifiStrength = WiFi.RSSI();
  } else {
    DEBUG_SERIAL.println("\n[WIFI] Connection failed!");
    wifiConnected = false;
  }
}

/**
 * Connect to Firebase
 */
void connectFirebase() {
  if (!wifiConnected) {
    DEBUG_SERIAL.println("[FIREBASE] Cannot connect - WiFi not connected");
    return;
  }

  DEBUG_SERIAL.println("[FIREBASE] Connecting...");

  // Configure Firebase
  config.host = FIREBASE_HOST;
  config.signer.tokens.legacy_token = FIREBASE_AUTH;

  // Initialize Firebase
  Firebase.begin(&config, &auth);
  Firebase.reconnectWiFi(true);

  // Set up stream to listen for commands
  String commandPath = "/devices/" + String(DEVICE_ID) + "/command";

  if (Firebase.beginStream(streamData, commandPath)) {
    DEBUG_SERIAL.println("[FIREBASE] Stream started successfully");
    DEBUG_SERIAL.println("[FIREBASE] Listening to: " + commandPath);

    Firebase.setStreamCallback(streamData, streamCallback, streamTimeoutCallback);

    firebaseConnected = true;
    blinkLED(2);
  } else {
    DEBUG_SERIAL.println("[FIREBASE] Stream failed to start");
    DEBUG_SERIAL.println("[FIREBASE] Error: " + streamData.errorReason());

    firebaseConnected = false;
    errorCount++;
  }
}

/**
 * Firebase stream callback
 */
void streamCallback(StreamData data) {
  DEBUG_SERIAL.println("[FIREBASE] Stream data available");

  if (data.dataType() == "json") {
    FirebaseJson json = data.jsonObject();

    String direction;
    if (json.get(firebaseData, "direction")) {
      direction = firebaseData.stringData();

      DEBUG_SERIAL.println("[FIREBASE] Command received: " + direction);

      // Execute command
      executeCommand(direction);

      // Update last command time
      lastCommandTime = millis();
    }
  }
}

/**
 * Firebase stream timeout callback
 */
void streamTimeoutCallback(bool timeout) {
  if (timeout) {
    DEBUG_SERIAL.println("[FIREBASE] Stream timeout, reconnecting...");
    firebaseConnected = false;

    // Attempt to reconnect
    connectFirebase();
  }
}

/**
 * Execute wheelchair command
 */
void executeCommand(String command) {
  currentCommand = command;

  if (command == "FORWARD") {
    setMotorSpeeds(800, 800);
    DEBUG_SERIAL.println("[MOTOR] Executing: FORWARD");

  } else if (command == "LEFT") {
    setMotorSpeeds(400, 800);
    DEBUG_SERIAL.println("[MOTOR] Executing: LEFT");

  } else if (command == "RIGHT") {
    setMotorSpeeds(800, 400);
    DEBUG_SERIAL.println("[MOTOR] Executing: RIGHT");

  } else if (command == "STOP" || command == "EMERGENCY_STOP") {
    setMotorSpeeds(0, 0);
    DEBUG_SERIAL.println("[MOTOR] Executing: STOP");

  } else {
    DEBUG_SERIAL.println("[MOTOR] WARNING: Unknown command: " + command);
    emergencyStop();
  }
}

/**
 * Set motor speeds with differential steering
 */
void setMotorSpeeds(int left, int right) {
  leftMotorSpeed = constrain(left, -1000, 1000);
  rightMotorSpeed = constrain(right, -1000, 1000);

  // Calculate UART values
  // For differential steering: speed and steer
  int speed = (leftMotorSpeed + rightMotorSpeed) / 2;
  int steer = (rightMotorSpeed - leftMotorSpeed) / 2;

  sendUARTCommand(speed, steer);

  DEBUG_SERIAL.printf("[MOTOR] Speeds set: L=%d, R=%d (speed=%d, steer=%d)\n",
                       leftMotorSpeed, rightMotorSpeed, speed, steer);
}

/**
 * Send UART command to hoverboard motors
 */
void sendUARTCommand(int speed, int steer) {
  // UART packet structure (adjust based on your hoverboard firmware)
  // This is a common format - check your ESC documentation

  uint8_t packet[10];

  packet[0] = 0x02; // START_BYTE
  packet[1] = 0x01; // COMMAND_TYPE (speed control)

  // Speed (16-bit)
  packet[2] = (speed >> 8) & 0xFF; // HIGH byte
  packet[3] = speed & 0xFF;        // LOW byte

  // Steer (16-bit)
  packet[4] = (steer >> 8) & 0xFF; // HIGH byte
  packet[5] = steer & 0xFF;        // LOW byte

  // Calculate checksum (XOR of all previous bytes)
  uint16_t checksum = 0;
  for (int i = 0; i < 6; i++) {
    checksum ^= packet[i];
  }

  packet[6] = (checksum >> 8) & 0xFF; // CHECKSUM HIGH
  packet[7] = checksum & 0xFF;        // CHECKSUM LOW
  packet[8] = 0x0D; // END_BYTE_1
  packet[9] = 0x0A; // END_BYTE_2

  // Send packet
  MOTOR_SERIAL.write(packet, 10);

  // Optional: Add delay between packets if needed
  // delay(20);
}

/**
 * Emergency stop
 */
void emergencyStop() {
  setMotorSpeeds(0, 0);
  currentCommand = "EMERGENCY_STOP";

  digitalWrite(LED_PIN, HIGH); // LED ON for emergency

  DEBUG_SERIAL.println("[SAFETY] EMERGENCY STOP ACTIVATED");
}

/**
 * Upload telemetry to Firebase
 */
void uploadTelemetry() {
  if (!firebaseConnected) return;

  uptime = millis();
  wifiStrength = WiFi.RSSI();

  String telemetryPath = "/devices/" + String(DEVICE_ID) + "/telemetry";

  FirebaseJson json;
  json.set("speed", (leftMotorSpeed + rightMotorSpeed) / 2);
  json.set("battery", batteryLevel);
  json.set("wifi_strength", wifiStrength);
  json.set("uptime", uptime);
  json.set("motor_left", leftMotorSpeed);
  json.set("motor_right", rightMotorSpeed);
  json.set("error_count", errorCount);
  json.set("last_update", millis());

  if (Firebase.setJSON(firebaseData, telemetryPath, json)) {
    DEBUG_SERIAL.println("[TELEMETRY] Uploaded successfully");
  } else {
    DEBUG_SERIAL.println("[TELEMETRY] Upload failed: " + firebaseData.errorReason());
    errorCount++;
  }
}

/**
 * Check watchdog timer
 */
void checkWatchdog() {
  if (currentCommand != "STOP" && currentCommand != "EMERGENCY_STOP") {
    if (millis() - lastCommandTime > WATCHDOG_TIMEOUT_MS) {
      DEBUG_SERIAL.println("[WATCHDOG] Timeout! No commands for 5 seconds");
      emergencyStop();
    }
  }
}

/**
 * Blink LED
 */
void blinkLED(int times) {
  for (int i = 0; i < times; i++) {
    digitalWrite(LED_PIN, HIGH);
    delay(100);
    digitalWrite(LED_PIN, LOW);
    delay(100);
  }
}
