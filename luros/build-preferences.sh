#!/bin/sh
# Build Preferences bundle for CLTM Disabler
# This is called separately to compile the preferences UI

set -eu

: "${LUROS_PROJECT_ROOT:?}" "${SDKROOT:?}"

BUNDLE_DIR="${LUROS_PROJECT_ROOT}/Preferences"
OUTPUT="${LUROS_PROJECT_ROOT}/.build-preferences-output"

mkdir -p "$OUTPUT"

# Compile minimal controller
echo "Building Preferences bundle controller..."
clang -arch arm64e \
    -isysroot "$SDKROOT" \
    -miphoneos-version-min=15.0 \
    -fPIC \
    -fvisibility=hidden \
    -framework Foundation \
    -framework CoreFoundation \
    -shared \
    -install_name "/Library/PreferenceBundles/CLTMDisablerPrefs.bundle/CLTMDisablerPrefs" \
    "$BUNDLE_DIR/PLRootListController.m" \
    -o "$OUTPUT/CLTMDisablerPrefs"

# Sign it
ldid -S "$OUTPUT/CLTMDisablerPrefs"

echo "✓ Preferences bundle dylib built at $OUTPUT/CLTMDisablerPrefs"
