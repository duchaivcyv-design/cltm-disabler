#!/bin/sh
# Build ONLY the Preferences bundle binary for CLTM Disabler (standalone helper).
# Produces a universal arm64 + arm64e binary, matching luros/build.sh.
set -eu
: "${LUROS_PROJECT_ROOT:?}" "${SDKROOT:?}"

OUTPUT="${LUROS_PROJECT_ROOT}/.build-preferences-output"
mkdir -p "$OUTPUT"

BINS=""
for ARCH in arm64 arm64e; do
    clang -arch "$ARCH" \
        -isysroot "$SDKROOT" \
        -miphoneos-version-min=15.0 \
        -fPIC -O2 -Wall -Wno-deprecated-declarations \
        -bundle \
        -framework Foundation -framework UIKit \
        -undefined dynamic_lookup \
        "${LUROS_PROJECT_ROOT}/Preferences/PLRootListController.m" \
        -o "$OUTPUT/CLTMDisablerPrefs-$ARCH"
    BINS="$BINS $OUTPUT/CLTMDisablerPrefs-$ARCH"
done

lipo -create $BINS -output "$OUTPUT/CLTMDisablerPrefs"
rm -f $BINS
ldid -S "$OUTPUT/CLTMDisablerPrefs"

# Confirm both slices are present
lipo -info "$OUTPUT/CLTMDisablerPrefs"
echo "✓ Preferences bundle binary built at $OUTPUT/CLTMDisablerPrefs"
