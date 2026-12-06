#!/bin/sh
set -eu
: "${LUROS_PACKAGE_DIR:?run this through luros_project_build}"
: "${LUROS_PROJECT_ROOT:?}" "${LUROS_BOOTSTRAP:?}" "${LUROS_ARCHITECTURE:?}"
: "${LUROS_BUILD_ID:?}" "${TMPDIR:?}"
: "${LUROS_PREFIX?}"

stage="$(mktemp -d "${TMPDIR:?}stage.XXXXXX")"
trap 'rm -rf -- "${stage:?}"' EXIT

# Determine architecture
if [ "$LUROS_BOOTSTRAP" = "roothide" ]; then
    ARCH="arm64e"
else
    ARCH="arm64"
fi

# Create staging directories
mkdir -p "$stage/DEBIAN"
mkdir -p "$stage${LUROS_PREFIX}/Library/MobileSubstrate/DynamicLibraries"

# Compile tweak
OUTPUT_DYLIB="$stage${LUROS_PREFIX}/Library/MobileSubstrate/DynamicLibraries/CLTMDisabler.dylib"

clang -arch "$ARCH" \
    -isysroot "$SDKROOT" \
    -miphoneos-version-min=15.0 \
    -fPIC \
    -fvisibility=hidden \
    -O2 \
    -Wall \
    -Werror=unguarded-availability-new \
    -DLUROS_BOOTSTRAP_$(echo "$LUROS_BOOTSTRAP" | tr a-z A-Z)=1 \
    -DLUROS_BUILD_ID="\"$LUROS_BUILD_ID\"" \
    -DLUROS_PACKAGE_ID="\"com.thermal.cltm.disabler\"" \
    -shared \
    -dynamically_loaded_dylib \
    -framework Foundation \
    -framework os \
    "${LUROS_PROJECT_ROOT:?}"/Sources/Tweak.m \
    -o "$OUTPUT_DYLIB"

# Sign dylib
ldid -S "$OUTPUT_DYLIB"

# Copy filter plist
cp "${LUROS_PROJECT_ROOT:?}"/Sources/Tweak.plist "$stage${LUROS_PREFIX}/Library/MobileSubstrate/DynamicLibraries/CLTMDisabler.plist"

# Create DEBIAN/control
cat > "$stage/DEBIAN/control" << 'EOF'
Package: com.thermal.cltm.disabler
Name: CLTM Disabler
Version: 1.0.0
Architecture: iphoneos-arm64e
Maintainer: Thermal Team <dev@thermal.local>
Depends: firmware (>= 15.0), firmware (<= 17.0), mobilesubstrate (>= 0.9.5000)
Author: Thermal Team
Description: Disable CLTM (Comfort Long-Term Monitoring) thermal management state
 This tweak disables CLTM state reporting in the Hardware Temperature settings.
 Supported: iOS 15.0 - 17.0
Homepage: https://github.com/thermal/cltm-disabler
EOF

# Fix architecture line based on bootstrap
if [ "$LUROS_BOOTSTRAP" = "rootless" ]; then
    sed -i 's/iphoneos-arm64e/iphoneos-arm64/g' "$stage/DEBIAN/control"
fi

# Create postinst script
mkdir -p "$stage/DEBIAN"
cat > "$stage/DEBIAN/postinst" << 'EOF'
#!/bin/sh
set -e

if [ "$1" = "configure" ]; then
    if command -v uicache >/dev/null 2>&1; then
        uicache -p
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

# Build deb package
dpkg-deb -b --root-owner-group "$stage" "${LUROS_PACKAGE_DIR:?}/"

echo "Build complete: $(ls -lh "${LUROS_PACKAGE_DIR:?}"/*.deb)"
