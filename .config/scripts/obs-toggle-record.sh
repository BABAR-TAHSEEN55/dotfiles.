#!/usr/bin/env bash
HOST=localhost
PORT=4452
PASSWORD="ayaan12345"
OBS_CMD="$HOME/.cargo/bin/obs-cmd"
WEBSOCKET="obsws://$HOST:$PORT/$PASSWORD"

notify() {
  notify-send -a "OBS" -i obs \
    "$1" "$2"
}

if ! pgrep -x obs >/dev/null; then
  obs --minimize-to-tray --multi &
  for i in $(seq 1 30); do
    if "$OBS_CMD" -w "$WEBSOCKET" recording start 2>/dev/null; then
      notify "Recording started" "OBS launched and recording is now active."
      exit 0
    fi
    sleep 0.2
  done
  notify "Recording failed" "OBS started, but recording could not begin."
  exit 1
fi

STATUS=$("$OBS_CMD" -w "$WEBSOCKET" recording status 2>&1)

if echo "$STATUS" | grep -q "Active: true"; then
  if "$OBS_CMD" -w "$WEBSOCKET" recording stop; then
    notify "Recording stopped" "OBS recording has been stopped."
  else
    notify "Recording failed" "Could not stop OBS recording."
    exit 1
  fi
else
  if "$OBS_CMD" -w "$WEBSOCKET" recording start; then
    notify "Recording started" "OBS recording is now active."
  else
    notify "Recording failed" "Could not start OBS recording."
    exit 1
  fi
fi
