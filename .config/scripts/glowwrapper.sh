#!/usr/bin/env bash

set -euo pipefail

FILE="${1:?Usage: $0 <markdown-file>}"

while true; do
    clear
    glow -p "$FILE"

    action=$(
        gum choose \
            --header="What would you like to do?" \
            "✏️ Edit" \
            "🔄 Reload" \
            "❌ Quit"
    )

    case "$action" in
        "✏️ Edit")
            nvim "$FILE"
            ;;
        "🔄 Reload")
            continue
            ;;
        "❌ Quit"|"")
            exit 0
            ;;
    esac
done
