#!/bin/bash

STATUS=$(cat /sys/class/power_supply/AC*/online)
MONITOR="eDP-1"
STATE_FILE="/tmp/current_power_state"

# Read the last known state
LAST_STATE=$(cat "$STATE_FILE" 2>/dev/null)

# If the state hasn't changed, exit silently without doing anything!
if [ "$STATUS" = "$LAST_STATE" ]; then
    exit 0
fi

# Save the new state so it remembers for next time
echo "$STATUS" > "$STATE_FILE"

if [ "$STATUS" = "1" ]; then
    echo "AC mode"
    
    # Boost Refresh Rate to 144Hz
    hyprctl keyword monitor $MONITOR,1920x1080@144,0x0,1

    # Kill Waybar and battery notification daemon
    pkill waybar
    pkill swaync

    # Start Quickshell components
    if ! pgrep -f "Main.qml" > /dev/null; then
        quickshell -p ~/.config/hypr/scripts/quickshell/Main.qml &
        quickshell -p ~/.config/hypr/scripts/quickshell/TopBar.qml &
        quickshell -p ~/.config/hypr/scripts/quickshell/DynamicIsland.qml &
        quickshell -p ~/.config/hypr/scripts/quickshell/AppLauncher.qml &
        quickshell -p ~/.config/hypr/scripts/quickshell/ClipboardViewer.qml &
        python3 ~/.config/hypr/scripts/quickshell/focustime/focus_daemon.py &
    fi

else
    echo "Battery mode"
    
    # Drop Refresh Rate to 60Hz to save battery
    hyprctl keyword monitor $MONITOR,1920x1080@60,0x0,1

    # Kill Quickshell and background python daemons
    pkill -f quickshell
    pkill -f focus_daemon.py

    # Start SwayNC (Notification Daemon) so screenshots don't crash
    if ! pgrep -x "swaync" > /dev/null; then
        swaync &
    fi

    # Start Waybar
    if ! pgrep -x "waybar" > /dev/null; then
        export WAYLAND_DISPLAY=wayland-1
        export XDG_RUNTIME_DIR=/run/user/$(id -u)
        waybar &
    fi
fi
