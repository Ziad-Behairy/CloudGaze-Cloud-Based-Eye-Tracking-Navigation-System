# CloudGaze Hardware Guide

Complete hardware setup guide including bill of materials, wiring diagrams, and assembly instructions.

## Table of Contents

- [Bill of Materials (BOM)](#bill-of-materials-bom)
- [ESP32 Specifications](#esp32-specifications)
- [Hoverboard Motor Specifications](#hoverboard-motor-specifications)
- [Wiring Diagram](#wiring-diagram)
- [Assembly Instructions](#assembly-instructions)
- [Power Supply](#power-supply)
- [Safety Considerations](#safety-considerations)
- [Testing Procedures](#testing-procedures)

---

## Bill of Materials (BOM)

### Required Components

| Item | Quantity | Specifications | Est. Cost | Purchase Link |
|------|----------|----------------|-----------|---------------|
| **ESP32 Development Board** | 1 | ESP32-DevKitC or similar, dual-core 240MHz | $10 | [Amazon](https://amazon.com) / [AliExpress](https://aliexpress.com) |
| **Hoverboard** | 1 | 6.5" or 8.5", UART-enabled ESC firmware | $100-200 | eBay, local |
| **Smartphone** | 1 | Android 8+ or iOS 12+, front camera | $200+ | User-provided |
| **USB Cable (Micro-USB or USB-C)** | 1 | For ESP32 programming | $5 | Amazon |
| **Jumper Wires (Male-to-Male)** | 5 | 20cm, 22AWG | $3 | Amazon |
| **Logic Level Shifter** | 1 | 3.3V ↔ 5V bidirectional (optional but recommended) | $3 | Amazon, SparkFun |
| **Voltage Regulator** | 1 | 36V → 5V, 3A (for production deployment) | $10 | Amazon |
| **Breadboard** | 1 | For prototyping (optional) | $5 | Amazon |
| **Phone Holder/Mount** | 1 | Adjustable, wheelchair-compatible | $15 | Amazon |
| **Enclosure for ESP32** | 1 | Weatherproof (optional) | $10 | Amazon |
| **Emergency Stop Button** | 1 | Physical button (optional) | $8 | Amazon |

**Total Estimated Cost**: ~$370 - $470 (excluding smartphone)

### Optional Components

- **Battery Pack for ESP32**: 5V power bank for wireless operation
- **LED Indicators**: Additional status LEDs for visual feedback
- **Buzzer**: Audio feedback for alerts
- **Temperature Sensor**: Monitor motor/battery temperature
- **IMU Sensor**: Gyroscope/accelerometer for tilt detection

---

## ESP32 Specifications

### Recommended Board: ESP32-DevKitC

**Specifications**:
- **MCU**: ESP32-WROOM-32
- **Cores**: Dual-core Xtensa LX6, 240 MHz
- **RAM**: 520 KB SRAM
- **Flash**: 4 MB
- **WiFi**: 802.11 b/g/n (2.4 GHz)
- **Bluetooth**: BLE 4.2 (not used in this project)
- **GPIO**: 30+ pins (many are multi-function)
- **UART**: 3 hardware UART ports
- **Operating Voltage**: 3.3V (5V tolerant on some pins - check datasheet!)
- **Input Voltage**: 5V via USB or VIN pin (7-12V)

### Pin Configuration

```
ESP32-DevKitC Pinout (relevant pins):
=====================================

         ┌─────────────┐
         │   USB Port  │
         └─────────────┘
              ┃ ┃
    ┌─────────┴─┴─────────┐
    │                     │
  3V3├○                 ○─┤GND
  EN ├○                 ○─┤GPIO23
  VP ├○                 ○─┤GPIO22
  VN ├○                 ○─┤TX0
  IO34├○                 ○─┤RX0
  IO35├○                 ○─┤GPIO21
  IO32├○                 ○─┤GND
  IO33├○                 ○─┤GPIO19
  IO25├○                 ○─┤GPIO18
  IO26├○                 ○─┤GPIO5
  IO27├○                 ○─┤GPIO17 ◄─── Motor TX
  IO14├○                 ○─┤GPIO16 ◄─── Motor RX
  IO12├○                 ○─┤GPIO4  ◄─── Emergency Stop (optional)
  GND ├○                 ○─┤GPIO0
  IO13├○                 ○─┤GPIO2  ◄─── Built-in LED
  IO9 ├○                 ○─┤GPIO15
  IO10├○                 ○─┤GND
  IO11├○                 ○─┤3V3
    5V├○                 ○─┤GPIO1
    │                     │
    └─────────────────────┘
```

**Pin Usage for CloudGaze**:
- **GPIO17 (TX2)**: UART TX to hoverboard ESC
- **GPIO16 (RX2)**: UART RX from hoverboard ESC (optional)
- **GPIO2**: Built-in LED (status indicator)
- **GPIO4**: Emergency stop button input (optional)
- **GND**: Common ground with hoverboard
- **5V / VIN**: Power input

---

## Hoverboard Motor Specifications

### Compatible Hoverboards

CloudGaze works with hoverboards that have **UART-enabled ESC firmware**. Common compatible models:

- Generic 6.5" hoverboards with custom firmware
- Generic 8.5" off-road hoverboards
- Hoverboards with "FOC firmware" (Field-Oriented Control)

**Check Compatibility**:
1. Open hoverboard casing
2. Locate mainboard (ESC)
3. Look for UART RX/TX pins (usually labeled or near microcontroller)
4. Check if firmware supports UART protocol (may need to flash custom firmware)

### Custom Firmware for Hoverboards

If your hoverboard doesn't support UART control, you may need to flash custom firmware:

- **Repository**: [https://github.com/EmanuelFeru/hoverboard-firmware-hack-FOC](https://github.com/EmanuelFeru/hoverboard-firmware-hack-FOC)
- **Flashing Tool**: ST-Link V2 programmer
- **Guide**: See above repository README

### Motor Specifications (Typical)

- **Type**: Brushless DC (BLDC) motors
- **Power**: 350W per motor (700W total)
- **Voltage**: 36V nominal (10S lithium-ion battery)
- **Current**: ~10A per motor (peak ~20A)
- **Speed Range**: 0-15 km/h (configurable)
- **Torque**: Sufficient for wheelchair propulsion

---

## Wiring Diagram

### ESP32 ↔ Hoverboard ESC Connection

```
┌──────────────────────┐                   ┌─────────────────────────┐
│                      │                   │                         │
│      ESP32           │                   │   Hoverboard ESC        │
│   (3.3V Logic)       │                   │   (May be 5V Logic)     │
│                      │                   │                         │
│  GPIO17 (TX2) ───────┼──────────────────▶│ RX (UART)               │
│                      │                   │                         │
│  GPIO16 (RX2) ◀──────┼───────────────────│ TX (UART) [Optional]    │
│                      │                   │                         │
│  GND ────────────────┼───────────────────│ GND                     │
│                      │                   │                         │
│  [Do NOT connect     │                   │ 36V Battery [Separate]  │
│   3.3V to ESC VCC!]  │                   │                         │
│                      │                   │                         │
└──────────────────────┘                   └─────────────────────────┘
        │
        │ USB Power (5V)
        │ (during development)
        │
        ▼
   ┌─────────┐
   │   USB   │
   │ Adapter │
   └─────────┘
```

**IMPORTANT NOTES**:

1. **Logic Level Compatibility**:
   - ESP32 uses **3.3V logic**
   - Some hoverboard ESCs use **5V logic**
   - **Recommendation**: Use a **logic level shifter** to protect ESP32
   - **Alternative**: Some hoverboard ESCs are 3.3V tolerant - test with multimeter!

2. **Ground Connection**:
   - **MUST** connect GND between ESP32 and hoverboard for proper UART communication
   - Ensure solid, low-resistance connection

3. **Power Supply**:
   - **During development**: Power ESP32 via USB
   - **Production**: Use voltage regulator (36V → 5V) from hoverboard battery

### With Logic Level Shifter (Recommended)

```
ESP32                  Level Shifter              Hoverboard ESC
=====                  =============              ==============

GPIO17 (TX) ──▶ LV1 ─────────── HV1 ────────────▶ RX
GPIO16 (RX) ◀── LV2 ─────────── HV2 ◀──────────── TX

3.3V ───────────▶ LV
GND ────────────┼─ GND ──────────────────────────┼─ GND
                                                  │
                         5V ◀──────────────────── VCC (from ESC)
                         HV
```

**Level Shifter Connections**:
- LV (Low Voltage) = 3.3V from ESP32
- HV (High Voltage) = 5V from hoverboard ESC
- GND = Common ground

### Optional: Emergency Stop Button

```
ESP32                        Button
=====                        ======

GPIO4 ───────────┬───────── [Switch] ───── GND
                 │
               10kΩ
               Resistor
                 │
               3.3V
```

**Button Logic**:
- Normal state: GPIO4 pulled HIGH (3.3V) via 10kΩ resistor
- Pressed state: GPIO4 pulled LOW (0V) via switch to GND
- Code detects LOW state → triggers emergency stop

---

## Assembly Instructions

### Step 1: Prepare Hoverboard

1. **Disassemble hoverboard**:
   - Remove screws from bottom casing
   - Carefully open (watch for cables!)
   - Locate mainboard (ESC)

2. **Identify UART pins**:
   - Look for RX, TX, GND labels on ESC
   - Consult hoverboard ESC datasheet if needed
   - Common locations: near microcontroller, labeled "USART" or "DEBUG"

3. **Check voltage**:
   - Use multimeter to measure logic voltage on TX pin
   - If 5V: Use level shifter
   - If 3.3V: Can connect directly (but test with 1kΩ resistor first!)

### Step 2: Wire ESP32 to Hoverboard

**Tools needed**:
- Soldering iron (for permanent connections)
- Wire strippers
- Multimeter
- Heat shrink tubing (optional)

**Procedure**:

1. **Cut jumper wires to appropriate length** (~30-50cm for wheelchair mounting)

2. **Solder wires to hoverboard ESC**:
   - **Red wire** → TX (on ESC) → ESP32 GPIO16 (RX)
   - **Yellow wire** → RX (on ESC) → ESP32 GPIO17 (TX)
   - **Black wire** → GND (on ESC) → ESP32 GND

3. **Secure connections**:
   - Apply heat shrink tubing
   - Use cable ties to prevent strain on solder joints

4. **Route wires safely**:
   - Keep wires away from moving parts (wheels, motors)
   - Use cable management clips
   - Avoid pinch points

### Step 3: Mount ESP32

1. **Choose mounting location**:
   - Accessible for USB programming (during development)
   - Protected from weather/impact
   - Good WiFi signal reception
   - Away from motors (EMI interference)

2. **Secure ESP32**:
   - Use enclosure with mounting holes
   - Attach to wheelchair frame with screws or zip ties
   - Ensure USB port is accessible

3. **Connect wires**:
   - Plug jumper wires into ESP32 GPIO pins
   - Double-check connections against pinout diagram

### Step 4: Power Setup

**Development (Temporary)**:
- Connect ESP32 to laptop via USB cable
- USB provides 5V power to ESP32

**Production (Permanent)**:

Option A: External Power Bank
```
5V Power Bank ──(USB cable)──▶ ESP32
```

Option B: Voltage Regulator from Hoverboard Battery
```
Hoverboard 36V Battery ──▶ [36V to 5V Regulator] ──▶ ESP32 VIN pin
```

**NEVER** connect 36V directly to ESP32!

### Step 5: Mount Phone Holder

1. Position holder where camera has clear view of user's face
2. Typical position: 30-50cm from user's face
3. Angle holder for optimal front camera view
4. Secure tightly to prevent vibration

---

## Power Supply

### Power Consumption

**ESP32**:
- Active (WiFi on): ~160 mA @ 3.3V = ~0.5W
- Peak (transmitting): ~240 mA @ 3.3V = ~0.8W

**Hoverboard Motors**:
- Idle: ~1A @ 36V = ~36W (ESC + electronics)
- Moving (moderate speed): ~10A @ 36V = ~360W
- Peak: ~40A @ 36V = ~1440W

**Total System**:
- Idle: ~37W
- Normal operation: ~361W
- Peak: ~1441W

### Battery Life Estimates

**Hoverboard Battery** (typical: 36V, 4.4Ah = 158Wh):

| Usage Scenario | Power Draw | Estimated Runtime |
|----------------|------------|-------------------|
| Idle (stationary) | 37W | ~4.3 hours |
| Light use (indoor, slow) | 150W | ~1 hour |
| Moderate use (outdoor) | 360W | ~26 minutes |
| Heavy use (hills, max speed) | 800W | ~12 minutes |

**Recommended**: Charge battery after each use session or when below 20%.

### Voltage Regulator Specifications

For permanent installation, use a **36V to 5V buck converter**:

**Requirements**:
- Input: 30-42V (to handle battery voltage range)
- Output: 5V, 3A minimum
- Efficiency: >85%
- Protection: Overcurrent, overvoltage, thermal shutdown

**Recommended Models**:
- LM2596-based buck converter
- XL4015-based buck converter
- Commercial "36V to 5V 3A" modules

**Wiring**:
```
Hoverboard Battery + ───▶ Regulator IN+
Hoverboard Battery - ───▶ Regulator IN-
                          Regulator OUT+ ───▶ ESP32 VIN or 5V pin
                          Regulator OUT- ───▶ ESP32 GND
```

---

## Safety Considerations

### Electrical Safety

⚠️ **DANGER: High Voltage!** ⚠️

- Hoverboard battery is **36V**, can deliver **40+ amps**
- Lithium-ion batteries can catch fire if short-circuited
- **ALWAYS** disconnect battery before working on electronics
- Use fuse (20A) on battery positive terminal
- Never expose battery to water or puncture

### Mechanical Safety

- **Test in safe, open area** with supervision
- Keep hands/feet away from wheels during operation
- Ensure all wiring is secured (won't tangle in wheels)
- Emergency stop button should always be accessible
- Test emergency stop functionality before first use

### Software Safety

- Watchdog timer implemented (auto-stop after 5 seconds)
- Firebase connection loss = immediate stop
- Command timeout = automatic brake
- Always keep emergency stop button visible in app

### User Safety

- **Never** test on stairs, ramps, or near obstacles initially
- Have assistant nearby during first tests
- Start with low speed limits (30% max speed)
- Gradually increase speed as confidence builds
- Regular maintenance checks (weekly)

---

## Testing Procedures

### Pre-Flight Checklist

Before each use:

- [ ] Battery charged (>30%)
- [ ] All wiring connections secure
- [ ] ESP32 powered on and connected to WiFi
- [ ] Firebase connection established (check serial monitor)
- [ ] Phone app connected and authenticated
- [ ] Emergency stop button functional
- [ ] No obstacles in immediate area
- [ ] Assistant present (for initial tests)

### Bench Test (Motors Off Ground)

1. **Elevate wheelchair** so wheels can spin freely
2. Send test commands via Firebase Console:
   - `/devices/ESP32_001/command` → `{"direction": "FORWARD", ...}`
3. Verify motors spin in correct direction
4. Test all commands: FORWARD, LEFT, RIGHT, STOP
5. Verify emergency stop halts motors immediately

### Controlled Movement Test

1. **Place wheelchair in safe area** (flat, open space)
2. User sits in wheelchair
3. Assistant stands behind, ready to manually stop
4. Test sequence:
   - FORWARD: 2 seconds → STOP
   - LEFT turn: 2 seconds → STOP
   - RIGHT turn: 2 seconds → STOP
   - Emergency stop test
5. Gradually increase test duration and complexity

### Gaze Control Test

1. Complete calibration procedure
2. Test gaze directions:
   - Look forward → wheelchair moves forward
   - Look left → wheelchair turns left
   - Look right → wheelchair turns right
   - Look away → wheelchair stops
3. Measure latency (expected: <300ms)
4. Test extended session (5+ minutes)

---

## Troubleshooting

### Motors Don't Respond

**Check**:
- UART wiring (TX/RX might be swapped)
- GND connection between ESP32 and ESC
- Hoverboard ESC firmware (must support UART)
- Serial monitor for "Motor command sent" messages
- Voltage levels (use oscilloscope if available)

### ESP32 Resets/Crashes When Motors Start

**Cause**: Likely electrical noise from motors

**Solutions**:
- Add capacitor (100µF) across ESP32 power pins
- Use separate power supplies for ESP32 and motors
- Add ferrite beads on motor power wires
- Ensure solid ground connection
- Move ESP32 further from motors

### Inconsistent Motor Response

**Check**:
- Packet checksum calculation
- UART baud rate (must be exactly 115200)
- Timing between packets (add delay if needed)
- ESC firmware version

---

## Maintenance

### Weekly

- Check all wire connections for looseness
- Inspect wires for wear/damage
- Test emergency stop functionality
- Verify battery charge level

### Monthly

- Clean ESP32 and connections (compressed air)
- Check motor bearings for wear
- Inspect wheelchair frame for cracks
- Update firmware if new version available

### As Needed

- Replace damaged wires
- Tighten loose connections
- Recalibrate if accuracy degrades
- Replace battery if capacity drops significantly

---

## Upgrades & Enhancements

### Future Hardware Additions

- **GPS Module**: Track location and routes
- **Ultrasonic Sensors**: Obstacle detection
- **IMU**: Tilt detection for safety on slopes
- **Battery Monitor IC**: Accurate battery percentage
- **Speaker**: Audio feedback for alerts
- **Second ESP32**: Redundant safety controller

---

## Resources

- **ESP32 Datasheet**: [Espressif Official Docs](https://www.espressif.com/en/products/socs/esp32)
- **Hoverboard Firmware**: [EmanuelFeru/hoverboard-firmware-hack-FOC](https://github.com/EmanuelFeru/hoverboard-firmware-hack-FOC)
- **PlatformIO Docs**: [PlatformIO Documentation](https://docs.platformio.org/)
- **Firebase ESP32 Library**: [mobizt/Firebase-ESP32](https://github.com/mobizt/Firebase-ESP32)

---

For assembly questions, see [TROUBLESHOOTING.md](TROUBLESHOOTING.md) or open a GitHub issue.
