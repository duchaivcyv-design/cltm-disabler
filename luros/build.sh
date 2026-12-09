#!/bin/sh
set -eu
: "${LUROS_PACKAGE_DIR:?run this through luros_project_build}"
: "${LUROS_PROJECT_ROOT:?}" "${LUROS_BOOTSTRAP:?}" "${LUROS_ARCHITECTURE:?}"
: "${LUROS_BUILD_ID:?}" "${TMPDIR:?}"
: "${LUROS_PREFIX?}"

# Configuration: debug vs release (default: debug)
CONFIG="${LUROS_CONFIGURATION:-debug}"

# Bootstrap type: roothide, rootless, or rootful (standard)
BOOTSTRAP="${LUROS_BOOTSTRAP:-roothide}"

# Use iOS 16.4 SDK for better compatibility
SDK_ROOT="${LUROS_PROJECT_ROOT}/../../../SDKs/iphoneos16.4-7e4638db"
if [ ! -d "$SDK_ROOT" ]; then
    SDK_ROOT="${SDKROOT:-.}"
fi

stage="$(mktemp -d "${TMPDIR:?}stage.XXXXXX")"
trap 'rm -rf -- "${stage:?}"' EXIT

# Set optimization level based on configuration
case "$CONFIG" in
    debug)
        OPT_LEVEL="-O0 -g"
        STRIP_SYMBOLS=0
        CONFIG_SUFFIX="debug"
        ;;
    release)
        OPT_LEVEL="-O2"
        STRIP_SYMBOLS=1
        CONFIG_SUFFIX="release"
        ;;
    *)
        OPT_LEVEL="-O2"
        STRIP_SYMBOLS=1
        CONFIG_SUFFIX="release"
        ;;
esac

# Set prefix based on bootstrap type
case "$BOOTSTRAP" in
    roothide)
        PREFIX_LABEL="roothide (Perm Jailbreak)"
        ;;
    rootless)
        PREFIX_LABEL="rootless (Temp Jailbreak)"
        ;;
    rootful|standard)
        PREFIX_LABEL="rootful/Standard (Full Root)"
        BOOTSTRAP="rootful"
        ;;
    *)
        PREFIX_LABEL="$BOOTSTRAP"
        ;;
esac

echo "━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━"
echo "Build: $CONFIG | Bootstrap: $PREFIX_LABEL | Arch: $LUROS_ARCHITECTURE"
echo "━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━"

# Regenerate preference plists from the canonical source before staging.
if [ -f "${LUROS_PROJECT_ROOT}/tools/gen_prefs.py" ]; then
    command -v python3 >/dev/null 2>&1 || { echo "ERROR: python3 is required to generate Preferences resources"; exit 1; }
    python3 "${LUROS_PROJECT_ROOT}/tools/gen_prefs.py"
fi

# Determine which architectures to build
# iOS 12.0+ supports only 64-bit: arm64 (A10 Fusion+) and arm64e (A12+)
# 32-bit (armv7/armv7s) supports only iOS 10 max
# A7-A9: Upgrade to iOS 12.0+ requires 64-bit support (A10 Fusion or later)
ARCHS=""
LIPO_AVAILABLE=$(command -v lipo >/dev/null 2>&1 && echo 1 || echo 0)

# Check arm64 (A10 Fusion+) - required for iOS 12.0+
if clang -arch arm64 -v </dev/null 2>&1 | grep -q "arm64"; then
    ARCHS="$ARCHS arm64"
    echo "✓ arm64 support detected (A10 Fusion+, iOS 12.0+)"
fi

# Check arm64e (A12+) - modern devices with optimized binary
if [ "$LIPO_AVAILABLE" -eq 1 ] && clang -arch arm64e -v </dev/null 2>&1 | grep -q "arm64e"; then
    ARCHS="$ARCHS arm64e"
    echo "✓ arm64e support detected (A12+, optimized)"
fi

# Trim leading space
ARCHS=$(echo $ARCHS | xargs)

if [ -z "$ARCHS" ]; then
    echo "ERROR: No 64-bit architectures detected! iOS 12.0+ requires arm64/arm64e"
    exit 1
fi

echo "Building for architectures: $ARCHS (64-bit only for iOS 12.0+)"

# Create staging directories
mkdir -p "$stage/DEBIAN"
mkdir -p "$stage${LUROS_PREFIX}/Library/MobileSubstrate/DynamicLibraries"
mkdir -p "$stage${LUROS_PREFIX}/Library/PreferenceBundles/CLTMDisablerPrefs.bundle"
mkdir -p "$stage${LUROS_PREFIX}/Library/PreferenceLoader/Preferences"

# Compile tweak for each architecture
OUTPUT_DYLIB="$stage${LUROS_PREFIX}/Library/MobileSubstrate/DynamicLibraries/CLTMDisabler.dylib"
DYLIB_FILES=""

for ARCH in $ARCHS; do
    TEMP_DYLIB="${TMPDIR}CLTMDisabler-${ARCH}.dylib"
    
    echo "Compiling tweak for $ARCH ($CONFIG)..."
    
    clang -arch "$ARCH" \
        -isysroot "$SDK_ROOT" \
        -miphoneos-version-min=12.0 \
        -fPIC \
        -fvisibility=hidden \
        $OPT_LEVEL \
        -Wall \
        -Wno-deprecated-declarations \
        -Wno-error \
        -D_TARGET_OS_IPHONE \
        -DTARGET_OS_IPHONE=1 \
        -DTARGET_OS_MAC=0 \
        -DLUROS_CONFIGURATION_$(echo "$CONFIG" | tr a-z A-Z)=1 \
        -DLUROS_BOOTSTRAP_$(echo "$BOOTSTRAP" | tr a-z A-Z)=1 \
        -I"${LUROS_PROJECT_ROOT:?}" \
        -I"${LUROS_PROJECT_ROOT:?}"/KernelPatches \
        -DLUROS_BUILD_ID="\"$LUROS_BUILD_ID\"" \
        -DLUROS_PACKAGE_ID="\"com.thermal.cltm.disabler\"" \
        -shared \
        -framework Foundation \
        -framework CoreFoundation \
        "${LUROS_PROJECT_ROOT:?}"/Tweak.m \
        -o "$TEMP_DYLIB"
    
    DYLIB_FILES="$DYLIB_FILES $TEMP_DYLIB"
done

# Combine architectures into universal binary using lipo (if available)
if echo "$ARCHS" | grep -q "arm64e" && command -v lipo >/dev/null 2>&1; then
    echo "Creating universal binary (arm64 + arm64e)..."
    lipo -create $DYLIB_FILES -output "$OUTPUT_DYLIB"
    echo "✓ Universal binary created"
else
    # Single architecture - just copy arm64
    mv $(echo $DYLIB_FILES | awk '{print $1}') "$OUTPUT_DYLIB"
fi

# Clean up temp files
rm -f $DYLIB_FILES

# Strip symbols if release build
if [ "$STRIP_SYMBOLS" -eq 1 ]; then
    echo "Stripping debug symbols..."
    strip "$OUTPUT_DYLIB" 2>/dev/null || true
fi

# Sign dylib
echo "Signing dylib..."
ldid -S "$OUTPUT_DYLIB"

# Build and stage the Preferences pane.
# The Luros build path previously omitted this bundle entirely, unlike CI.
PREF_BUNDLE="$stage${LUROS_PREFIX}/Library/PreferenceBundles/CLTMDisablerPrefs.bundle"
PREF_ENTRY="$stage${LUROS_PREFIX}/Library/PreferenceLoader/Preferences"
PREF_BINS=""

echo "Building Preferences bundle..."
for ARCH in $ARCHS; do
    PREF_BIN="${TMPDIR}CLTMDisablerPrefs-${ARCH}"
    clang -arch "$ARCH" \
        -isysroot "$SDK_ROOT" \
        -miphoneos-version-min=12.0 \
        -fPIC -O2 -Wall -Wno-deprecated-declarations \
        -bundle -undefined dynamic_lookup \
        -framework Foundation -framework UIKit -framework IOKit \
        -I"${LUROS_PROJECT_ROOT:?}" \
        -I"${LUROS_PROJECT_ROOT:?}"/Preferences \
        "${LUROS_PROJECT_ROOT:?}"/Preferences/PLRootListController.m \
        -o "$PREF_BIN"
    PREF_BINS="$PREF_BINS $PREF_BIN"
done

if echo "$ARCHS" | grep -q "arm64e" && [ "$LIPO_AVAILABLE" -eq 1 ]; then
    lipo -create $PREF_BINS -output "$PREF_BUNDLE/CLTMDisablerPrefs"
else
    mv "$(echo "$PREF_BINS" | awk '{print $1}')" "$PREF_BUNDLE/CLTMDisablerPrefs"
fi
rm -f $PREF_BINS

if [ "$STRIP_SYMBOLS" -eq 1 ]; then
    strip -x "$PREF_BUNDLE/CLTMDisablerPrefs" 2>/dev/null || true
fi
ldid -S "$PREF_BUNDLE/CLTMDisablerPrefs"

for RESOURCE in Info.plist Root.plist Normal.plist Warning.plist Danger.plist; do
    cp "${LUROS_PROJECT_ROOT:?}/Preferences/Resources/$RESOURCE" "$PREF_BUNDLE/$RESOURCE"
done
# Include the clickable Settings banner in the Preferences bundle.
if [ -f "${LUROS_PROJECT_ROOT:?}/Preferences/Resources/CLTMBanner.png" ]; then
    cp "${LUROS_PROJECT_ROOT:?}/Preferences/Resources/CLTMBanner.png" "$PREF_BUNDLE/CLTMBanner.png"
fi

# Preserve the actual locale directory names present in the repository.
for LOCALE_DIR in "${LUROS_PROJECT_ROOT:?}"/Preferences/Resources/*.lproj; do
    [ -d "$LOCALE_DIR" ] || continue
    cp -R "$LOCALE_DIR" "$PREF_BUNDLE/"
done

cp "${LUROS_PROJECT_ROOT:?}/Preferences/Resources/entry.plist" \
   "$PREF_ENTRY/CLTMDisabler.plist"

for REQUIRED_FILE in \
    "$PREF_BUNDLE/CLTMDisablerPrefs" \
    "$PREF_BUNDLE/Info.plist" \
    "$PREF_BUNDLE/Root.plist" \
    "$PREF_BUNDLE/Normal.plist" \
    "$PREF_BUNDLE/Warning.plist" \
    "$PREF_BUNDLE/Danger.plist" \
    "$PREF_BUNDLE/CLTMBanner.png" \
    "$PREF_ENTRY/CLTMDisabler.plist"; do
    [ -f "$REQUIRED_FILE" ] || {
        echo "ERROR: missing required Preferences file: $REQUIRED_FILE"
        exit 1
    }
done

# Copy filter plist
echo "Copying filter plist..."
cp "${LUROS_PROJECT_ROOT:?}"/Tweak.plist "$stage${LUROS_PREFIX}/Library/MobileSubstrate/DynamicLibraries/CLTMDisabler.plist"

# Create DEBIAN/control
echo "Creating DEBIAN/control..."
# Use LUROS_ARCHITECTURE from Luros; fallback to detected architecture
PKG_ARCH="${LUROS_ARCHITECTURE:-iphoneos-arm64}"
cat > "$stage/DEBIAN/control" << EOF
Package: com.thermal.cltm.disabler
Name: CLTM Disabler Pro
Version: 2.1.1
Architecture: ${PKG_ARCH}
Maintainer: Thermal Team <dev@thermal.local>
Depends: firmware (>= 12.0), firmware (<= 27.0.1), mobilesubstrate (>= 0.9.5000)
Author: Thermal Team
Description: Advanced CLTM disabling with CPU/GPU frequency locking & auto-boost
 Pro features:
 • Force disable CLTM thermal monitoring
 • Lock CPU/GPU frequencies (1.3-3.85 GHz & 50-2900 MHz)
 • Auto-boost CPU/GPU when lag detected
 • Force kill thermalmonitord daemon
 • Prevent thermal throttling permanently
 • 11-layer kernel thermal patches
 • Display frequency unlock (1-200 Hz)
 • Settings panel with granular controls
 • Universal binary (arm64, arm64e)
 Supported devices: A10 Fusion+ (iPhone 6S+) through A20 (iPhone 16)
 Architectures: arm64 (A10 Fusion+), arm64e (A12+) [iOS 12.0+ 64-bit required]
 Note: A7-A9 users require iOS <12.0 for 32-bit support
 Built: CONFIG_$(echo "$CONFIG" | tr a-z A-Z) | BOOTSTRAP_$(echo "$BOOTSTRAP" | tr a-z A-Z)
Homepage: https://github.com/thermal/cltm-disabler-pro
EOF

# Create postinst script
echo "Creating maintainer scripts..."
mkdir -p "$stage/DEBIAN"
cat > "$stage/DEBIAN/postinst" << 'EOF'
#!/bin/sh
set -e

if [ "$1" = "configure" ]; then
    # === LEVEL 1: Kill thermal daemons only (NOT SpringBoard/Preferences) ===
    killall -9 thermalmonitord 2>/dev/null || true
    killall -9 ThermalMonitor 2>/dev/null || true
    
    # === LEVEL 2: Disable via launchctl ===
    launchctl stop com.apple.thermalmonitord 2>/dev/null || true
    launchctl unload /System/Library/LaunchDaemons/com.apple.thermalmonitord.plist 2>/dev/null || true
    
    # === LEVEL 3: Disable launchd plist (handle roothide/rootless/rootful) ===
    PLIST_PATH="/System/Library/LaunchDaemons/com.apple.thermalmonitord.plist"
    if [ -f "$PLIST_PATH" ]; then
        plutil -replace "Disabled" -bool true "$PLIST_PATH" 2>/dev/null || true
    fi
    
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
    # Restart thermal daemon if uninstalling
    launchctl start com.apple.thermalmonitord 2>/dev/null || true
fi

exit 0
EOF

chmod 755 "$stage/DEBIAN/postrm"

# Build the package to one deterministic filename. Do not select the first
# *.deb in LUROS_PACKAGE_DIR: that may be an older build left in the folder.
echo "Building deb package..."
mkdir -p "${LUROS_PACKAGE_DIR:?}"
PACKAGE_VERSION="2.1.1"
PACKAGE_FILE="${LUROS_PACKAGE_DIR}/com.thermal.cltm.disabler_${PACKAGE_VERSION}_${PKG_ARCH}.deb"
rm -f "$PACKAGE_FILE"

dpkg-deb -b --root-owner-group "$stage" "$PACKAGE_FILE"

# Verify the exact artifact just produced, not a stale package.
[ -s "$PACKAGE_FILE" ] || {
    echo "ERROR: dpkg-deb did not create a non-empty package: $PACKAGE_FILE"
    exit 1
}
if command -v dpkg-deb >/dev/null 2>&1; then
    echo "Verifying package contents..."
    dpkg-deb --info "$PACKAGE_FILE"
    dpkg-deb --contents "$PACKAGE_FILE"
fi

echo "Build complete: $(ls -lh "$PACKAGE_FILE")"
echo "Uncompressed installed size (from control): $(dpkg-deb -f "$PACKAGE_FILE" Installed-Size 2>/dev/null || echo unavailable) KB"
echo "Package: $PACKAGE_FILE"
echo "━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━"
