# CLTM Disabler

Disable CLTM (Comfort Long-Term Monitoring) thermal management state in iOS Settings.

## What it does
Removes the "CLTM State: Using CLTMv2" display from Settings ▸ Battman ▸ Hardware Temperature

## Installation

### From this repository (Luros)
```bash
luros_project_build
luros_package_install
luros_device_respring
```

### From compiled .deb
Add this repository to your package manager:
```
https://github.com/thermal/cltm-disabler/releases/download/latest/
```

## Compatibility
- **iOS:** 15.0 - 17.0
- **Bootstrap:** roothide & rootless
- **Arch:** arm64, arm64e

## Technical Details
Hooks into `ThermalMonitor` daemon to intercept and disable CLTM state reporting.

## Building
Requires Luros with an iOS SDK (15.0+) and toolchain installed.

```
luros_project_build --configuration debug
```

For release:
```
luros_project_build --configuration release --bootstrap roothide
luros_project_build --configuration release --bootstrap rootless
```

## Support
Report issues on GitHub

## License
MIT
