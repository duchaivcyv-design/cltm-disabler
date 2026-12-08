#!/bin/sh
# Maintainer post-installation script
# Kill thermal daemons & apply permanent disables

set -e

BOOTSTRAP_PREFIX="${1:?}"

# Log to stderr
log_action() {
    echo "[CLTM Post-install] $1" >&2
}

log_action "Starting post-installation (Bootstrap: $BOOTSTRAP_PREFIX)"

# Step 1: Kill thermal daemons immediately
log_action "Killing thermal monitoring daemons..."
killall -9 thermalmonitord 2>/dev/null || log_action "thermalmonitord not running"
killall -9 ThermalMonitor 2>/dev/null || log_action "ThermalMonitor not running"
killall -9 Battman 2>/dev/null || log_action "Battman not running"

# Step 2: Disable via launchctl (roothide/rootless)
log_action "Disabling via launchctl..."
launchctl disable "system/com.apple.thermalmonitord" 2>/dev/null || true
launchctl disable "system/com.apple.ThermalMonitor" 2>/dev/null || true
launchctl disable "system/com.apple.power" 2>/dev/null || true

# Step 3: Modify launch daemon plist to set Disabled=true
THERMAL_PLIST="$BOOTSTRAP_PREFIX/System/Library/LaunchDaemons/com.apple.thermalmonitord.plist"
if [ -f "$THERMAL_PLIST" ]; then
    log_action "Patching thermalmonitord plist..."
    # Use sed to inject Disabled=true before closing </dict>
    sed -i.bak 's|</dict>|  <key>Disabled</key>\n  <true/>\n</dict>|g' "$THERMAL_PLIST" 2>/dev/null || log_action "Failed to patch plist"
fi

# Step 4: Create jailbreak disable marker (roothide)
if [ -d "/var/jb" ] || [ -d "/rootfs" ]; then
    JBROOT_PATH="${BOOTSTRAP_PREFIX:-/}"
    CLTM_MARKER="$JBROOT_PATH/etc/cltm-disabled"
    touch "$CLTM_MARKER" 2>/dev/null || log_action "Could not create CLTM marker"
    log_action "CLTM disable marker created"
fi

# Step 5: Reload launchd configuration
log_action "Reloading launchd..."
launchctl reboot userspace 2>/dev/null || log_action "Could not trigger userspace reboot"

log_action "Post-installation complete!"
exit 0
