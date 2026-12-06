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
        ARCHS="arm64e"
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

# Compile tweak for each architecture
OUTPUT_DYLIB="$stage${LUROS_PREFIX}/Library/MobileSubstrate/DynamicLibraries/CLTMDisabler.dylib"
TEMP_DYLIBS=""

for ARCH in $ARCHS; do
    TEMP_DYLIB="${TMPDIR}CLTMDisabler-${ARCH}.dylib"
    
    echo "Compiling for $ARCH..."
    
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
cp "${LUROS_PROJECT_ROOT:?}"/Sources/Tweak.plist "$stage${LUROS_PREFIX}/Library/MobileSubstrate/DynamicLibraries/CLTMDisabler.plist"

# Create DEBIAN/control
echo "Creating DEBIAN/control..."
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
echo "Building deb package..."
dpkg-deb -b --root-owner-group "$stage" "${LUROS_PACKAGE_DIR:?}/"

PACKAGE_FILE=$(ls -1 "${LUROS_PACKAGE_DIR:?}"/*.deb | head -1)
echo "Build complete: $(ls -lh "$PACKAGE_FILE")"
echo "Package: $PACKAGE_FILE"

