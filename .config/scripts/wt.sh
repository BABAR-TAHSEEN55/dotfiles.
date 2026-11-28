#!/usr/bin/env bash
# wt.sh — fzf popups for workmux: create / switch / remove worktrees.
# Modeled on denesbeck/tmux-worktree, but every action goes through workmux,
# so your .workmux.yaml (layouts, agents, hooks, file ops) still applies.
#
# Usage:  wt.sh create|switch|merge|remove [start-dir]
# Env:    WT_WINDOW_PREFIX  workmux window_prefix (default "wm-"), used for the ● marker
#         WT_MODE           "window" or "session" to force workmux --mode; empty = your config

set -o pipefail   # no -u: empty arrays are fatal under -u on macOS bash 3.2
export PATH="$HOME/.cargo/bin:$HOME/.local/bin:/opt/homebrew/bin:/usr/local/bin:$PATH"

PREFIX="${WT_WINDOW_PREFIX:-wm-}"
MODE="${WT_MODE:-}"

# Colors follow a Catppuccin-ish palette; the border matches your cyan pane border.
FZF_STYLE=(
  --reverse --border=rounded --height=100% --info=inline-right
  --pointer='▶' --marker='✓' --ansi
  --color='bg+:#313244,fg+:#cdd6f4,hl:#f38ba8,hl+:#f38ba8,pointer:#00ffff,prompt:#00ffff,border:#585b70,header:#a6adc8,marker:#a6e3a1,info:#6c7086'
)

msg()   { printf '%s\n' "$*" >&2; sleep 1.2; }
pause() { read -rsn1 -p $'\npress any key…' _; }

# worktrees → "name<TAB>branch<TAB>path" for every worktree except the main checkout.
# name is the directory basename, which is what `workmux open/remove` expect.
worktrees() {
  git worktree list --porcelain | awk -v RS= -F'\n' '
    NR > 1 {
      path = ""; br = "(detached)"
      for (i = 1; i <= NF; i++) {
        if ($i ~ /^worktree /)    path = substr($i, 10)
        else if ($i ~ /^branch /) { br = substr($i, 8); sub("refs/heads/", "", br) }
      }
      n = split(path, a, "/")
      print a[n] "\t" br "\t" path
    }'
}

# True if a tmux window or session for this worktree is open.
# Window names can carry an agent-status icon and a -2 suffix, so match loosely.
is_open() {
  local target="${PREFIX}$1" line
  while IFS= read -r line; do
    [[ "$line" == *"$target" || "$line" == *"$target"-[0-9]* ]] && return 0
  done <<<"$TMUX_NAMES"
  return 1
}

is_dirty() { [ -n "$(git -C "$1" status --porcelain 2>/dev/null | head -n1)" ]; }

# Rows for fzf: name<TAB>path<TAB>branch<TAB>display
rows() {
  local name br path d w
  while IFS=$'\t' read -r name br path; do
    d=" "; w=" "
    is_dirty "$path" && d="*"
    is_open "$name" && w="●"
    printf '%s\t%s\t%s\t%s %s %s  \033[90m%s\033[0m\n' "$name" "$path" "$br" "$d" "$w" "$name" "$br"
  done < <(worktrees)
}

pick_worktrees() { # $1=prompt  $2=header  $3..=extra fzf args
  local prompt="$1" header="$2"; shift 2
  local list; list="$(rows)"
  [ -z "$list" ] && { msg "no worktrees yet — create one first"; return 1; }
  printf '%s\n' "$list" | fzf "${FZF_STYLE[@]}" "$@" \
    --delimiter=$'\t' --with-nth=4 --prompt="$prompt ❯ " \
    --header="$header" --header-first \
    --preview='git -C {2} status -sb; echo; git -C {2} log --oneline --color=always -15' \
    --preview-window='right,50%,wrap,<90(down,45%,wrap)' \
    | cut -f1
}

confirm() { # $1=question → 0 if yes
  local ans
  ans="$(printf 'no\nyes\n' | fzf "${FZF_STYLE[@]}" --height=10 --prompt="$1 ❯ " --header='enter to choose · esc cancels')"
  [ "$ans" = "yes" ]
}

MODE_ARGS=()
[ -n "$MODE" ] && MODE_ARGS=(--mode "$MODE")

# ── create ───────────────────────────────────────────────────────────────────
do_create() {
  local current base name
  current="$(git branch --show-current 2>/dev/null)"

  base="$( { [ -n "$current" ] && echo "$current"
             git for-each-ref --format='%(refname:short)' refs/heads refs/remotes \
               | grep -v '/HEAD$' | grep -vxF "$current"; } \
    | fzf "${FZF_STYLE[@]}" --prompt='base branch ❯ ' \
        --header='pick the branch to start from · esc cancels' --header-first \
        --preview='git log --oneline --color=always -20 {}' --preview-window='right,50%,<90(down,45%)' )" || return 0
  [ -z "$base" ] && return 0

  printf '\n  base: \033[36m%s\033[0m\n' "$base"
  read -rp '  new branch name: ' name || return 0
  [ -z "$name" ] && return 0
  git check-ref-format --branch "$name" >/dev/null 2>&1 || { msg "invalid branch name: $name"; return 1; }

  # -o: if the branch already has a worktree, open it instead of failing.
  if ! workmux add "$name" --base "$base" -o "${MODE_ARGS[@]}"; then
    pause
    return 1
  fi
}

# ── switch ───────────────────────────────────────────────────────────────────
do_switch() {
  local name
  name="$(pick_worktrees worktree '* dirty · ● open in tmux · enter opens/focuses · esc cancels')" || return 0
  [ -z "$name" ] && return 0
  workmux open "$name" "${MODE_ARGS[@]}" || pause
}

# ── remove ───────────────────────────────────────────────────────────────────
do_remove() {
  local picked name path br
  picked="$(pick_worktrees remove 'tab = multi-select · * dirty · enter confirms next · esc cancels' --multi)" || return 0
  [ -z "$picked" ] && return 0

  local -a clean=() dirty=()
  while IFS= read -r name; do
    path="$(worktrees | awk -F'\t' -v n="$name" '$1 == n { print $3; exit }')"
    if [ -n "$path" ] && is_dirty "$path"; then dirty+=("$name"); else clean+=("$name"); fi
  done <<<"$picked"

  local how keep=()
  how="$(printf '%s\n' \
      'remove worktree + branch' \
      'remove worktree, keep branch' \
      'cancel' \
    | fzf "${FZF_STYLE[@]}" --height=12 --prompt='remove ❯ ' \
        --header="$(printf '%s\n' "${clean[@]}" "${dirty[@]/%/ (dirty)}" | sed '/^$/d' | paste -sd' ' -)" --header-first)" || return 0
  case "$how" in 'remove worktree + branch') keep=() ;; 'remove worktree, keep branch') keep=(-k) ;; *) return 0 ;; esac

  local failed=0
  if [ "${#clean[@]}" -gt 0 ]; then
    # No -f: workmux still asks before dropping an unmerged branch.
    workmux remove "${keep[@]}" "${clean[@]}" || failed=1
  fi
  if [ "${#dirty[@]}" -gt 0 ]; then
    if confirm "FORCE remove ${#dirty[@]} dirty worktree(s) and lose uncommitted changes? (${dirty[*]})"; then
      workmux remove -f "${keep[@]}" "${dirty[@]}" || failed=1
    else
      echo "skipped dirty: ${dirty[*]}"
      failed=1
    fi
  fi
  [ "$failed" -ne 0 ] && pause
  return 0
}

# ── merge ────────────────────────────────────────────────────────────────────
do_merge() {
  local name path
  name="$(pick_worktrees merge '* dirty · pick the worktree to merge into main · esc cancels')" || return 0
  [ -z "$name" ] && return 0

  path="$(worktrees | awk -F'\t' -v n="$name" '$1 == n { print $3; exit }')"
  local hdr="merge: $name"
  [ -n "$path" ] && is_dirty "$path" && hdr="$hdr  (has uncommitted changes!)"

  local how flags=()
  how="$(printf '%s\n' \
      'merge commit, then clean up' \
      'squash into one commit, then clean up' \
      'rebase first (linear history), then clean up' \
      'merge commit, keep worktree + branch' \
      'cancel' \
    | fzf "${FZF_STYLE[@]}" --height=12 --prompt='merge ❯ ' --header="$hdr" --header-first)" || return 0
  case "$how" in
    'merge commit, then clean up')                 flags=() ;;
    'squash into one commit, then clean up')       flags=(--squash) ;;
    'rebase first (linear history), then clean up') flags=(--rebase) ;;
    'merge commit, keep worktree + branch')        flags=(-k) ;;
    *) return 0 ;;
  esac

  # --squash opens $EDITOR for the message; that works inside the popup.
  workmux merge "$name" "${flags[@]}" || pause
}

main() {
  local action="${1:-}" dir="${2:-$PWD}"
  local c
  for c in git fzf workmux tmux; do
    command -v "$c" >/dev/null 2>&1 || { echo "wt.sh: '$c' not found in PATH"; pause; exit 1; }
  done
  cd "$dir" 2>/dev/null || { echo "wt.sh: cannot cd to $dir"; pause; exit 1; }
  git rev-parse --git-dir >/dev/null 2>&1 || { msg "not inside a git repository"; exit 1; }

  # Run workmux from the main checkout so commands work wherever the popup opened.
  local main_wt
  main_wt="$(git worktree list --porcelain | awk '/^worktree /{ print substr($0, 10); exit }')"
  [ -n "$main_wt" ] && cd "$main_wt"

  TMUX_NAMES="$( { tmux list-windows -a -F '#{window_name}'; tmux list-sessions -F '#{session_name}'; } 2>/dev/null )"

  case "$action" in
    create) do_create ;;
    switch) do_switch ;;
    merge)  do_merge ;;
    remove) do_remove ;;
    *) echo "usage: wt.sh create|switch|merge|remove [dir]"; pause; exit 2 ;;
  esac
}

if [[ "${BASH_SOURCE[0]}" == "$0" ]]; then main "$@"; fi
