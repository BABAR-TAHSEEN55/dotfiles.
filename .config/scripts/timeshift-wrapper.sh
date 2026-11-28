#!/bin/bash
# Get Wayland env vars from the session
if [ -z "$WAYLAND_DISPLAY" ]; then
    WAYLAND_DISPLAY=wayland-0
fi

export WAYLAND_DISPLAY="$WAYLAND_DISPLAY"
export XDG_RUNTIME_DIR="${XDG_RUNTIME_DIR:-/run/user/$(id -u)}"

# Allow root to access display
xhost +si:localuser:root 2>/dev/null || true

# Run timeshift with preserved env vars
sudo -E timeshift-launcher
