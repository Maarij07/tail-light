# System Context: RGBW Automotive Tail Light Controller - Flutter Mobile App

## Project Overview

This Flutter application serves as the official mobile companion for an automotive-grade RGBW LED tail light control system. The app provides Bluetooth Low Energy (BLE) control for a custom automotive tail light hardware module, allowing users to customize RGB lighting effects while maintaining safety-critical automotive lighting functions.

### Core Mission
Enable seamless, real-time Bluetooth control of an RGBW automotive tail light system through an intuitive mobile interface, while ensuring that custom lighting effects never interfere with mandatory vehicle safety functions (brake, turn, running lights).

## Hardware Context

### Target Device Specifications
- **MCU Platform:** ESP32 or nRF52 family (Bluetooth-enabled)
- **LED Configuration:** RGBW (Red, Green, Blue, White) LED array
- **Power System:** Automotive-grade (9-16V with protection circuitry)
- **Communication:** BLE 5.0+

### Hardware Capabilities & Constraints
- **PWM Control:** Individual brightness control for each color channel
- **Priority Logic:** Hardware-enforced safety hierarchy (Brake > Turn > Running)
- **Input Channels:** Separate lines for brake, turn signal, running lights, and RGB enable
- **Protection:** Reverse polarity, surge, and transient voltage protection built-in

## Flutter App Requirements

### 1. BLE Connectivity Module

#### Discovery & Connection
- Scan for nearby BLE devices advertising as automotive tail light controllers
- Display discovered devices with signal strength (RSSI) indicators
- Implement secure pairing procedure
- Store previously connected devices for auto-reconnection
- Connection status monitoring with reconnection attempts
- Graceful disconnection handling

#### Service Discovery
- Automatically discover GATT services and characteristics
- Identify control characteristic for RGB commands
- Identify status/feedback characteristic for device state
- Handle service change notifications

### 2. User Interface Architecture

#### Main Screens

**A. Splash/Loading Screen**
- App initialization
- BLE stack preparation
- Permission checks (Bluetooth, location if required)

**B. Device Discovery Screen**
- Scan button with visual feedback
- List of available devices with:
  - Device name
  - Signal strength indicator
  - Connection status
  - "Connect" action button
- Pull-to-refresh for rescanning
- Filter options (show only compatible devices)

**C. Connection/Status Screen** (Transitional)
- Connection progress indicator
- Service discovery progress
- Error handling with retry options

**D. Main Control Dashboard** (Primary Interface)
- **Connection Status Bar:** Persistent top bar showing:
  - Connected device name
  - Signal strength icon
  - Battery status (if available)
  - Disconnect button
  
- **Mode Selection Toggle:**
  - Clear visual separation between Standard (safe) and Custom RGB modes
  - Warning indicator when entering RGB mode (vehicle safety disclaimer)
  - Auto-revert behavior when vehicle inputs detected

- **Standard Mode Panel** (Read-only display of vehicle state):
  - Current active function indicators:
    - Running lights (icon + status)
    - Brake lights (icon + status)  
    - Turn signals (Left/Right indicators)
  - Brightness level display (if readable from device)

- **RGB Mode Panel** (Interactive controls):
    - **Brightness Control:**
      - Master brightness slider (for future pattern control)
      - Preset brightness levels (optional)
**E. Settings Screen**
- Device naming/renaming
- Auto-connect behavior
- Default mode on connection
- Color calibration (if hardware supports)
- Effect speed defaults
- App theme (Light/Dark/System)
- About/version information
- Tutorial/help section

### 3. BLE Communication Protocol

#### Command Structure
The app must communicate using a defined protocol that the firmware understands:

**Control Characteristic (Write):**
```dart
// Command Format Proposal (to be confirmed with firmware team)
// Byte 0: Command Type (0x01 = Color, 0x02 = Effect, 0x03 = Brightness, etc.)
// Byte 1: Zone/Channel ID (0x00 = All, 0x01 = Left, 0x02 = Right, etc.)
// Byte 2-4: RGB values (if color command)
// Byte 5: Effect ID (if effect command)
// Byte 6: Effect Speed (0-255)
// Bytes 7-n: Additional parameters