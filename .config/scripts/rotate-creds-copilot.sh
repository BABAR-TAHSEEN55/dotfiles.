#!/usr/bin/bash

ACTIVE_FILE="$HOME/.config/github-copilot/apps.json"
APPS_DIR="$HOME/.config/github-copilot"

pick_account() {
    fd --max-depth 1 --glob 'apps.*.json' "$APPS_DIR" \
        | sed 's|.*/apps\.\(.*\)\.json|\1|' \
        | fzf --prompt="Copilot Account > " \
              --height=50% \
              --layout=reverse \
             --border \
              --exit-0 \
              # --preview "python3 -m json.tool $APPS_DIR/apps.{}.json 2>/dev/null | grep -A2 -E 'user|scopes'"
}

status() {
    if [ ! -f "$ACTIVE_FILE" ]; then
        echo "No active apps.json found"
        return
    fi
    for f in "$APPS_DIR"/apps.*.json; do
        name=$(basename "$f" | sed 's/apps\.\(.*\)\.json/\1/')
        if diff -q "$ACTIVE_FILE" "$f" &>/dev/null; then
            user=$(python3 -m json.tool "$ACTIVE_FILE" 2>/dev/null | grep '"user"' | awk -F'"' '{print $4}')
            echo "Active: $name ($user)"
            return
        fi
    done
    user=$(python3 -m json.tool "$ACTIVE_FILE" 2>/dev/null | grep '"user"' | awk -F'"' '{print $4}')
    echo "Active: unknown ($user)"
}

open_zed() {
    local dir="${1:-$PWD}"
    echo ""
    read -rp "Open Zed in $(basename "$dir")? [y/N] " answer
    case "$answer" in
        [yY])
            if pgrep -x zed &>/dev/null; then
                echo "↺ Restarting Zed..."
                pkill -x zed
                sleep 1
            fi
            echo "opening Zed in $dir"
            zed "$dir" &
            disown
            ;;
        *)
            echo "→ Skipping Zed"
            ;;
    esac
}

switch() {
    local account="${1:-$(pick_account)}"
    [[ -z "$account" ]] && echo "No account selected" && return

    local source_file="$APPS_DIR/apps.${account}.json"

    if [ ! -f "$source_file" ]; then
        echo "Error: $source_file not found."
        echo "Save your $account apps.json first:"
        echo "  cp $ACTIVE_FILE $source_file"
        exit 1
    fi

    if ! python3 -m json.tool "$source_file" &>/dev/null; then
        echo "Error: $source_file is not valid JSON, aborting."
        exit 1
    fi

    [ -f "$ACTIVE_FILE" ] && cp "$ACTIVE_FILE" "$ACTIVE_FILE.bak"
    cp "$source_file" "$ACTIVE_FILE"
    echo "✓ Switched to: $account"

    secret-tool clear service github-copilot 2>/dev/null
    secret-tool clear server api.github.com 2>/dev/null

    open_zed "$PWD"
}

case ${1:-} in
    status) status ;;
    *)      switch "$1" ;;
esac
