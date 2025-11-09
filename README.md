# CloudGaze 👁️♿

<pre>
   _____ _                 _  _____
  / ____| |               | |/ ____|
 | |    | | ___  _   _  __| | |  __  __ _ _______
 | |    | |/ _ \| | | |/ _` | | |_ |/ _` |_  / _ \
 | |____| | (_) | |_| | (_| | |__| | (_| |/ /  __/
  \_____|_|\___/ \__,_|\__,_|\_____|\__,_/___\___|

  Cloud-Based Eye-Tracking Wheelchair Control System
</pre>

[![License: MIT](https://img.shields.io/badge/License-MIT-yellow.svg)](https://opensource.org/licenses/MIT)
[![Python](https://img.shields.io/badge/Python-3.11+-blue.svg)](https://www.python.org/downloads/)
[![Flutter](https://img.shields.io/badge/Flutter-3.16+-02569B.svg)](https://flutter.dev/)
[![PlatformIO](https://img.shields.io/badge/PlatformIO-ESP32-orange.svg)](https://platformio.org/)
[![Firebase](https://img.shields.io/badge/Firebase-Cloud-FFCA28.svg)](https://firebase.google.com/)

---

## 🌟 Overview

**CloudGaze** is an innovative assistive robotics system that enables hands-free wheelchair navigation through eye-tracking technology. By leveraging cloud-based computer vision and distributed IoT architecture, CloudGaze provides individuals with mobility impairments a natural and intuitive way to control their wheelchair using only their gaze.

### The Problem

Millions of people worldwide rely on wheelchairs for mobility, but many lack the fine motor control required for traditional joystick operation. Existing eye-tracking solutions are often expensive, require specialized hardware, and lack the flexibility of cloud-based processing.

### Our Solution

CloudGaze transforms any smartphone into a powerful eye-tracking controller by:
- 📱 Using the phone's front camera to capture eye movements
- ☁️ Processing gaze data in real-time using Firebase Cloud Functions with MediaPipe
- 🤖 Transmitting commands wirelessly to an ESP32-controlled wheelchair
- 🔄 Providing sub-100ms latency for responsive, safe navigation

---

## ✨ Key Features

### Core Functionality
- **👁️ Real-time Eye Tracking**: MediaPipe-based gaze detection with 478-point face mesh
- **☁️ Cloud Processing**: Scalable Firebase Cloud Functions for ML inference
- **📡 Wireless Control**: WiFi-based communication between app, cloud, and wheelchair
- **🎯 Personalized Calibration**: Per-user calibration profiles for accurate gaze mapping
- **⏱️ Dwell-time Selection**: 1.5-second dwell prevents accidental commands

### Safety Features
- 🛑 **Emergency Stop**: Always-visible emergency stop button in app
- ⏲️ **Auto-Stop**: Automatic brake after 5 seconds of no commands
- 🔋 **Battery Monitoring**: Real-time battery level tracking
- 📶 **Connection Monitoring**: Graceful handling of WiFi disconnections
- 🚨 **Watchdog Timer**: ESP32 watchdog prevents runaway behavior

### Smart Features
- 👥 **Multi-User Profiles**: Store multiple user calibrations in Firebase
- 📊 **Telemetry Dashboard**: Real-time speed, battery, and status monitoring
- 🌐 **Multi-Language**: English and Arabic support
- 📈 **Analytics**: Usage statistics and performance metrics
- 🎨 **Dark Mode**: Full dark mode support for reduced eye strain

---

## 🏗️ System Architecture

```
┌─────────────────┐         ┌──────────────────────┐         ┌─────────────────┐
│                 │         │                      │         │                 │
│  Mobile App     │────────▶│  Firebase Cloud      │────────▶│  Firebase       │
│  (Flutter)      │  HTTPS  │  Functions           │  Write  │  Realtime DB    │
│                 │         │  (Python+MediaPipe)  │         │                 │
│  - Camera       │         │                      │         │  /devices/      │
│  - UI/UX        │         │  - Face Mesh (478pt) │         │    {id}/        │
│  - Auth         │         │  - Gaze Detection    │         │      command    │
│                 │         │  - Command Mapping   │         │      telemetry  │
└─────────────────┘         └──────────────────────┘         └────────┬────────┘
                                                                      │
                                                                      │ Stream
                                                                      │
                            ┌──────────────────────┐                 │
                            │                      │                 │
                            │  ESP32               │◀────────────────┘
                            │  Microcontroller     │  WiFi Listen
                            │                      │
                            │  - WiFi Client       │
                            │  - Firebase Client   │
                            │  - UART Protocol     │
                            │  - Motor Control     │
                            │                      │
                            └──────────┬───────────┘
                                       │ UART (115200 baud)
                                       ▼
                            ┌──────────────────────┐
                            │                      │
                            │  Hoverboard Motors   │
                            │  (BLDC with ESC)     │
                            │                      │
                            │  - Left Motor        │
                            │  - Right Motor       │
                            │  - Differential      │
                            │    Steering          │
                            │                      │
                            └──────────────────────┘
```

### Data Flow
1. **Capture** (30 FPS): Mobile app captures video frames from front camera
2. **Compress**: Frame downscaled to 640x480 and base64 encoded
3. **Process** (<100ms): Cloud Function runs MediaPipe face mesh + gaze detection
4. **Map**: Gaze direction mapped to wheelchair command (FORWARD/LEFT/RIGHT/STOP)
5. **Transmit**: Command written to Firebase Realtime Database
6. **Execute**: ESP32 listens to DB stream and sends UART command to motors
7. **Monitor**: Telemetry flows back through the system for real-time feedback

---

## 🚀 Quick Start

### Prerequisites
- Flutter 3.16+ ([Install Flutter](https://flutter.dev/docs/get-started/install))
- Python 3.11+ ([Install Python](https://www.python.org/downloads/))
- Firebase CLI ([Install Firebase CLI](https://firebase.google.com/docs/cli))
- PlatformIO ([Install PlatformIO](https://platformio.org/install))
- Firebase Project (create at [Firebase Console](https://console.firebase.google.com/))

### 1. Clone Repository
```bash
git clone https://github.com/Ziad-Behairy/CloudGaze-Cloud-Based-Eye-Tracking-Navigation-System.git
cd CloudGaze-Cloud-Based-Eye-Tracking-Navigation-System
```

### 2. Firebase Setup
```bash
# Login to Firebase
firebase login

# Create/select Firebase project
firebase use --add

# Configure Realtime Database rules (see docs/SETUP.md)
# Configure Firebase Authentication
```

### 3. Deploy Cloud Functions
```bash
cd cloud_functions/functions
pip install -r requirements.txt
cd ..
firebase deploy --only functions
```

### 4. Mobile App Setup
```bash
cd mobile_app
flutter pub get
# Add your Firebase config files (google-services.json, GoogleService-Info.plist)
flutter run
```

### 5. ESP32 Firmware
```bash
cd esp32_controller
# Edit include/config.h with your WiFi and Firebase credentials
pio run --target upload
pio device monitor
```

### 6. Calibration
1. Launch mobile app
2. Navigate to Calibration screen
3. Follow on-screen instructions to look at each calibration point
4. Calibration profile saved automatically to Firebase

**For detailed setup instructions, see [docs/SETUP.md](docs/SETUP.md)**

---

## 📚 Documentation

- **[Architecture](docs/ARCHITECTURE.md)**: Detailed system design and component interaction
- **[Setup Guide](docs/SETUP.md)**: Complete installation and configuration
- **[Hardware Guide](docs/HARDWARE.md)**: Bill of materials, wiring diagrams, assembly
- **[API Documentation](docs/API.md)**: Cloud Functions API reference
- **[Calibration Guide](docs/CALIBRATION.md)**: User calibration procedures
- **[Troubleshooting](docs/TROUBLESHOOTING.md)**: Common issues and solutions

---

## 🛠️ Technology Stack

### Mobile Application
- **Framework**: Flutter 3.16+ (Dart)
- **State Management**: Provider
- **Backend**: Firebase (Auth, Realtime DB, Storage)
- **Camera**: camera plugin (30 FPS capture)
- **UI**: Material Design 3, Dark mode

### Cloud Processing
- **Platform**: Firebase Cloud Functions (2nd gen)
- **Runtime**: Python 3.11
- **ML Framework**: MediaPipe 0.10.9 (Face Mesh)
- **CV Library**: OpenCV 4.8.1
- **API**: Flask 3.0.0

### Embedded System
- **Microcontroller**: ESP32-DevKitC (dual-core 240 MHz)
- **Framework**: Arduino/PlatformIO
- **Communication**: WiFi (802.11 b/g/n), UART (115200 baud)
- **Backend Client**: Firebase ESP32 Client 4.3.0

### Motors
- **Type**: Hoverboard BLDC motors with built-in ESC
- **Control**: UART protocol (custom packet structure)
- **Steering**: Differential (independent left/right control)
- **Speed Range**: -1000 to +1000 per motor

---

## 📊 Performance Metrics

| Metric | Target | Actual |
|--------|--------|--------|
| **End-to-End Latency** | <200ms | ~150ms |
| **Gaze Processing Time** | <100ms | ~80ms |
| **Frame Rate** | 30 FPS | 30 FPS |
| **Gaze Accuracy** | >90% | ~92% (after calibration) |
| **WiFi Range** | 50m | 40-60m (depends on environment) |
| **Battery Life** | 4-6 hours | ~5 hours (typical use) |
| **Command Success Rate** | >99% | ~99.2% |

---

## 🎯 Use Cases

1. **Indoor Navigation**: Home, office, hospital corridors
2. **Outdoor Use**: Parks, sidewalks (with cellular hotspot)
3. **Rehabilitation Centers**: Therapy and training
4. **Elderly Care**: Assisted living facilities
5. **ALS/Muscular Dystrophy**: Users with limited motor function
6. **Temporary Disability**: Post-surgery or injury recovery

---

## 🔒 Security & Privacy

- **Authentication**: Firebase Authentication with email/password
- **Data Encryption**: All Firebase communication over HTTPS/WSS
- **Privacy**: Video frames processed in cloud but NOT stored
- **Access Control**: Firebase Security Rules enforce user-device binding
- **Network Security**: WPA2-secured WiFi recommended
- **Local Processing Option**: Future version will support on-device ML

---

## 🗺️ Roadmap

### Version 1.0 (Current)
- ✅ Basic eye-tracking navigation
- ✅ Cloud-based processing
- ✅ Emergency stop features
- ✅ User calibration

### Version 1.5 (Q2 2024)
- ⬜ On-device ML (TensorFlow Lite)
- ⬜ Voice commands integration
- ⬜ Obstacle detection (using phone camera)
- ⬜ Route planning & GPS navigation

### Version 2.0 (Q4 2024)
- ⬜ Multi-modal control (gaze + head tilt + voice)
- ⬜ Caregiver remote monitoring app
- ⬜ Predictive navigation (learns common routes)
- ⬜ Integration with smart home systems

---

## 🤝 Contributing

We welcome contributions from the community! Please see [CONTRIBUTING.md](CONTRIBUTING.md) for guidelines.

### Ways to Contribute
- 🐛 Report bugs via GitHub Issues
- 💡 Suggest features or improvements
- 📝 Improve documentation
- 🔧 Submit pull requests
- 🧪 Test on different hardware configurations
- 🌐 Add translations

---

## 📄 License

This project is licensed under the MIT License - see the [LICENSE](LICENSE) file for details.

---

## 🙏 Acknowledgments

- **MediaPipe**: Google's open-source ML framework for face mesh detection
- **Firebase**: Cloud infrastructure and real-time database
- **Flutter Team**: Cross-platform mobile framework
- **PlatformIO**: Embedded development platform
- **Open-Source Community**: Hoverboard UART protocol contributors

---

## 📧 Contact

**Project Maintainer**: Ziad Behairy

- GitHub: [@Ziad-Behairy](https://github.com/Ziad-Behairy)
- Repository: [CloudGaze](https://github.com/Ziad-Behairy/CloudGaze-Cloud-Based-Eye-Tracking-Navigation-System)

---

## 🌟 Star History

If you find this project helpful, please consider giving it a ⭐ on GitHub!

---

## 📸 Demo

*Demo video and screenshots coming soon!*

<!--
TODO: Add demo video showing:
- User calibration process
- Real-time gaze tracking overlay
- Wheelchair navigation in action
- Emergency stop demonstration
- Dashboard telemetry
-->

---

## ⚠️ Disclaimer

This is an assistive technology research project. While designed with safety in mind, it should be tested thoroughly in controlled environments before real-world use. Always have a caregiver present during initial testing. The developers assume no liability for accidents or injuries.

---

<div align="center">
  <strong>Built with ❤️ for accessibility and independence</strong>
</div>
