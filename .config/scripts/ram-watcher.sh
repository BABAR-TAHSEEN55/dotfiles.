#!/usr/bin/env bash
#
# ram-watchdog.sh
# Watches system RAM usage and fires a mako notification (via notify-send)
# when usage crosses a warning / critical threshold, so you can close apps
# before an OOM crash.
#
# Requires: mako running as your notification daemon, and `notify-send`
# (from libnotify) installed. Install if missing:
#   sudo apt install libnotify-bin
#
# Usage:
#   chmod +x ram-watchdog.sh
#   ./ram-watchdog.sh &
#
# Tune these as you like:
WARN_THRESHOLD=85     # % used -> low-urgency heads up
CRIT_THRESHOLD=95     # % used -> critical, stays on screen till dismissed
CHECK_INTERVAL=5       # seconds between checks
COOLDOWN=60             # seconds to wait before re-notifying at same level

last_warn=0
last_crit=0

notify() {
    local urgency="$1" title="$2" body="$3"

    local icon

    if [[ "$urgency" == "critical" ]]; then
        icon="$HOME/.local/share/icons/Tela/32/status/dialog-error.svg"
    else
        icon="$HOME/.local/share/icons/Tela/32/status/dialog-information.svg"
    fi

    notify-send \
        -u "$urgency" \
        -a "ram-watchdog" \
        -i "$icon" \
        "$title" \
        "$body"
}

while true; do
    # Compute % memory used from /proc/meminfo (more reliable than parsing `free`)
    mem_total=$(awk '/^MemTotal:/{print $2}' /proc/meminfo)
    mem_avail=$(awk '/^MemAvailable:/{print $2}' /proc/meminfo)
    mem_used_pct=$(( (mem_total - mem_avail) * 100 / mem_total ))

    now=$(date +%s)

    if (( mem_used_pct >= CRIT_THRESHOLD )); then
        if (( now - last_crit >= COOLDOWN )); then
            notify "critical" "RAM critical: ${mem_used_pct}%" \
                "Memory is almost maxed out. Close something now or the you are cooked dawg"
            last_crit=$now
        fi
    elif (( mem_used_pct >= WARN_THRESHOLD )); then
        if (( now - last_warn >= COOLDOWN )); then
            notify "normal" "RAM getting high: ${mem_used_pct}%" \
                "Consider closing a few apps before it climbs and you lose shit."
            last_warn=$now
        fi
    fi

    sleep "$CHECK_INTERVAL"
done
