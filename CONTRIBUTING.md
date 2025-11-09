# Contributing to CloudGaze

First off, thank you for considering contributing to CloudGaze! It's people like you that make CloudGaze such a great assistive technology tool.

## Table of Contents

- [Code of Conduct](#code-of-conduct)
- [How Can I Contribute?](#how-can-i-contribute)
  - [Reporting Bugs](#reporting-bugs)
  - [Suggesting Enhancements](#suggesting-enhancements)
  - [Pull Requests](#pull-requests)
- [Development Setup](#development-setup)
- [Coding Standards](#coding-standards)
- [Testing Guidelines](#testing-guidelines)
- [Documentation](#documentation)
- [Community](#community)

## Code of Conduct

This project and everyone participating in it is governed by the [CloudGaze Code of Conduct](CODE_OF_CONDUCT.md). By participating, you are expected to uphold this code. Please report unacceptable behavior to the project maintainers.

## How Can I Contribute?

### Reporting Bugs

Before creating bug reports, please check the existing issues to avoid duplicates. When you create a bug report, include as many details as possible:

**Bug Report Template:**

```markdown
**Describe the bug**
A clear and concise description of what the bug is.

**To Reproduce**
Steps to reproduce the behavior:
1. Go to '...'
2. Click on '...'
3. Scroll down to '...'
4. See error

**Expected behavior**
A clear description of what you expected to happen.

**Screenshots/Logs**
If applicable, add screenshots or log output to help explain your problem.

**Environment:**
 - Component: [Mobile App / Cloud Functions / ESP32]
 - OS: [e.g. iOS 17, Android 13, ESP-IDF 4.4]
 - Version: [e.g. 1.0.0]
 - Device: [e.g. iPhone 13, Pixel 7, ESP32-DevKitC]

**Additional context**
Add any other context about the problem here.
```

### Suggesting Enhancements

Enhancement suggestions are tracked as GitHub issues. When creating an enhancement suggestion, include:

- **Clear title**: Use a descriptive title for the issue
- **Detailed description**: Explain the enhancement and why it would be useful
- **Use cases**: Provide specific examples of how the feature would be used
- **Alternatives**: Describe any alternative solutions you've considered
- **Implementation ideas**: If you have ideas on how to implement, share them!

**Categories of Enhancements:**
- 🎯 **Accuracy**: Improvements to gaze detection accuracy
- ⚡ **Performance**: Speed/latency optimizations
- 🔒 **Safety**: Additional safety features
- ♿ **Accessibility**: Better support for diverse user needs
- 🎨 **UX/UI**: Interface improvements
- 🛠️ **Developer Experience**: Better tooling, documentation, etc.

### Pull Requests

We actively welcome your pull requests! Here's the process:

1. **Fork the repository** and create your branch from `main`
2. **Make your changes** following our coding standards
3. **Add tests** if you've added code that should be tested
4. **Update documentation** if you've changed APIs or functionality
5. **Ensure tests pass** - run the full test suite
6. **Commit your changes** using clear, descriptive commit messages
7. **Push to your fork** and submit a pull request

**Pull Request Guidelines:**

- Fill out the PR template completely
- Link to any related issues
- Include screenshots/videos for UI changes
- Ensure CI/CD checks pass
- Request review from maintainers
- Be responsive to feedback

**PR Title Format:**
```
[Component] Type: Brief description

Examples:
[Mobile] Fix: Correct camera permission handling on Android 13
[Cloud] Feature: Add adaptive gaze sensitivity
[ESP32] Refactor: Improve UART error handling
[Docs] Update: Add troubleshooting for WiFi connection issues
```

**Types:**
- `Feature`: New functionality
- `Fix`: Bug fix
- `Refactor`: Code restructuring without behavior change
- `Docs`: Documentation only
- `Test`: Adding or updating tests
- `Chore`: Maintenance tasks (dependencies, config, etc.)

## Development Setup

### Prerequisites

Ensure you have all required tools installed (see main README.md):
- Flutter 3.16+
- Python 3.11+
- PlatformIO
- Firebase CLI
- Git

### Setup Steps

1. **Clone your fork:**
   ```bash
   git clone https://github.com/YOUR_USERNAME/CloudGaze-Cloud-Based-Eye-Tracking-Navigation-System.git
   cd CloudGaze-Cloud-Based-Eye-Tracking-Navigation-System
   ```

2. **Add upstream remote:**
   ```bash
   git remote add upstream https://github.com/Ziad-Behairy/CloudGaze-Cloud-Based-Eye-Tracking-Navigation-System.git
   ```

3. **Create a feature branch:**
   ```bash
   git checkout -b feature/your-feature-name
   ```

4. **Install dependencies:**
   ```bash
   # Mobile app
   cd mobile_app && flutter pub get && cd ..

   # Cloud functions
   cd cloud_functions/functions && pip install -r requirements.txt && cd ../..

   # Web dashboard
   cd web_dashboard && npm install && cd ..
   ```

5. **Configure environment:**
   - Copy example config files from `examples/` directory
   - Add your Firebase credentials (DO NOT commit these!)
   - Update WiFi credentials for ESP32 testing

### Keeping Your Fork Updated

```bash
git fetch upstream
git checkout main
git merge upstream/main
git push origin main
```

## Coding Standards

### General Principles

- **Readability**: Code is read more often than written
- **Simplicity**: Prefer simple solutions over clever ones
- **Consistency**: Follow existing patterns in the codebase
- **Documentation**: Comment complex logic, document public APIs
- **Security**: Never commit secrets, validate all inputs
- **Error Handling**: Handle errors gracefully with helpful messages

### Language-Specific Guidelines

#### Dart (Flutter)

```dart
// Follow official Dart style guide
// https://dart.dev/guides/language/effective-dart/style

// Good: Clear naming, proper types
class GazeData {
  final double x;
  final double y;
  final double confidence;
  final DateTime timestamp;

  const GazeData({
    required this.x,
    required this.y,
    required this.confidence,
    required this.timestamp,
  });

  // Factory constructors for deserialization
  factory GazeData.fromJson(Map<String, dynamic> json) {
    return GazeData(
      x: json['x'] as double,
      y: json['y'] as double,
      confidence: json['confidence'] as double,
      timestamp: DateTime.parse(json['timestamp'] as String),
    );
  }
}

// Use descriptive names
Future<void> processGazeFrame(Uint8List imageData) async {
  // Implementation
}

// Prefer const constructors
const Text('Emergency Stop', style: TextStyle(color: Colors.red))
```

**Flutter Best Practices:**
- Use `const` constructors where possible
- Properly dispose controllers in `dispose()`
- Use `Provider` for state management
- Handle async errors with try-catch
- Use `SafeArea` for UI padding

#### Python (Cloud Functions)

```python
# Follow PEP 8 style guide
# https://peps.python.org/pep-0008/

from typing import Dict, Tuple, Optional
import logging

logger = logging.getLogger(__name__)

def detect_gaze(
    image_data: bytes,
    calibration: Optional[Dict[str, float]] = None
) -> Tuple[str, float]:
    """
    Detect gaze direction from facial image using MediaPipe.

    Args:
        image_data: Raw image bytes (JPEG/PNG)
        calibration: Optional user calibration parameters

    Returns:
        Tuple of (direction, confidence) where direction is
        one of ['FORWARD', 'LEFT', 'RIGHT', 'STOP'] and
        confidence is float [0.0, 1.0]

    Raises:
        ValueError: If image_data is invalid
        RuntimeError: If MediaPipe processing fails
    """
    if not image_data:
        raise ValueError("image_data cannot be empty")

    try:
        # Process image
        direction, confidence = _process_with_mediapipe(image_data)

        # Apply calibration if provided
        if calibration:
            direction = _apply_calibration(direction, calibration)

        logger.info(f"Gaze detected: {direction} (confidence: {confidence:.2f})")
        return direction, confidence

    except Exception as e:
        logger.error(f"Gaze detection failed: {str(e)}")
        raise RuntimeError(f"Processing error: {str(e)}")
```

**Python Best Practices:**
- Use type hints for function signatures
- Write docstrings for all public functions
- Use logging instead of print()
- Handle exceptions appropriately
- Use context managers for resources
- Follow PEP 8 (use `black` formatter)

#### C++ (ESP32)

```cpp
// Follow Google C++ Style Guide
// https://google.github.io/styleguide/cppguide.html

#include <Arduino.h>
#include "motor_control.h"

// Constants in UPPER_CASE
const int MOTOR_SPEED_MAX = 1000;
const int MOTOR_SPEED_MIN = -1000;
const unsigned long COMMAND_TIMEOUT_MS = 5000;

// Class names in PascalCase
class MotorController {
public:
    // Public methods with descriptive names
    MotorController(int leftPin, int rightPin);

    // Initialize hardware
    bool begin();

    // Execute movement command
    void executeCommand(const char* direction);

    // Emergency stop - immediately halt all motors
    void emergencyStop();

private:
    // Private members with trailing underscore
    int left_pin_;
    int right_pin_;
    unsigned long last_command_time_;

    // Private helper methods
    void setMotorSpeed(int leftSpeed, int rightSpeed);
    void applySmoothing(int& speed);
};

// Implementation
void MotorController::executeCommand(const char* direction) {
    // Input validation
    if (direction == nullptr) {
        Serial.println("ERROR: Null direction command");
        emergencyStop();
        return;
    }

    // Update timestamp
    last_command_time_ = millis();

    // Execute based on direction
    if (strcmp(direction, "FORWARD") == 0) {
        setMotorSpeed(800, 800);
    } else if (strcmp(direction, "LEFT") == 0) {
        setMotorSpeed(400, 800);
    } else if (strcmp(direction, "RIGHT") == 0) {
        setMotorSpeed(800, 400);
    } else if (strcmp(direction, "STOP") == 0) {
        setMotorSpeed(0, 0);
    } else {
        Serial.printf("WARNING: Unknown command: %s\n", direction);
        emergencyStop();
    }
}
```

**C++ Best Practices:**
- Use RAII for resource management
- Prefer const correctness
- Check return values
- Use Serial for debugging
- Implement watchdog timer
- Validate all inputs

### Code Review Checklist

Before submitting, ensure:

- [ ] Code follows style guide for the language
- [ ] All functions have appropriate comments/docstrings
- [ ] No hardcoded credentials or secrets
- [ ] Error handling is comprehensive
- [ ] Input validation is present
- [ ] Memory leaks are prevented (C++)
- [ ] Resources are properly disposed (Dart)
- [ ] Tests cover new functionality
- [ ] Documentation is updated
- [ ] No console.log/print statements in production code
- [ ] Performance impact is acceptable

## Testing Guidelines

### Unit Tests

Write unit tests for:
- Data models and serialization
- Utility functions
- Business logic
- API request/response handling

**Example (Python):**
```python
# cloud_functions/functions/tests/test_gaze_detector.py
import unittest
from models.gaze_detector import GazeDetector

class TestGazeDetector(unittest.TestCase):
    def setUp(self):
        self.detector = GazeDetector()

    def test_detect_gaze_forward(self):
        # Test with sample image
        with open('test_data/forward_gaze.jpg', 'rb') as f:
            image_data = f.read()

        direction, confidence = self.detector.detect(image_data)

        self.assertEqual(direction, 'FORWARD')
        self.assertGreater(confidence, 0.8)

    def test_invalid_image_raises_error(self):
        with self.assertRaises(ValueError):
            self.detector.detect(b'')
```

### Integration Tests

Test component interactions:
- Mobile app → Cloud Functions
- Cloud Functions → Firebase DB
- ESP32 → Firebase DB → Motors

### Hardware Testing

For ESP32 changes:
1. Test on actual hardware when possible
2. Use serial monitor for debugging
3. Test WiFi reconnection scenarios
4. Verify motor responses
5. Test emergency stop behavior

### Running Tests

```bash
# Python tests
cd cloud_functions/functions
python -m pytest tests/

# Flutter tests
cd mobile_app
flutter test

# ESP32 tests (PlatformIO)
cd esp32_controller
pio test
```

## Documentation

Good documentation is essential for an accessible project like CloudGaze.

### When to Update Documentation

Update documentation when you:
- Add a new feature
- Change an API
- Fix a common issue
- Add configuration options
- Change setup procedures

### Documentation Locations

- **README.md**: High-level overview, quick start
- **docs/ARCHITECTURE.md**: System design details
- **docs/SETUP.md**: Installation and configuration
- **docs/API.md**: API reference
- **docs/HARDWARE.md**: Hardware setup
- **docs/CALIBRATION.md**: User calibration procedures
- **docs/TROUBLESHOOTING.md**: Common problems and solutions
- **Code comments**: Complex logic explanation
- **Docstrings**: Function/class API documentation

### Documentation Style

- Use clear, simple language
- Include code examples
- Add diagrams where helpful (ASCII art is fine!)
- Explain the "why", not just the "what"
- Keep it up-to-date with code changes

## Community

### Getting Help

- **GitHub Issues**: For bugs and feature requests
- **Discussions**: For questions and general discussion
- **Email**: For security issues or private concerns

### Recognition

Contributors will be recognized in:
- README.md contributors section
- Release notes
- Special mentions for significant contributions

### First-Time Contributors

New to open source? We're here to help!

Look for issues tagged with:
- `good first issue`: Easy starting points
- `help wanted`: We need help with these
- `documentation`: Documentation improvements
- `beginner-friendly`: Suitable for newcomers

Don't hesitate to ask questions! We were all beginners once.

## License

By contributing to CloudGaze, you agree that your contributions will be licensed under the MIT License.

---

Thank you for helping make CloudGaze better for everyone! 🙏♿👁️
