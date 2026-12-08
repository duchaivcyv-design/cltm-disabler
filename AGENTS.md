# CLTM Disabler Pro - Build Documentation

## Project Overview
Advanced thermal management tweak for iOS that disables CLTM (Comfort Long-Term Monitoring) with CPU/GPU frequency control, display unlock, and kernel-level thermal patches.

**Package ID:** `com.thermal.cltm.disabler`
**Supported iOS:** 12.0 - 27.0.1
**Bootstrap:** roothide & rootless
**Version:** 2.1.0
**Device Support:** iPhone 5s - iPhone 18 Pro Max

## Build System
Workspace using external build script (`luros/build.sh`).

## Build Process

### Prerequisites
- Luros with toolchain (iOS 12.0+ SDK)
- Mobile Substrate dependency
- Note: Older devices (A7-A11) may have CPU feature limitations

### How it builds
1. `luros/build.sh` runs through `luros_project_build`
2. Compiles `Tweak.m` with clang for arm64 + arm64e
3. Uses lipo to create universal binary
4. Compiles preferences bundle (`PLRootListController.m`)
5. Creates MobileSubstrate dylib + preferences at:
   - Dylib: `@PREFIX@/Library/MobileSubstrate/DynamicLibraries/CLTMDisabler.dylib`
   - Prefs: `@PREFIX@/Library/PreferenceBundles/CLTMDisablerPrefs.bundle`
6. Packages into single `.deb` file

### Installation
```bash
luros_project_build          # Build debug
luros_package_install        # Install package
luros_device_respring        # Respring to load
luros_package_confirm_loaded --respring # Verify loaded
```

### Release Build
```bash
luros_project_build --configuration release --bootstrap roothide
luros_project_build --configuration release --bootstrap rootless
```

## Technical Architecture

### Tweak Features
- **Thermal Core** (Phase 2): Hooks all CLTM-related methods
- **Kernel Patches** (Phase 1.5-1.8): 
  - 6-layer kernel thermal patches (L1-L6)
  - Advanced patches L7-L11 for core clustering
  - Display frequency unlock (1-200Hz)
  - GPU framerate uncap
  - Panel power/brightness max
  - Display codec unlock
- **Settings Pane** (Preferences bundle):
  - Thermal control levels (Normal/Warning/Danger)
  - CPU/GPU frequency locking (1.2-3.0 GHz)
  - Display unlock controls (Hz/FPS/Power/Codecs)
  - Auto-boost and daemon control
  - Vietnamese localization support

### Hooking Strategy
- Intercepts known CLTM APIs: `setCLTMEnabled:`, `getCLTMState`, `enableCLTM`, etc.
- Fallback scan for thermal-related methods by name pattern matching
- Returns false/nil/0 for state queries; ignores setter calls
- Applies kernel patches at loading level (0-8) based on settings

### Settings Preference Domain
- Domain: `com.thermal.cltm.disabler`
- Read via CFPreferences (supports both mobile and root daemons)
- Reloadable via Darwin notification: `com.thermal.cltm.disabler/reload`

### Tweak Filter
- Loads into: `com.apple.thermal`, `com.apple.ThermalMonitor`
- Executables: `ThermalMonitor`, `thermalmonitord`

## Maintainer Scripts

### postinst (5-Level Disabling)
1. Kill thermal daemons (thermalmonitord, ThermalMonitor, Battman)
2. Disable via launchctl
3. Set Disabled=true in launch daemon plist
4. Create jailbreak config entry
5. Reload launchd config

### postrm
- Restart thermal daemon on removal

## Logging & Debugging
- Stderr logs via `fprintf` with `[CLTM]` prefix
- Build marker: "LurosLoaded" visible via `luros_package_confirm_loaded`
- Kernel patch audit output visible in logs

## Known Issues & Workarounds

### Tweak Not Loading
1. Check `luros_log_read` for dylib loading errors
2. Verify ThermalMonitor daemon running: `ps aux | grep -i thermal`
3. Force Settings app close and respring

### CLTM Still Shows in Settings UI
- UI may cache state; force close Settings
- Fully respring device to refresh UI

### Kernel Patches Not Applied
- Check `cltmKernelLevel` setting (must be >= 4)
- Display unlock requires level >= 1-5

## File Structure
```
├── Tweak.m                    # Main tweak code with hooking
├── Tweak.plist                # MobileSubstrate filter
├── control                    # Package metadata
├── KernelPatches/             # 22 kernel patch headers
│   ├── ThermalKernelLayers.h  # L1-L6 thermal patches
│   ├── ThermalLayers7_8.h     # L7-L8 advanced patches
│   ├── ThermalLayer11.h       # L11 core clustering
│   ├── DisplayFrequencyUnlock.h
│   ├── GPUFramerateUnlock.h
│   ├── PanelPowerBrightnessUnlock.h
│   ├── ExtremeDisplayUnlock.h # Combined unlock
│   └── [CPU/Device/Register headers]
├── Preferences/               # Settings bundle
│   ├── PLRootListController.m
│   └── Resources/
│       ├── Root.plist, Normal.plist, Warning.plist, Danger.plist
│       ├── entry.plist
│       └── vi.lproj/           # Vietnamese localization
├── luros/
│   ├── build.sh               # Build script
│   └── build-preferences.sh   # Preference bundle builder
└── luros-project.json         # Luros workspace config
```

## Build Troubleshooting

### Compilation Errors
- Check `I` flags include KernelPatches folder
- Verify SDK has Foundation + CoreFoundation frameworks
- Ensure clang can find ldid for signing

### Package Not Building
- Verify DEBIAN/control is properly formatted
- Check plist syntax with `python3 -c "import plistlib"`
- Ensure postinst/prerm/postrm are executable (755)

## Device Support
- **A-series**: A7 through A20 Pro (iPhone 5s - iPhone 18 Pro Max)
  - A7/A8/A9 (1.3-1.85 GHz)
  - A10/A11 (2.3-2.4 GHz)
  - A12/A13 (2.5-2.7 GHz)
  - A14/A15/A15 Pro (2.9-3.2 GHz)
  - A16/A17 Pro (3.4-3.8 GHz)
  - A18/A18 Pro (3.4-3.5 GHz)
- **iOS**: 12.0 - 27.0.1 (bootloader, CLTM structure compatibility)
- **Architectures**: arm64 + arm64e universal
- **GPU Frequencies**: 50 MHz (A7) → 3000 MHz (A20 Pro)

## Notes for Future Development
1. ✅ iOS 18.x+ support (via A17 Pro/A18/A18 Pro coverage)
2. ✅ Extend kernel patch coverage to A17/A18/A20 chips (complete)
3. ✅ iPhone 18 Pro/Pro Max support (A20 added)
3. Settings pane keyboard/accessibility improvements
4. Device-specific thermal offset calibration
5. Dynamic CPU frequency scaling profiles per app
