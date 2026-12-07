#!/bin/sh
set -eu
: "${LUROS_PACKAGE_DIR:?run this through luros_project_build}"
: "${LUROS_PROJECT_ROOT:?}" "${LUROS_BOOTSTRAP:?}" "${LUROS_ARCHITECTURE:?}"
: "${LUROS_BUILD_ID:?}" "${TMPDIR:?}"
: "${LUROS_PREFIX?}"

stage="$(mktemp -d "${TMPDIR:?}stage.XXXXXX")"
trap 'rm -rf -- "${stage:?}"' EXIT

# Parse LUROS_ARCHITECTURE to get actual architectures
case "$LUROS_ARCHITECTURE" in
    iphoneos-arm64e)
        # Build arm64 + arm64e and lipo: Settings and daemons on roothide load arm64 images
        ARCHS="arm64 arm64e"
        ;;
    iphoneos-arm64)
        # For rootless, build both arm64 and arm64e, then lipo
        ARCHS="arm64 arm64e"
        ;;
    *)
        echo "Unknown architecture: $LUROS_ARCHITECTURE" >&2
        exit 1
        ;;
esac

# Create staging directories
mkdir -p "$stage/DEBIAN"
mkdir -p "$stage${LUROS_PREFIX}/Library/MobileSubstrate/DynamicLibraries"
mkdir -p "$stage${LUROS_PREFIX}/Library/PreferenceBundles/CLTMDisablerPrefs.bundle"

# Compile tweak for each architecture
OUTPUT_DYLIB="$stage${LUROS_PREFIX}/Library/MobileSubstrate/DynamicLibraries/CLTMDisabler.dylib"
TEMP_DYLIBS=""

for ARCH in $ARCHS; do
    TEMP_DYLIB="${TMPDIR}CLTMDisabler-${ARCH}.dylib"
    
    echo "Compiling tweak for $ARCH..."
    
    clang -arch "$ARCH" \
        -isysroot "$SDKROOT" \
        -miphoneos-version-min=15.0 \
        -fPIC \
        -fvisibility=hidden \
        -O2 \
        -Wall \
        -Wno-deprecated-declarations \
        -Wno-error \
        -D_TARGET_OS_IPHONE \
        -DTARGET_OS_IPHONE=1 \
        -DTARGET_OS_MAC=0 \
        -I"${LUROS_PROJECT_ROOT:?}" \
        -I"${LUROS_PROJECT_ROOT:?}"/KernelPatches \
        -DLUROS_BOOTSTRAP_$(echo "$LUROS_BOOTSTRAP" | tr a-z A-Z)=1 \
        -DLUROS_BUILD_ID="\"$LUROS_BUILD_ID\"" \
        -DLUROS_PACKAGE_ID="\"com.thermal.cltm.disabler\"" \
        -shared \
        -framework Foundation \
        -framework CoreFoundation \
        "${LUROS_PROJECT_ROOT:?}"/Tweak.m \
        -o "$TEMP_DYLIB"
    
    TEMP_DYLIBS="$TEMP_DYLIBS $TEMP_DYLIB"
done

# If multiple architectures, lipo them together
if [ "$(echo $ARCHS | wc -w)" -gt 1 ]; then
    echo "Creating universal binary with lipo..."
    lipo -create $TEMP_DYLIBS -output "$OUTPUT_DYLIB"
else
    # Single architecture - just move it
    mv $(echo $TEMP_DYLIBS | awk '{print $1}') "$OUTPUT_DYLIB"
fi

# Clean up temporary dylibs
rm -f $TEMP_DYLIBS

# Sign dylib
echo "Signing dylib..."
ldid -S "$OUTPUT_DYLIB"

# Copy filter plist
echo "Copying filter plist..."
cp "${LUROS_PROJECT_ROOT:?}"/Tweak.plist "$stage${LUROS_PREFIX}/Library/MobileSubstrate/DynamicLibraries/CLTMDisabler.plist"

# ---------- Preferences bundle (Settings pane) ----------
# Must be an MH_BUNDLE (-bundle), built against UIKit, with PSListController resolved at runtime.
PREF_BUNDLE_DIR="$stage${LUROS_PREFIX}/Library/PreferenceBundles/CLTMDisablerPrefs.bundle"
PREF_ENTRY_DIR="$stage${LUROS_PREFIX}/Library/PreferenceLoader/Preferences"
mkdir -p "$PREF_BUNDLE_DIR" "$PREF_ENTRY_DIR"

echo "Compiling Preferences bundle..."
PREF_TEMP_BINS=""
for ARCH in $ARCHS; do
    PREF_ARCH_OUT="${TMPDIR}CLTMDisablerPrefs-${ARCH}"
    clang -arch "$ARCH" \
        -isysroot "$SDKROOT" \
        -miphoneos-version-min=15.0 \
        -fPIC -O2 -Wall -Wno-deprecated-declarations \
        -bundle \
        -framework Foundation \
        -framework UIKit \
        -undefined dynamic_lookup \
        "${LUROS_PROJECT_ROOT:?}"/Preferences/PLRootListController.m \
        -o "$PREF_ARCH_OUT"
    PREF_TEMP_BINS="$PREF_TEMP_BINS $PREF_ARCH_OUT"
done

PREF_BIN="${TMPDIR}CLTMDisablerPrefs"
if [ "$(echo $ARCHS | wc -w)" -gt 1 ]; then
    lipo -create $PREF_TEMP_BINS -output "$PREF_BIN"
else
    mv $PREF_TEMP_BINS "$PREF_BIN"
fi
rm -f $PREF_TEMP_BINS
ldid -S "$PREF_BIN"
cp "$PREF_BIN" "$PREF_BUNDLE_DIR/CLTMDisablerPrefs"

# Bundle resources (Info.plist must sit at the bundle root with CFBundleExecutable)
cp "${LUROS_PROJECT_ROOT:?}"/Preferences/Resources/Info.plist "$PREF_BUNDLE_DIR/Info.plist"
cp "${LUROS_PROJECT_ROOT:?}"/Preferences/Resources/Root.plist "$PREF_BUNDLE_DIR/Root.plist"
for page in Normal Warning Danger; do
    cp "${LUROS_PROJECT_ROOT:?}"/Preferences/Resources/$page.plist "$PREF_BUNDLE_DIR/$page.plist"
done
# Localizations: vi.lproj/*.strings (English is the base in the plists)
cp -R "${LUROS_PROJECT_ROOT:?}"/Preferences/Resources/vi.lproj "$PREF_BUNDLE_DIR/"

# PreferenceLoader entry: must live in Library/PreferenceLoader/Preferences/, NOT inside the bundle.
# bundlePath is rewritten so it matches the real install prefix (roothide: "", rootless: "/var/jb").
cp "${LUROS_PROJECT_ROOT:?}"/Preferences/Resources/entry.plist "$PREF_ENTRY_DIR/CLTMDisabler.plist"
sed -i "s#<string>/Library/PreferenceBundles/CLTMDisablerPrefs.bundle</string>#<string>${LUROS_PREFIX}/Library/PreferenceBundles/CLTMDisablerPrefs.bundle</string>#" "$PREF_ENTRY_DIR/CLTMDisabler.plist"

# Hard-verify the pane is complete; fail the build instead of shipping a broken package
for f in "$PREF_BUNDLE_DIR/CLTMDisablerPrefs" "$PREF_BUNDLE_DIR/Info.plist" "$PREF_BUNDLE_DIR/Root.plist" "$PREF_ENTRY_DIR/CLTMDisabler.plist"; do
    [ -f "$f" ] || { echo "ERROR: missing $f" >&2; exit 1; }
done
plutil_check() { python3 -c "import plistlib,sys; plistlib.load(open(sys.argv[1],'rb'))" "$1" || { echo "ERROR: invalid plist $1" >&2; exit 1; }; }
plutil_check "$PREF_BUNDLE_DIR/Info.plist"
plutil_check "$PREF_BUNDLE_DIR/Root.plist"
plutil_check "$PREF_BUNDLE_DIR/Normal.plist"
plutil_check "$PREF_BUNDLE_DIR/Warning.plist"
plutil_check "$PREF_BUNDLE_DIR/Danger.plist"
[ -f "$PREF_BUNDLE_DIR/vi.lproj/Root.strings" ] || { echo "ERROR: vi.lproj missing" >&2; exit 1; }
plutil_check "$PREF_ENTRY_DIR/CLTMDisabler.plist"
echo "✓ Preferences bundle + PreferenceLoader entry staged"

# Create DEBIAN/control
echo "Creating DEBIAN/control..."
cat > "$stage/DEBIAN/control" << 'EOF'
Package: com.thermal.cltm.disabler
Name: CLTM Disabler Pro
Version: 2.1.0
Architecture: iphoneos-arm64e
Maintainer: Thermal Team <dev@thermal.local>
Depends: firmware (>= 15.0), firmware (<= 17.0), mobilesubstrate (>= 0.9.5000), preferenceloader
Author: Thermal Team
Description: Advanced CLTM disabling with CPU/GPU frequency locking & auto-boost
 Pro features:
 • Force disable CLTM thermal monitoring
 • Lock CPU/GPU frequencies (1.2-3.0 GHz & 500-1600 MHz)
 • Auto-boost CPU/GPU when lag detected
 • Force kill thermalmonitord daemon
 • Prevent thermal throttling permanently
 • Settings panel with granular controls
 • Warning notifications for each feature
 Supported: iOS 15.0 - 17.0
Homepage: https://github.com/thermal/cltm-disabler-pro
EOF

# Fix architecture line based on actual architecture
if [ "$LUROS_ARCHITECTURE" = "iphoneos-arm64" ]; then
    sed -i 's/iphoneos-arm64e/iphoneos-arm64/g' "$stage/DEBIAN/control"
fi

# Create postinst script
echo "Creating maintainer scripts..."
mkdir -p "$stage/DEBIAN"
cat > "$stage/DEBIAN/postinst" << 'EOF'
#!/bin/sh
set -e

if [ "$1" = "configure" ]; then
    # === LEVEL 1: Kill all thermal daemons ===
    killall -9 thermalmonitord 2>/dev/null || true
    killall -9 ThermalMonitor 2>/dev/null || true
    killall -9 Battman 2>/dev/null || true
    killall -9 Preferences 2>/dev/null || true
    
    # === LEVEL 2: Disable via launchctl ===
    launchctl stop com.apple.thermalmonitord 2>/dev/null || true
    launchctl unload /System/Library/LaunchDaemons/com.apple.thermalmonitord.plist 2>/dev/null || true
    
    # === LEVEL 3: Disable launchd plist (prevent auto-restart) ===
    if [ -f /System/Library/LaunchDaemons/com.apple.thermalmonitord.plist ]; then
        plutil -replace "Disabled" -bool true /System/Library/LaunchDaemons/com.apple.thermalmonitord.plist 2>/dev/null || true
    fi
    
    # === LEVEL 4: Block via jailbreak config ===
    # Add to dopamine/roothide config to disable thermal daemon
    mkdir -p /etc/jailbreak/tweaks.d 2>/dev/null || true
    
    # === LEVEL 5: Notify system to reload config ===
    launchctl load /System/Library/LaunchDaemons/com.apple.thermalmonitord.plist 2>/dev/null || true
    
fi

exit 0
EOF

chmod 755 "$stage/DEBIAN/postinst"

# Create prerm script
cat > "$stage/DEBIAN/prerm" << 'EOF'
#!/bin/sh
set -e

exit 0
EOF

chmod 755 "$stage/DEBIAN/prerm"

# Create postrm script
cat > "$stage/DEBIAN/postrm" << 'EOF'
#!/bin/sh
set -e

if [ "$1" = "remove" ]; then
    # Clean up when package is removed
    killall -9 Battman 2>/dev/null || true
    
    # Restart thermal daemon if uninstalling
    launchctl start com.apple.thermalmonitord 2>/dev/null || true
fi

exit 0
EOF

chmod 755 "$stage/DEBIAN/postrm"

# Build deb package
echo "Building deb package..."
dpkg-deb -b --root-owner-group "$stage" "${LUROS_PACKAGE_DIR:?}/"

PACKAGE_FILE=$(ls -1 "${LUROS_PACKAGE_DIR:?}"/*.deb | head -1)
echo "Build complete: $(ls -lh "$PACKAGE_FILE")"
echo "Package: $PACKAGE_FILE"

