#!/bin/sh
# Warn on low battery and suspend when critical. Run by battery-watch.timer.
WARN=15
CRIT=5
BAT=/sys/class/power_supply/BAT0
FLAG="${XDG_RUNTIME_DIR:-/tmp}/battery-watch-warned"

status=$(cat "$BAT/status")
cap=$(cat "$BAT/capacity")

if [ "$status" != "Discharging" ]; then
    rm -f "$FLAG"
    exit 0
fi

if [ "$cap" -le "$CRIT" ]; then
    notify-send -u critical "Battery critical: ${cap}%" "Suspending now"
    sleep 5
    systemctl suspend
elif [ "$cap" -le "$WARN" ] && [ ! -e "$FLAG" ]; then
    notify-send -u critical "Battery low: ${cap}%" "Plug in the charger"
    touch "$FLAG"
fi
