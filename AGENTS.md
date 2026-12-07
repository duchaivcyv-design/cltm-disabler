# CLTM Disabler - Build Documentation

## Project Overview
This is a tweak that disables CLTM (Comfort Long-Term Monitoring) thermal management state in iOS Settings ▸ Battman ▸ Hardware Temperature.

**Package ID:** `com.thermal.cltm.disabler`
**Supported iOS:** 15.0 - 17.0
**Bootstrap:** roothide & rootless

## Build System
This workspace uses external build with a custom shell script.

## Build Process

### Prerequisites
- Luros with toolchain installed (iOS 15.0+ SDK)
- Mobile Substrate dependency available

### How it builds
1. The build script `luros/build.sh` runs through `luros_project_build`
2. Compiles `Tweak.m` (project root) with clang
3. Links against Foundation and os frameworks
4. Creates MobileSubstrate dylib at:
   - roothide: `/Library/MobileSubstrate/DynamicLibraries/CLTMDisabler.dylib`
   - rootless: `/var/jb/Library/MobileSubstrate/DynamicLibraries/CLTMDisabler.dylib`
5. Packages into single `.deb` file

### Installation
```
luros_project_build          # Build debug
luros_package_install        # Install package
luros_device_respring        # Respring to load
luros_package_confirm_loaded --respring # Verify loaded
```

### Release Build
```
luros_project_build --configuration release --bootstrap roothide
luros_project_build --configuration release --bootstrap rootless
# Then publish or release on GitHub
```

## Technical Details

### How it works
- Hooks into ThermalMonitor daemon
- Targets multiple possible CLTM APIs:
  - `setCLTMMonitoringEnabled:`
  - `setCLTMEnabled:`
  - `initializeCLTM`
  - `getCLTMState`
  
- Forces CLTM to stay disabled by:
  - Intercepting enable calls and forcing NO
  - Preventing CLTM initialization
  - Returning NO for state queries

### Tweak Filter
The `Tweak.plist` loads the dylib into:
- Bundle: `com.apple.thermal`, `com.apple.ThermalMonitor`
- Executable: `ThermalMonitor`, `thermalmonitord`

### Logging
Build logs "LurosLoaded" marker visible via `luros_package_confirm_loaded`
Runtime logs via `os_log` under subsystem `com.thermal.cltm.disabler`

## Troubleshooting

### Not loading?
1. Check `luros_log_read` for errors
2. Verify ThermalMonitor daemon is running
3. Try respring with Settings app crash

### CLTM still showing in Settings?
1. The UI may cache the state
2. Force close Settings app
3. Full respring with `luros_device_respring`

## Future Improvements
- Support iOS 18.x
- More comprehensive CLTM API coverage
- Settings pane for enable/disable toggle
