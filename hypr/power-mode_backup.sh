#!/bin/bash

STATUS=$(cat /sys/class/power_supply/AC*/online)

if [ "$STATUS" = "1" ]; then
    echo "AC mode"
    
    # Kill Waybar
    pkill waybar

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
    
    # Kill Quickshell and background python daemons
    pkill -f quickshell
    pkill -f focus_daemon.py

    # Start Waybar
    if ! pgrep -x "waybar" > /dev/null; then
        waybar &
    fi
fi
