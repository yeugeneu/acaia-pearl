# Acaia Pearl Brew (iOS)

A native iOS (SwiftUI) pour-over coffee companion built on the official open-source [**AcaiaSDK**](https://github.com/acaia/AcaiaSDK) (which superseded the archived 2018 `acaia_sdk_ios` in Dec 2026) over Core Bluetooth.

## Features

- **Native Acaia BLE Connection (`AcaiaSDK` via SPM)**
  - Connects directly to **Acaia Pearl**, **Pearl S**, **Lunar**, **Onyx**, **Pyxis**, **Cinco**, **Cosmo**, and **Umbra** scales via Core Bluetooth (no Bluefy or Web Bluetooth required).
  - Live weight streaming at 10 Hz (`0.1s`), battery & status monitoring, remote Tare, and hardware timer synchronization.
  - Automatically converts ounce readings to grams if the scale unit is toggled to `oz`.
  - **Built-in Simulated Scale mode** (`AcaiaCentral.simulated()`) so you can test the full guided pour-over flow in Xcode Simulator without hardware.
- **Auto-Tare & Auto-Start on First Pour**
  - Tap **Arm Brew** to auto-tare and reset the scale timer, then start pouring—brew timing starts automatically once water weight rises above the configurable threshold (`1.5 g` default).
- **Guided Pour-Over Recipes + Haptic Cues**
  - Includes curated recipes for **V60 (1-Cup Pulse & 4:6 Method)**, **Classic Chemex**, and **Kalita Wave 185**, plus a full custom recipe editor & duplicator.
  - Distinct haptic cues when auto-starting, approaching a stage target (`5 g` remaining), hitting a stage target, counting down (`3-2-1`) to the next pour, starting a new stage, and completing the brew.
  - Real-time rolling-window **Flow Rate (`g/s`)** readout and screen wake-lock while brewing.
- **Dose-to-Water Ratio Calculator**
  - Adjust coffee dose (`g`), ratio (`1:10`–`1:22` + specialty presets), or target water (`g`) and preview every bloom/pour stage auto-scaled to the exact gram before jumping straight into the Brew screen.

## Requirements

- **Xcode 16+** (Swift 6)
- **iOS 17.0+** (iPhone or iPad, or Xcode iOS Simulator using Simulated Scale mode)
- An Acaia Pearl (or other supported Acaia scale) for real Bluetooth testing

## Getting Started

1. Clone this repository and open `AcaiaPearlBrew.xcodeproj` in Xcode.
2. Xcode automatically resolves the `AcaiaSDK` Swift Package (`https://github.com/acaia/AcaiaSDK`, `>= 1.0.0`).
3. **In Xcode Simulator (no scale needed):**
   - Select any iPhone Simulator and press **Run (`⌘R`)**.
   - Tap **Simulate** on the Brew screen (or open **Connect Scale → Simulated**) to connect to `AcaiaSDK`'s built-in simulated scale.
4. **On a physical iPhone with your Acaia Pearl:**
   - Select your Apple ID / Team under **Signing & Capabilities** for the `AcaiaPearlBrew` target.
   - Run on your iPhone, allow Bluetooth permission when prompted, wake your Acaia Pearl, and tap **Connect Scale**.
5. **Run unit tests (`⌘U`):**
   - Runs `AcaiaPearlBrewTests` (`RatioCalculatorTests`, `FlowRateEstimatorTests`, and `BrewSessionEngineTests`).

> If you prefer regenerating the project with [XcodeGen](https://github.com/yonaskolb/XcodeGen), `project.yml` is kept in sync at the repository root (`xcodegen generate`).

## Project Structure

```text
AcaiaPearlBrew/
├── AcaiaPearlBrewApp.swift         # App entry point & dependency wiring
├── Assets.xcassets/                # Coffee amber AccentColor & AppIcon
├── Models/
│   ├── BrewRecipe.swift            # BrewMethod, PourStage, BrewRecipe, ScaledPourStage
│   ├── BuiltInRecipes.swift        # Curated V60, 4:6, Chemex, and Kalita Wave recipes
│   └── RecipeStore.swift           # Recipe persistence & active dose/ratio state
├── Engine/
│   ├── RatioCalculator.swift       # Bidirectional dose/ratio/water & stage auto-scaling
│   ├── FlowRateEstimator.swift     # Sliding-window OLS flow rate (g/s) estimator
│   └── BrewSessionEngine.swift     # Deterministic guided brew & auto-start state machine
├── Services/
│   ├── AppSettings.swift           # User preferences (auto-start threshold, haptics, wake lock)
│   ├── HapticsService.swift        # Tactile cues for pour-over milestones
│   ├── ScaleService.swift          # AcaiaSDK Core Bluetooth + simulated scale manager
│   └── BrewCoordinator.swift       # Bridges ScaleService, BrewSessionEngine & clock
└── Views/
    ├── ContentView.swift           # 3-tab navigation (Brew, Recipes, Calculator)
    ├── BrewView.swift              # Live weight/timer/flow cockpit & stage timeline
    ├── ScaleConnectionSheet.swift  # Bluetooth & Simulated scale scanner/controller
    ├── RecipesView.swift           # Recipe library & quick-launch
    ├── RecipeEditorView.swift      # Custom recipe & stage builder
    ├── RatioCalculatorView.swift   # Interactive ratio calculator with live stage scaling
    └── SettingsSheet.swift         # Automation settings & Acaia SDK license notice
AcaiaPearlBrewTests/                # Swift Testing unit tests for core engine & calculator
```

## Attribution

Acaia SDK — Copyright 2026 Acaia Corp. Licensed under the Apache License, Version 2.0. See [NOTICE](NOTICE).
