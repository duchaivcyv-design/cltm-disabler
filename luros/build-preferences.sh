#!/bin/sh
# Build ONLY the Preferences bundle binary for CLTM Disabler (standalone helper).
# build.sh already does this as part of the full package; this is for quick iteration.
set -eu
: "${LUROS_PROJECT_ROOT:?}" "${SDKROOT:?}"

OUTPUT="${LUROS_PROJECT_ROOT}/.build-preferences-output"
mkdir -p "$OUTPUT"

clang -arch arm64e \
    -isysroot "$SDKROOT" \
    -miphoneos-version-min=15.0 \
    -fPIC -O2 -Wall -Wno-deprecated-declarations \
    -bundle \
    -framework Foundation -framework UIKit \
    -undefined dynamic_lookup \
    "${LUROS_PROJECT_ROOT}/Preferences/PLRootListController.m" \
    -o "$OUTPUT/CLTMDisablerPrefs"

ldid -S "$OUTPUT/CLTMDisablerPrefs"
echo "✓ Preferences bundle binary built at $OUTPUT/CLTMDisablerPrefs"
