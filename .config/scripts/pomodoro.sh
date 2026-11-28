#!/usr/bin/env zsh
typeset -A pomo_options
pomo_options=()
pomo_options[work]=45
pomo_options[break]=10
pomo_options["long break"]=20
pomo_options[custom]=0

PIPER_MODEL="$HOME/.local/share/piper-voices/en_US-lessac-medium.onnx"

say_done () {
  echo "$1" | piper --model "$PIPER_MODEL" --output-raw 2>/dev/null \
    | aplay -r 22050 -f S16_LE -t raw - 2>/dev/null
}

val="$1"
if [[ -z "$val" ]]; then
  val=$(print -l -- "${(k)pomo_options[@]}" | gum choose --header "Pick a session")
  [[ -z "$val" ]] && exit 1
fi

if (( ! ${+pomo_options[$val]} )); then
  gum style --foreground 1 "Unknown session: $val"
  exit 1
fi

mins="${pomo_options[$val]}"
if [[ "$val" == "custom" ]]; then
  mins=$(gum input --placeholder "Minutes?" --value "25")
  [[ -z "$mins" ]] && exit 1
fi

# --- Task selection (skip for breaks) ---



task_id=""
task_name=""

if [[ "$val" != "break" && "$val" != "long break" ]]; then
  if tasks_json="$(td today --json --all 2>/dev/null)"; then

    # Validate JSON
    if printf '%s' "$tasks_json" | jq empty >/dev/null 2>&1; then

      # Read id<TAB>content in one pass
      rows=("${(@f)$(
        printf '%s' "$tasks_json" |
          jq -r '.results[] | "\(.id)\t\(.content)"'
      )}")

      if (( ${#rows[@]} > 0 )); then
        names=()

        for row in "${rows[@]}"; do
          names+=("${row#*$'\t'}")
        done

        selection=$(
          printf '%s\n' "${names[@]}" |
          gum choose --header "Which task are you working on?"
        )

        if [[ -n "$selection" ]]; then
          task_name="$selection"

          for row in "${rows[@]}"; do
            id="${row%%$'\t'*}"
            name="${row#*$'\t'}"

            if [[ "$name" == "$selection" ]]; then
              task_id="$id"
              break
            fi
          done
        fi
      fi

    else
      gum style --foreground 1 "Todoist returned invalid JSON."
      exit 1
    fi
  else
    gum style --foreground 1 "Failed to fetch tasks."
  fi
fi
timer "${mins}m"
rc=$?

if (( rc != 0 )); then
  gum style --foreground 1 --bold "✘ $val session interrupted"
  notify-send "Pomodoro interrupted ⚠️" "$val session cut short" -u critical
  say_done "Interrupted. You lazy shit. Get back to Work."
  if [[ -n "$task_id" ]]; then
    td comment add "$task_id" --content "Pomodoro interrupted (planned ${mins}m ${val})" --quiet 2>/dev/null
  fi
  exit 1
fi

if [[ -n "$task_name" ]]; then
  say_done "$task_name session done"
else
  say_done "$val session done"
fi
notify-send "Pomodoro done ✅" "$val session complete" -u normal
gum style --foreground 46 "✔ $val session complete"

if [[ -n "$task_id" ]]; then
  td comment add "$task_id" --content "Pomodoro: ${mins}m ${val} session completed" --quiet 2>/dev/null

  if gum confirm "Did you finish \"$task_name\"?"; then
    td task complete "$task_id" --quiet 2>/dev/null
    gum style --foreground 46 "✔ Marked \"$task_name\" as done"
  fi
fi
