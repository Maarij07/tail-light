# Tail Light App Integration Todo

## Global Rule

We cannot edit firmware code. Firmware is fixed and is the source of truth.
All integration work must be done by modifying the Flutter app to match the
existing firmware BLE contract and behavior.

## Firmware BLE Contract

- Device name: `Tail Light`
- BLE service UUID: `0000FF00-0000-1000-8000-00805F9B34FB`
- BLE characteristic UUID: `0000FF01-0000-1000-8000-00805F9B34FB`
- Characteristic type: write-only command path using `PROPERTY_WRITE` and
  `PROPERTY_WRITE_NR`
- There is no read, notify, or status characteristic. The app must track
  selected state locally.

## Supported Commands

```text
ON
OFF
RUN,ALL
RUN,OUTER
RUN,MIDDLE
ANIM,1 ... ANIM,20
COLOR,RED
COLOR,GREEN
COLOR,BLUE
COLOR,WHITE
COLOR,WARMWHITE
COLOR,WARM_WHITE
COLOR,AMBER
COLOR,ORANGE
COLOR,YELLOW
COLOR,PURPLE
COLOR,PINK
COLOR,MAGENTA
COLOR,CYAN
COLOR,ICEBLUE
COLOR,ICE_BLUE
COLOR,OFF
COLOR,BLACK
COLOR,CUSTOM,R,G,B,W
COLOR,RGBW,R,G,B,W
RGBW,R,G,B,W
```

## Important Firmware Behavior

- `ANIM,<id>` is ignored unless `ON` was sent first.
- `ON` enables BLE mode and shows solid blue.
- `OFF` disables BLE mode and returns control to normal vehicle lighting.
- `RUN,...` changes the persisted running-light mode and disables BLE mode.
- Brake, turn, or hazard interrupts BLE animation immediately.
- Animation does not auto-resume after an interruption.
- On BLE disconnect, firmware forces `OFF` and restarts advertising.

## Todo

- [x] Add real BLE dependency and service layer in Flutter, likely `flutter_blue_plus`.
- [x] Add Android/iOS Bluetooth permissions and runtime permission flow.
- [x] Scan specifically for device name `Tail Light` and/or service UUID `0000FF00-0000-1000-8000-00805F9B34FB`.
- [x] Replace mock devices with real scan results and RSSI.
- [x] Connect and discover the write characteristic `0000FF01-0000-1000-8000-00805F9B34FB`.
- [x] Implement write-only command sender for text commands.
- [x] On entering RGB/BLE mode, send `ON` before any animation command.
- [x] Add BLE enable/disable control mapped to `ON` / `OFF`.
- [x] Add animation picker for IDs `1-20`.
- [x] Map animation cards to firmware names:
  - `1` circular flow
  - `2` row sweep
  - `3` Tetris stack
  - `4` center-out alert
  - `5` stack fill
  - `6` raindrop fall
  - `7` night rider scanner
  - `8` pulse wave
  - `9` aurora ribbons
  - `10` return-flow stack
  - `11` top flash cascade
  - `12` sequential intensity wash
  - `13` single-row return stack
  - `14` three-zone flicker
  - `15` staged smooth flicker
  - `16` mirror bridge return
  - `17` randomized show mix
  - `18` right-wipe terminal blink
  - `19` center fold out-in
  - `20` wave heartbeat
- [x] When user selects animation, send `ANIM,<id>`.
- [x] Keep selected animation locally because firmware gives no readback.
- [x] Wire current HSV color picker to firmware custom color command.
- [x] Convert picked color to `COLOR,CUSTOM,R,G,B,W`; default `W=0` unless we add a white-channel control.
- [x] Add explicit RGBW editor or white channel slider because firmware supports RGBW, not just RGB.
- [x] Add named color presets matching firmware names.
- [x] When color changes during active BLE mode, send `COLOR,...`; optionally resend `ANIM,<id>` when needed.
- [x] Add running-light mode selector: All, Outer, Middle.
- [x] Map running modes to `RUN,ALL`, `RUN,OUTER`, `RUN,MIDDLE`.
- [x] Treat running mode commands as leaving BLE animation mode, because firmware disables BLE gate on `RUN,...`.
- [x] Update dashboard copy/state model so Standard mode is not pretending to read live vehicle state from BLE.
- [x] Represent brake/turn/hazard priority as firmware-owned safety behavior, not app-controlled behavior.
- [x] Add interruption UX: after vehicle signal activity, user may need to press/play animation again.
- [x] On app disconnect, expect firmware to force `OFF`; update local state accordingly.
- [x] Add reconnect flow and restore app-selected state carefully: connect -> `ON` -> color -> `ANIM,<id>`.
- [x] Persist app-side selected animation/color/running mode since firmware cannot be queried.
- [x] Replace stale Flutter counter widget test.
- [x] Add tests for command formatting: `ON`, `OFF`, `ANIM,n`, `RUN,...`, `COLOR,CUSTOM,R,G,B,W`.
- [x] Add validation for animation range `1-20` and RGBW channel range `0-255`.
