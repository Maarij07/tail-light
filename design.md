# Tail Light — Design System & Visual Pamphlet

---

## Design Philosophy

> **"Precision in darkness. Clarity under pressure."**

The Tail Light app lives in the cockpit space — used at night, glanced at while parked, operated by hands that know what they're doing. The design must be **immediately readable**, **visually premium**, and **never distracting**. Think instrument cluster meets modern minimal UI. No clutter. No noise. Just control.

Design pillars:
- **Dark-first** — the app is used in automotive environments, often at night
- **Purposeful contrast** — every element earns its place
- **Automotive restraint** — premium doesn't mean flashy; it means deliberate
- **One-hand operable** — large tap targets, thumb-zone aware layout

---

## Color Palette

### Foundation Colors

| Role | Name | Hex | Description |
|------|------|-----|-------------|
| Background | Deep Void | `#08080F` | Near-black with a barely perceptible blue undertone — prevents pure-black harshness |
| Surface | Carbon | `#0F0F1C` | Primary card and panel background |
| Elevated Surface | Slate | `#18182A` | Modals, bottom sheets, elevated cards |
| Outline | Graphite | `#25253A` | Borders, dividers, inactive outlines |
| Overlay | Ash | `#32324A` | Hover states, pressed surfaces |

### Accent Colors

| Role | Name | Hex | Description |
|------|------|-----|-------------|
| Primary | Tail Red | `#FF2D55` | The signature red — pulled directly from a tail light's glow. Used sparingly for CTAs and active state highlights |
| Secondary | Amber Pulse | `#FF6B35` | Warm amber for secondary actions, turn signal indicators, warning states |
| Tertiary | Neon Frost | `#4ECEFF` | Cool blue for connectivity status, BLE indicators, informational elements |
| Success | Spectral Green | `#30D158` | Confirmation, connected state, safe mode indicator |
| Destructive | Crimson | `#CC2244` | Errors, disconnect, danger warnings |

### Text Colors

| Role | Hex | Usage |
|------|-----|-------|
| Primary Text | `#F0F0FF` | Headlines, labels, primary content — not pure white, slightly cool |
| Secondary Text | `#8888AA` | Subtext, descriptions, metadata |
| Disabled Text | `#40405A` | Inactive labels, placeholder states |
| Inverse Text | `#08080F` | Text on light/colored surfaces |

### Semantic Color Usage

```
Background Stack (bottom → top):
  #08080F  →  #0F0F1C  →  #18182A  →  #25253A

Accent Priority Rule:
  Tail Red   — primary interactive actions (buttons, toggles, active mode)
  Amber      — vehicle state indicators (turn signals, warnings)
  Neon Frost — connectivity & data (BLE status, RSSI, signal bars)
  Green      — positive confirmation only

Never use more than 2 accent colors in a single screen region.
```

### Color in Context

```
┌─────────────────────────────────────┐  #08080F background
│  ┌───────────────────────────────┐  │
│  │  Surface Card   #0F0F1C       │  │
│  │                               │  │
│  │  ● Connected     ━━━━━━━━━    │  │  #4ECEFF dot + #F0F0FF text
│  │    Tail-L Pro    ▐▌▐▌▐▌       │  │  #8888AA subtext + RSSI bars
│  │                               │  │
│  │  [  RGB MODE  ]               │  │  #FF2D55 active toggle
│  │  [  STANDARD  ]               │  │  #25253A inactive toggle
│  └───────────────────────────────┘  │
└─────────────────────────────────────┘
```

---

## Typography

### Font Family Selection

#### Primary — **Space Grotesk**
> Geometric sans-serif with personality. Designed for screens. Feels technical and premium without being cold.

Used for: Screen titles, mode labels, button text, dashboard values

```
Space Grotesk — Light / Regular / Medium / SemiBold / Bold
Available via Google Fonts
```

#### Secondary — **Inter**
> The gold standard for UI text. Optimized for readability at small sizes. Clean, neutral, trusted.

Used for: Body text, descriptions, settings labels, form fields, metadata

```
Inter — Regular / Medium / SemiBold
Available via Google Fonts
```

#### Monospace — **JetBrains Mono**
> Sharp, distinctive, technical. Perfect for hex values, BLE UUIDs, firmware data, and raw channel values.

Used for: Hex color codes (`#FF2D55`), BLE characteristic UUIDs, RSSI values, firmware version strings, raw PWM values

```
JetBrains Mono — Regular / Medium
Available via Google Fonts
```

---

## Type Scale

| Token | Font | Weight | Size | Line Height | Tracking | Usage |
|-------|------|--------|------|-------------|----------|-------|
| `display` | Space Grotesk | SemiBold 600 | 32sp | 38sp | -0.5px | Screen hero text |
| `headline` | Space Grotesk | SemiBold 600 | 24sp | 30sp | -0.3px | Section titles |
| `title` | Space Grotesk | Medium 500 | 18sp | 24sp | -0.2px | Card titles, mode names |
| `label` | Space Grotesk | Medium 500 | 13sp | 18sp | +0.5px | Button text, tags, badges |
| `body` | Inter | Regular 400 | 15sp | 22sp | 0px | Descriptions, content |
| `body-sm` | Inter | Regular 400 | 13sp | 18sp | 0px | Secondary content, hints |
| `caption` | Inter | Regular 400 | 11sp | 15sp | +0.3px | Metadata, timestamps |
| `mono` | JetBrains Mono | Regular 400 | 13sp | 18sp | 0px | Hex values, UUIDs, data |
| `mono-sm` | JetBrains Mono | Regular 400 | 11sp | 15sp | 0px | Raw data, firmware strings |

---

## Spacing System

Based on an **8pt grid**. All spacing values are multiples of 4.

| Token | Value | Usage |
|-------|-------|-------|
| `space-2` | 2px | Hairlines, icon-to-label gap |
| `space-4` | 4px | Tight internal padding |
| `space-8` | 8px | Small gaps between related items |
| `space-12` | 12px | Inner card padding, list item gap |
| `space-16` | 16px | Standard component padding |
| `space-20` | 20px | Section internal padding |
| `space-24` | 24px | Section gap |
| `space-32` | 32px | Between sections |
| `space-48` | 48px | Large layout breaks |
| `space-64` | 64px | Screen-level padding |

---

## Elevation & Surface Layers

The app uses a **light-based layering model** — surfaces get slightly lighter as they come closer to the user, mimicking how physical materials catch ambient light.

```
Layer 0 — Background       #08080F    (the void — screen background)
Layer 1 — Surface          #0F0F1C    (main cards, panels)
Layer 2 — Elevated         #18182A    (modals, bottom sheets, overlapping cards)
Layer 3 — Overlay          #25253A    (pressed states, hover, tooltips)
Layer 4 — Highest          #32324A    (dialogs, dropdowns above everything)
```

No hard box shadows. Instead use:
- **Subtle top border highlight** `rgba(255,255,255,0.06)` — 1px, top edge only, gives depth without shadow
- **Inner glow on active elements** — a faint `box-shadow: inset 0 0 0 1px accent` for selected states

---

## Border Radius

| Token | Value | Usage |
|-------|-------|-------|
| `radius-4` | 4px | Small chips, badges, inline tags |
| `radius-8` | 8px | Buttons, input fields |
| `radius-12` | 12px | Cards, panels, list tiles |
| `radius-16` | 16px | Large cards, mode panels |
| `radius-24` | 24px | Bottom sheets, modals |
| `radius-full` | 999px | Pills, toggle switches, circular elements |

---

## Iconography

**Style:** Line icons, 2px stroke weight, rounded caps and joins.
**Size set:** 16px / 20px / 24px / 32px

**Recommended library:** [Phosphor Icons](https://phosphoricons.com/) — consistent stroke weight, comprehensive automotive-adjacent set, Flutter package available.

### Icon Color Rules
- Default: `#8888AA` (Secondary Text)
- Active / selected: inherits current accent color
- Destructive: `#CC2244`
- On colored backgrounds: `#F0F0FF`

### Key Icons Used

| Element | Icon Name (Phosphor) |
|---------|---------------------|
| Brake Light | `Prohibit` |
| Running Light | `Headlights` or `Sun` |
| Turn Signal Left | `ArrowBendLeftDown` |
| Turn Signal Right | `ArrowBendRightDown` |
| Bluetooth connected | `BluetoothConnected` |
| Bluetooth scanning | `Bluetooth` (animated pulse) |
| Signal strength | `WifiHigh` / `WifiMedium` / `WifiLow` |
| Color picker | `PaintBucket` |
| Effects | `Sparkle` |
| Brightness | `SunDim` |
| Settings | `Gear` |
| Zones | `SquareHalf` |
| Warning / Safety | `Warning` |
| Disconnect | `PlugsConnected` |

---

## Component Anatomy

### Primary Button

```
┌──────────────────────────────┐
│      CONNECT DEVICE          │   Height: 52px
└──────────────────────────────┘   Radius: 8px
                                   BG: #FF2D55 (Tail Red)
                                   Text: #F0F0FF, label style, Space Grotesk Medium 500 13sp
                                   Padding: 16px horizontal
                                   State pressed: scale(0.97) + overlay #00000020
```

### Secondary Button

```
┌ ─ ─ ─ ─ ─ ─ ─ ─ ─ ─ ─ ─ ─ ┐
      SCAN AGAIN                   Height: 52px
└ ─ ─ ─ ─ ─ ─ ─ ─ ─ ─ ─ ─ ─ ┘   Radius: 8px
                                   BG: transparent
                                   Border: 1px solid #25253A
                                   Text: #8888AA → #F0F0FF on hover
```

### Mode Toggle (Standard / RGB)

```
┌─────────────────────────────────────────┐
│  [ STANDARD  ]  [  ●  RGB MODE  ]       │   Container: #0F0F1C, radius-full
└─────────────────────────────────────────┘
  Inactive pill: transparent, text #40405A
  Active pill:   #FF2D55 background, text #F0F0FF
  Animation:     300ms ease-out slide
```

### Device List Tile

```
┌────────────────────────────────────────┐
│  ●  Tail-L Pro               ▐▌▐▌▐▌   │   Height: 72px
│     AA:BB:CC:DD:EE:FF        -62 dBm  │   Radius: 12px
│                          [ Connect ]   │   BG: #0F0F1C
└────────────────────────────────────────┘
  ● dot color: #30D158 if known, #4ECEFF if new
  Device name: title style
  Address: mono-sm style, #8888AA
  RSSI: mono-sm style, #8888AA
  Button: compact primary variant
```

### Status Indicator Chip

```
  ┌─────────────────┐
  │ ◉  CONNECTED    │    Height: 28px, radius-full
  └─────────────────┘    BG: #30D15820 (success tinted)
                          Border: 1px solid #30D15860
                          Dot: #30D158, 8px, pulse animation
                          Text: #30D158, label style

  ┌─────────────────┐
  │ ◌  SCANNING…    │    BG: #4ECEFF20
  └─────────────────┘    Border: 1px solid #4ECEFF60
                          Dot: #4ECEFF, rotating arc animation
```

### RSSI Signal Bars

```
  ▂▄▆█  Excellent  > -60 dBm   all bars: #30D158
  ▂▄▆   Good       > -70 dBm   3 bars: #4ECEFF, 4th: #25253A
  ▂▄    Fair       > -80 dBm   2 bars: #FF6B35, 3-4th: #25253A
  ▂     Poor       ≤ -80 dBm   1 bar: #FF2D55, 2-4th: #25253A
```

### Color Picker Swatch (Recent Colors)

```
  ◉ ○ ○ ○ ○    5 circular swatches, 36px diameter
               Active: 2px ring in #F0F0FF with 4px gap
               Inactive: 1px ring in #25253A
               Empty slot: #18182A fill + dashed border
```

### Effect Card

```
┌─────────────────┐  ┌─────────────────┐
│                 │  │                 │
│    ✦  STROBE    │  │   ◎  BREATHE    │
│                 │  │                 │
└─────────────────┘  └─────────────────┘
  Width: ~100px, Height: 96px
  Inactive: BG #0F0F1C, border #25253A
  Active:   BG #FF2D5518, border #FF2D55
  Icon: 24px, centered
  Label: label style, centered, below icon
```

### Brightness Slider

```
  ╔══════════════════════════════════════╗
  ║  ░░░░░░░░░░░░░░░░░▓▓▓▓▓▓▓▓  ●      ║
  ╚══════════════════════════════════════╝
    Track height: 6px, radius-full
    Inactive track: #25253A
    Active track: linear-gradient(#FF2D5580 → #FF2D55)
    Thumb: 22px circle, #FF2D55, shadow glow
    Value label: appears above thumb on drag, mono style
```

---

## Screen Layout Wireframes

### Device Discovery Screen

```
┌─────────────────────────────────┐
│  Status Bar                     │  #08080F
├─────────────────────────────────┤
│                                 │
│  Tail Light          [Settings] │  24px top padding
│  display: title                 │  Space Grotesk SemiBold
│                                 │
│  ┌─────────────────────────┐    │
│  │ ◌  SCANNING FOR DEVICES │    │  Status chip
│  └─────────────────────────┘    │
│                                 │
│  NEARBY DEVICES                 │  caption, #8888AA, +0.3px tracking
│  ─────────────────────────      │  1px divider #25253A
│                                 │
│  ┌─────────────────────────┐    │  Device tile
│  │ ● Tail-L Pro  ▐▌▐▌▐▌   │    │
│  │   AA:BB…      -62dBm    │    │
│  │               [Connect] │    │
│  └─────────────────────────┘    │
│  ┌─────────────────────────┐    │
│  │ ● Unknown     ▐▌▐▌      │    │
│  │   FF:EE…      -74dBm    │    │
│  │               [Connect] │    │
│  └─────────────────────────┘    │
│                                 │
│  ─ ─ ─ ─ ─ ─ ─ ─ ─ ─ ─ ─ ─    │
│          [ STOP SCANNING ]      │  Secondary button
│                                 │
└─────────────────────────────────┘
```

### Main Control Dashboard

```
┌─────────────────────────────────┐
│  Status Bar                     │
├─────────────────────────────────┤
│  ◉ CONNECTED  Tail-L Pro  ▐▌▐▌ │  Connection bar, 48px
│                       [✕ Disc.] │  BG: #0F0F1C, bottom border #25253A
├─────────────────────────────────┤
│                                 │
│  ┌───────────────────────────┐  │  Mode Toggle
│  │ [STANDARD]  [● RGB MODE ] │  │
│  └───────────────────────────┘  │
│                                 │
│  ─── RGB CONTROL ───────────── │  section label
│                                 │
│  ┌───────────────────────────┐  │
│  │                           │  │  Color picker
│  │      (color wheel)        │  │  Height: 240px
│  │                           │  │
│  │   ◉ ○ ○ ○ ○               │  │  Recent colors
│  └───────────────────────────┘  │
│                                 │
│  ─── EFFECT ────────────────── │
│  ┌──────┐ ┌──────┐ ┌──────┐    │  Effect cards, horizontal scroll
│  │STATIC│ │BREATH│ │STROBE│    │
│  └──────┘ └──────┘ └──────┘    │
│                                 │
│  ─── BRIGHTNESS ───────────── │
│  ░░░░░░░░░░░░░░░░▓▓▓▓  ●      │  Master slider
│                        75%     │
│                                 │
└─────────────────────────────────┘
```

---

## Animation Principles

| Interaction | Duration | Easing | Notes |
|-------------|----------|--------|-------|
| Page transitions | 300ms | `easeInOutCubic` | Slide + fade |
| Mode toggle switch | 250ms | `easeOut` | Pill slides, not jumps |
| Button press | 100ms | `easeIn` | Scale down to 0.97 |
| Button release | 200ms | `easeOut` | Spring back |
| Color picker update | 16ms | immediate | Real-time, no lag |
| Effect card select | 200ms | `easeOut` | Border fade in |
| BLE scanning pulse | 1200ms | `easeInOut` | Infinite loop |
| Connected dot pulse | 2000ms | `easeInOut` | Slow, calm heartbeat |
| RSSI bar update | 500ms | `easeOut` | Smooth bar height change |
| Slider drag value label | 150ms | `easeOut` | Appear above thumb |

---

## Dark / Light Mode Policy

**This app is dark-only.** There is no light mode.

Rationale:
- Used in automotive environments at night / low light
- RGB color controls require a dark backdrop to accurately preview colors
- Light mode would wash out the accent colors and reduce visual hierarchy clarity
- Battery efficiency on OLED screens

A "system" theme setting in the Settings screen will still default to dark.

---

## Safety Visual Language

When Standard (vehicle safety) mode is active or vehicle inputs are detected, the UI must communicate priority clearly:

```
  ┌────────────────────────────────────┐
  │  ⚠  BRAKE ACTIVE                   │   BG: #FF2D5512
  │  RGB mode suspended                │   Left border: 3px solid #FF2D55
  │  Auto-resumes when released        │   Text: #FF2D55 (title) + #8888AA (body)
  └────────────────────────────────────┘
```

Vehicle state indicators in Standard Mode:

```
  RUNNING LIGHTS      ●──── ACTIVE      #30D158
  BRAKE               ●──── ACTIVE      #FF2D55
  TURN LEFT           ●──── OFF         #40405A
  TURN RIGHT          ●──── FLASHING    #FF6B35 (animated blink 500ms)
```

---

## Flutter Implementation Notes

### Recommended Packages

| Package | Purpose |
|---------|---------|
| `google_fonts` | Space Grotesk, Inter, JetBrains Mono |
| `flutter_blue_plus` | BLE scanning and communication |
| `flutter_colorpicker` | HSV color wheel widget |
| `phosphor_flutter` | Icon library |
| `go_router` | Navigation |
| `riverpod` | State management |
| `shared_preferences` | Persist recent colors, device history, settings |

### Theme Token Mapping (Flutter)

```dart
// Core palette
static const Color background   = Color(0xFF08080F);
static const Color surface      = Color(0xFF0F0F1C);
static const Color elevated     = Color(0xFF18182A);
static const Color outline      = Color(0xFF25253A);
static const Color overlay      = Color(0xFF32324A);

// Accents
static const Color tailRed      = Color(0xFFFF2D55);
static const Color amberPulse   = Color(0xFFFF6B35);
static const Color neonFrost    = Color(0xFF4ECEFF);
static const Color spectralGreen= Color(0xFF30D158);
static const Color crimson      = Color(0xFFCC2244);

// Text
static const Color textPrimary  = Color(0xFFF0F0FF);
static const Color textSecondary= Color(0xFF8888AA);
static const Color textDisabled = Color(0xFF40405A);
```

---

## Design Checklist

- [ ] All interactive elements minimum 44×44px tap target
- [ ] Text contrast ratio ≥ 4.5:1 for body, ≥ 3:1 for large text (WCAG AA)
- [ ] No color-only communication (always pair color with icon or text)
- [ ] Loading states for all async BLE operations
- [ ] Empty states for device list (no devices found)
- [ ] Error states with actionable recovery options
- [ ] Animations respect `prefers-reduced-motion` / accessibility settings
- [ ] Safety-critical functions (brake/turn indicators) always visible in dashboard

---

*Design System v1.0 — Tail Light by MachaDev*
