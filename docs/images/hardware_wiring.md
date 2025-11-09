# Hardware Wiring Diagrams

## ESP32 to Hoverboard Connection

```
┌──────────────────────────────────────────────────────────────────────┐
│                    Basic Wiring Diagram                               │
└──────────────────────────────────────────────────────────────────────┘

ESP32-DevKitC                                    Hoverboard ESC
┌────────────────────┐                      ┌─────────────────────────┐
│                    │                      │                         │
│                    │                      │    ┌─────────────────┐  │
│   GPIO17 (TX2) ────┼──────────────────────┼───▶│ RX (UART)       │  │
│                    │                      │    │                 │  │
│   GPIO16 (RX2) ◀───┼──────────────────────┼────│ TX (UART)       │  │
│                    │                      │    │  [Optional]     │  │
│                    │                      │    └─────────────────┘  │
│   GND ─────────────┼──────────────────────┼───────── GND            │
│                    │                      │                         │
│   3.3V        [NOT CONNECTED]             │    5V Logic             │
│   (Internal)       │                      │    (ESC may vary)       │
│                    │                      │                         │
│                    │                      │    ┌─────────────────┐  │
│   GPIO2 ───────────┼─────────┐            │    │  Left Motor     │  │
│   (Status LED)     │         │            │    │  ESC            │  │
│                    │        ┌▼┐           │    └─────────────────┘  │
│                    │        │ │ Built-in  │                         │
│   GPIO4 ───────────┼───┬────└─┘ LED       │    ┌─────────────────┐  │
│   (E-Stop Btn)     │   │                  │    │  Right Motor    │  │
│                    │  ┌▼┐                 │    │  ESC            │  │
│                    │  │ │ Button to GND   │    └─────────────────┘  │
│                    │  └─┘                 │                         │
│                    │                      │                         │
│   5V (VIN) ────────┼───┐                  │    ┌─────────────────┐  │
│                    │   │                  │    │  36V Battery    │  │
│   USB Power ───────┼───┘                  │    │  (10S Li-ion)   │  │
│   (Development)    │                      │    │                 │  │
│                    │                      │    │  + ──┐          │  │
│                    │                      │    │      │          │  │
└────────────────────┘                      │    │  - ──┘          │  │
                                            │    └─────────────────┘  │
                                            │                         │
                                            └─────────────────────────┘
```

## With Logic Level Shifter (Recommended for 5V ESCs)

```
┌──────────────────────────────────────────────────────────────────────────────┐
│                   Wiring with 3.3V ↔ 5V Level Shifter                        │
└──────────────────────────────────────────────────────────────────────────────┘

ESP32                  Level Shifter                 Hoverboard ESC
(3.3V Logic)          (Bidirectional)                (5V Logic)
┌──────────────┐      ┌──────────────┐             ┌─────────────────┐
│              │      │              │             │                 │
│ GPIO17 (TX) ─┼─────▶│ LV1     HV1 ─┼────────────▶│ RX (UART)       │
│              │      │              │             │                 │
│ GPIO16 (RX) ◀┼──────│ LV2     HV2 ◀┼─────────────│ TX (UART)       │
│              │      │              │             │   [Optional]    │
│              │      │              │             │                 │
│  3.3V ───────┼─────▶│ LV          │             │                 │
│              │      │              │             │                 │
│  GND ────────┼──────│ GND     GND ─┼─────────────│ GND             │
│              │      │              │             │                 │
│              │      │          HV ◀┼─────────────│ 5V (from ESC)   │
│              │      │              │             │   or separate   │
│              │      │              │             │   5V supply     │
└──────────────┘      └──────────────┘             └─────────────────┘

Level Shifter Pinout:
┌──────────────┐
│  LV1    HV1  │ ◀── Channel 1 (TX: ESP32 → ESC)
│  LV2    HV2  │ ◀── Channel 2 (RX: ESC → ESP32)
│  LV3    HV3  │ ◀── Unused
│  LV4    HV4  │ ◀── Unused
│              │
│  LV      HV  │ ◀── Power inputs
│ (3.3V)  (5V) │
│              │
│  GND    GND  │ ◀── Common ground
└──────────────┘
```

## Production Power Supply Setup

```
┌──────────────────────────────────────────────────────────────────────────────┐
│                   Production Power Configuration                              │
└──────────────────────────────────────────────────────────────────────────────┘

                            Hoverboard 36V Battery
                            ┌──────────────────────┐
                            │  + 42V (fully charged) │
                            │    36V (nominal)       │
                            │    30V (low)           │
                            │  -  GND                │
                            └──┬────────────────┬───┘
                               │                │
                               │                │
                    ┌──────────▼────────┐       │
                    │  Voltage Regulator │       │
                    │   (Buck Converter) │       │
                    │                    │       │
                    │   IN: 30-42V       │       │
                    │   OUT: 5V, 3A      │       │
                    └──────────┬─────────┘       │
                               │                 │
                               │ 5V              │ 36V
                               │                 │
                    ┌──────────▼────────┐        │
                    │                   │        │
                    │  ESP32 VIN        │        │
                    │  (or 5V pin)      │        │
                    │                   │        │
                    │  ESP32 GND ───────┼────────┘
                    │                   │
                    └───────────────────┘

Components needed:
1. Buck Converter Module (36V → 5V, 3A)
   - Input: 30-42V DC
   - Output: 5V DC, 3A minimum
   - Efficiency: >85%
   - Protection: OVP, OCP, thermal

2. Fuse (20A, automotive blade fuse)
   - Between battery + and all loads
   - For overcurrent protection

3. Switch (SPST, 40A rated)
   - Master power switch for safety
   - Between battery and all loads
```

## Complete System Wiring (Full Setup)

```
┌──────────────────────────────────────────────────────────────────────────────────┐
│                          Complete Wheelchair System                               │
└──────────────────────────────────────────────────────────────────────────────────┘

                          ┌────────────────┐
                          │ Mobile Phone   │
                          │ (CloudGaze App)│
                          │                │
                          │  - Front Camera│
                          │  - WiFi Client │
                          │  - UI/Controls │
                          └────────────────┘
                                  │
                                  │ WiFi Network
                                  │ (2.4GHz/5GHz)
                                  │
                          ┌───────▼────────┐
                          │  WiFi Router   │
                          │  (Home/Hotspot)│
                          └───────┬────────┘
                                  │
                                  │ WiFi (2.4GHz)
                                  │
      ┌───────────────────────────▼──────────────────────────┐
      │                      ESP32                           │
      │  ┌────────────────────────────────────────────┐      │
      │  │ GPIO17 ───┐                                │      │
      │  │ GPIO16 ───┼─ UART ───┐                     │      │
      │  │ GND ──────┘           │                     │      │
      │  └────────────────────────┼─────────────────────┘      │
      └────────────────────────────┼────────────────────────┘
                                   │
                                   │ UART (TX/RX/GND)
                                   │ 115200 baud
                                   │
                  ┌────────────────▼──────────────────────┐
                  │       Hoverboard Mainboard            │
                  │       (ESC Controller)                │
                  │                                        │
                  │  ┌─────────────┐    ┌─────────────┐  │
                  │  │  Left Motor │    │ Right Motor │  │
                  │  │  Controller │    │ Controller  │  │
                  │  └──────┬──────┘    └──────┬──────┘  │
                  │         │                  │         │
                  │         │                  │         │
                  │    ┌────▼────┐        ┌────▼────┐    │
                  │    │         │        │         │    │
                  └────┤  Left   │        │  Right  ├────┘
                       │  Wheel  │        │  Wheel  │
                       │  Motor  │        │  Motor  │
                       │ (350W)  │        │ (350W)  │
                       └─────────┘        └─────────┘
                            │                  │
                            └──────┬───────────┘
                                   │
                                   │ 36V Power
                                   │
                            ┌──────▼──────┐
                            │  Battery    │
                            │  36V 4.4Ah  │
                            │  (10S Li-ion)│
                            └─────────────┘
```

## Pin Usage Summary

```
┌──────────────────────────────────────────────────────────────────┐
│                     ESP32 Pin Assignments                         │
├──────────────┬──────────────────────────────────────────────────┤
│ Pin Number   │ Function                                          │
├──────────────┼──────────────────────────────────────────────────┤
│ GPIO17       │ TX2 - UART transmit to hoverboard               │
│ GPIO16       │ RX2 - UART receive from hoverboard (optional)   │
│ GPIO2        │ Built-in LED (status indicator)                 │
│ GPIO4        │ Emergency stop button input (optional)          │
│ GND          │ Common ground (connect to hoverboard)           │
│ 3.3V         │ Internal use only (DO NOT connect to ESC!)      │
│ 5V / VIN     │ Power input (5V from USB or regulator)          │
├──────────────┴──────────────────────────────────────────────────┤
│                                                                  │
│ Notes:                                                           │
│  - GPIO17/16 are UART2 (Serial2 in Arduino)                     │
│  - GPIO2 has built-in LED on most ESP32 boards                  │
│  - GPIO4 has 10kΩ pullup resistor for button                    │
│  - NEVER connect 36V battery directly to ESP32!                 │
│  - Use 5V regulator for production (see above)                  │
└──────────────────────────────────────────────────────────────────┘
```

## Safety Connections

```
┌──────────────────────────────────────────────────────────────────┐
│                   Emergency Stop Circuit                          │
└──────────────────────────────────────────────────────────────────┘

Physical E-Stop Button → GPIO4:
┌─────────────────────────────────────┐
│                                     │
│   3.3V ──── 10kΩ ──── GPIO4         │
│                 │                   │
│                 │                   │
│              [Switch] ──── GND      │
│                                     │
│  Normal: GPIO4 = HIGH (3.3V)        │
│  Pressed: GPIO4 = LOW (0V)          │
│                                     │
└─────────────────────────────────────┘

Software handles LOW state:
void checkEmergencyStop() {
  if (digitalRead(EMERGENCY_PIN) == LOW) {
    sendMotorCommand(0, 0);  // Stop motors
    while(digitalRead(EMERGENCY_PIN) == LOW) {
      delay(100);  // Wait for release
    }
  }
}
```

## Troubleshooting Connections

```
┌──────────────────────────────────────────────────────────────────┐
│              Common Wiring Issues & Solutions                     │
├──────────────────────────────────────────────────────────────────┤
│                                                                  │
│ ❌ Problem: Motors don't respond                                 │
│ ✓ Solution: Swap TX and RX wires (TX→RX, RX→TX)                 │
│                                                                  │
│ ❌ Problem: ESP32 resets when motors start                       │
│ ✓ Solution: Add 100µF capacitor across ESP32 VCC/GND            │
│            Use separate power supplies                          │
│                                                                  │
│ ❌ Problem: Intermittent communication                           │
│ ✓ Solution: Shorten UART wires (<50cm)                          │
│            Use twisted pair for TX/RX                           │
│            Add ferrite bead                                     │
│                                                                  │
│ ❌ Problem: ESP32 damaged                                        │
│ ✓ Solution: Check voltage levels (should be 3.3V or use         │
│            level shifter for 5V ESC)                            │
│                                                                  │
└──────────────────────────────────────────────────────────────────┘
```

---

*For assembly instructions, see [HARDWARE.md](../HARDWARE.md)*
*For troubleshooting, see [TROUBLESHOOTING.md](../TROUBLESHOOTING.md)*
