# Blackbox Multi — Architecture & Build Plan

A zero-text, two-player local co-op iOS puzzle game inspired by *Blackbox*. Two nearby iPhones pair automatically over peer-to-peer Wi-Fi/BLE and solve physical, spatial, and OS-state puzzles using the full iPhone hardware sensor suite.

---

## 1. Scope & Constraints

- **Goal:** Ship a clean, extensible SwiftUI + Multi-Sensor P2P co-op framework with **3 playable levels** (each using a different sensor family) where adding a new level requires only a single Swift file conforming to `CoopPuzzle` plus one line in `PuzzleRegistry`.
- **Non-Goals (v1):** Online servers, user accounts, room codes, 3+ players, Android, Game Center, iCloud sync, or tutorials/text UI.
- **Constraints:**
  - iOS 17.0+, Swift 5.9+, pure Apple frameworks (zero third-party dependencies).
  - Real-device testing required for UWB (`NearbyInteraction`), proximity, magnetometer, and microphone.
  - **Lazy Permissions:** Only request Local Network on launch/pairing; request Nearby Interaction, Microphone, or Motion strictly when entering a puzzle that declares that `SensorCapability`.

---

## 2. Full Hardware Sensor Matrix

This framework is **not UWB-only**. `SensorHub` aggregates capabilities on demand so puzzles can combine any two or more physical/OS channels across two devices:

| Capability (`SensorCapability`) | Apple Framework / API | Exposed Telemetry |
| --- | --- | --- |
| `.uwb` | `NearbyInteraction` (`NISession`) | `distanceMeters`, `direction (x, y, z)`, `isOccluded` |
| `.motion` | `CoreMotion` (`CMMotionManager`) | `pitch`, `roll`, `yaw`, `userAccelerationMagnitude` |
| `.magnetometer` | `CoreMotion` (`CMCalibratedMagneticField`) | `magneticFieldMicroTesla` (magnet proximity & heading) |
| `.barometer` | `CoreMotion` (`CMAltimeter`) | `relativeAltitudeMeters`, `pressureKPa` |
| `.microphone` | `AVAudioEngine` | `micDecibels` (`dBFS`, smoothed RMS) |
| `.proximity` | `UIDevice.isProximityMonitoringEnabled` | `isProximityCovered` |
| `.batteryAndPower` | `UIDevice` + `ProcessInfo` | `batteryLevel`, `isCharging`, `isLowPowerMode` |
| `.screenAndVolume` | `UIScreen` + `AVAudioSession` | `screenBrightness`, `outputVolume` |
| `.systemEvents` | `UIApplication` / `NotificationCenter` | `didTakeScreenshot`, `isScreenCaptured`, `isLockedOrBackgrounded` |

---

## 3. Architecture & Data Flow

```text
┌───────────────────┐   15 Hz TelemetryPacket    ┌───────────────────┐
│   Phone A (Host)  │ ◄───────────────────────── │  Phone B (Guest)  │
│  Role: .alpha     │ ─────────────────────────► │  Role: .beta      │
│                   │   Authoritative SyncState  │                   │
└─────────┬─────────┘                            └─────────┬─────────┘
          │                                                │
    ┌─────▼──────┐   ┌─────────────┐   ┌──────────────┐   │
    │ SensorHub  │──►│ PuzzleEngine│──►│ HapticEngine │   │
    └────────────┘   └──────┬──────┘   └──────────────┘   │
                            │                              │
                     ┌──────▼──────┐                       │
                     │ SwiftUI     │◄──────────────────────┘
                     │ Canvas View │ (Zero-text OLED UI)
                     └─────────────┘
```

### Core Components
1. **`MultipeerManager`:** Bonjour P2P discovery + automatic session negotiation (`MCSession`). Exchanges `NIDiscoveryToken` and throttled `TelemetryPacket` payloads at 15 Hz.
2. **`UWBManager`:** Wraps `NISession` with EMA smoothing (`alpha = 0.25`) to kill distance jitter and flags occlusion when `direction == nil`.
3. **`SensorHub`:** Reference-counted sensor manager. Call `activate(capabilities:)` when entering a puzzle and `deactivateAll()` on exit so unused hardware shuts down cleanly.
4. **`PuzzleEngine` (Deterministic Host):**
   - Elects Host deterministically (`localID.uuidString < remoteID.uuidString`).
   - Assigns `.alpha` to Host and `.beta` to Guest for asymmetric puzzles.
   - Evaluates `CoopPuzzle.evaluate(context:)` at 15 Hz, applies a configurable **sustained hold timer** (`holdDuration`), and broadcasts `SyncPacket` (`activePuzzleID`, `progress`, `isSolved`, `solvedIDs`).
5. **`HapticEngine` (`CoreHaptics`):** Continuous intensity/sharpness hum mapped to `progress (0.0...1.0)` + synchronized sharp transient snap on solve.
6. **`CoopPuzzle` Protocol & `PuzzleRegistry`:** Drop-in plugin interface for levels.

---

## 4. Initial 3-Level Vertical Slice

1. **`tether` (Cyan — `.uwb` + `.motion`):**
   - *Mechanic:* Stand `1.5m ± 0.20m` apart with both phones pointed toward each other (`abs(direction.x) < 0.22`) for `1.5s`.
   - *Visual:* Split cyan reticle pulled to the facing screen edge.
2. **`equivalent-exchange` (Amber — `.batteryAndPower` + `.screenAndVolume`):**
   - *Mechanic:* `.alpha` plugged in (`isCharging`) with brightness `>= 0.85`; `.beta` in Low Power Mode (`isLowPowerMode`) with brightness `<= 0.15`, held for `1.2s`.
   - *Visual:* Radiant solid amber pillar on `.alpha`; hollow dim pillar with bottom triangle on `.beta`.
3. **`blind-and-loud` (Coral — `.proximity` + `.microphone` + `.motion`):**
   - *Mechanic:* `.alpha` placed face-down (`isProximityCovered == true` and inverted) while `.beta` sustains `micDecibels >= -18.0 dBFS` for `2.0s`.
   - *Visual:* Minimalist coral eclipse on `.alpha`; expanding acoustic arcs toward a hollow diamond on `.beta`.

---

## 5. Failure Modes & Mitigations

- **UWB Occlusion:** If `direction` becomes `nil`, pause hold-timer decay for `1.0s` and pulse a subtle tremor instead of hard-resetting progress.
- **Backgrounding / Lock:** `NISession` suspends immediately. Re-exchange `NIDiscoveryToken` automatically in `sessionSuspensionEnded` without resetting the active puzzle.
- **Non-UWB Hardware (iPhone SE / 16e / Simulator):** Check `NISession.deviceCapabilities.supportsPreciseDistanceMeasurement`. Allow non-UWB puzzles (`equivalent-exchange`, `blind-and-loud`, etc.) to remain fully playable while dimming UWB-only nodes.
- **Permission Fatigue:** Never prompt for Mic or Motion on launch—only on entering a puzzle that requires them.

---

## 6. Verification Gates

- **Gate 1 (Build & Unit):** Project generates cleanly via `xcodegen generate`, compiles for iOS 17+, and `PuzzleEngine` unit tests pass with mocked `TelemetryPacket` streams (verifying hold timers, jitter rejection, and deterministic host election).
- **Gate 2 (Transport & Sensors):** Two physical iPhones auto-pair in `< 10s`; toggling Low Power Mode or charging on Guest reflects on Host in `< 250ms`.
- **Gate 3 (Vertical Slice):** All 3 levels solve cleanly end-to-end on real hardware with synchronized haptic snaps and zero text on screen.

---

## 7. Antigravity `/swarm` Delegation Targets

Once the core framework is pushed to `main`, delegate these parallelizable tracks to Antigravity `/swarm`:
1. **Simulator / Debug Harness:** Add a `#if DEBUG` mock peer & telemetry slider overlay so puzzles can be tested solo in the iOS Simulator without two phones.
2. **Additional Sensor Puzzles (Levels 4–8):** Implement `CounterweightPuzzle` (`.barometer` + `.motion`), `PolarityPuzzle` (`.magnetometer` — wave a magnet/MagSafe), `MutePactPuzzle` (`.screenAndVolume` + `.systemEvents` screenshot trigger), `OrbitPuzzle` (`.uwb` + `.motion`), and `DeadDropPuzzle` (`.systemEvents` lock state).
3. **Unit Tests (`BlackboxMultiTests`):** Table-driven tests for every `CoopPuzzle.evaluate(...)`, hold-timer hysteresis, and `EMAFilter`.
4. **Canvas Polish & Shaders:** Metal/SwiftUI `Canvas` glow, solve-bloom transitions, and edge-bleeding sonar animations.
