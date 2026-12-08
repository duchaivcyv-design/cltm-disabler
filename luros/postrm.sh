#!/bin/sh
# Maintainer post-removal script - Restart thermal monitoring

set -e

BOOTSTRAP_PREFIX="${1:?}"

log_action() {
    echo "[CLTM Post-remove] $1" >&2
}

log_action "Starting post-removal (Bootstrap: $BOOTSTRAP_PREFIX)"

# Step 1: Re-enable launchctl services
log_action "Re-enabling thermal services..."
launchctl enable "system/com.apple.thermalmonitord" 2>/dev/null || log_action "thermalmonitord not found"
launchctl enable "system/com.apple.ThermalMonitor" 2>/dev/null || log_action "ThermalMonitor not found"
launchctl enable "system/com.apple.power" 2>/dev/null || log_action "Power service not found"

# Step 2: Remove plist patches if they exist
THERMAL_PLIST="$BOOTSTRAP_PREFIX/System/Library/LaunchDaemons/com.apple.thermalmonitord.plist"
if [ -f "$THERMAL_PLIST.bak" ]; then
    log_action "Restoring original plist..."
    mv "$THERMAL_PLIST.bak" "$THERMAL_PLIST" 2>/dev/null || log_action "Could not restore plist"
fi

# Step 3: Remove disable marker
JBROOT_PATH="${BOOTSTRAP_PREFIX:-/}"
CLTM_MARKER="$JBROOT_PATH/etc/cltm-disabled"
rm -f "$CLTM_MARKER" 2>/dev/null || log_action "Marker not found"

# Step 4: Start thermal daemons
log_action "Starting thermal monitoring..."
launchctl start "system/com.apple.thermalmonitord" 2>/dev/null || log_action "Could not start thermalmonitord"
launchctl start "system/com.apple.ThermalMonitor" 2>/dev/null || log_action "Could not start ThermalMonitor"

log_action "Post-removal complete - thermal monitoring restored"
exit 0
