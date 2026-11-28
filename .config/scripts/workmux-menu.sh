#!/usr/bin/bash


set -uo pipefail
cd "${1:-$PWD}" || exit 1

# Shared look (tweak colors to match your theme)
FZF_STYLE=(
  --reverse --border=rounded --height=100% --pointer='▶' --marker='✓'
  --color='bg+:#313244,fg+:#cdd6f4,hl:#f38ba8,hl+:#f38ba8,pointer:#f5c2e7,prompt:#89b4fa,border:#585b70,header:#a6adc8'
)

# List non-main worktrees as "branch<TAB>path"
worktrees() {
  git worktree list --porcelain | awk '
    /^worktree /{n++; p=$2}
    /^branch /{ if (n>1) { b=$2; sub("refs/heads/","",b); print b "\t" p } }'
}

pick_worktree() {
  local list; list=$(worktrees)
  [ -z "$list" ] && { echo "No worktrees found" >&2; sleep 1; return 1; }
  echo "$list" | fzf "${FZF_STYLE[@]}" \
    --prompt='worktree ❯ ' --delimiter=$'\t' --with-nth=1 \
    --header="$1" \
    --preview='git -C {2} status -sb; echo; git -C {2} log --oneline --color=always -15' \
    --preview-window=right:55%:wrap \
  | cut -f1
}

confirm() {
  local ans
  ans=$(printf 'no\nyes\n' | fzf "${FZF_STYLE[@]}" --height=8 --prompt="$1 ❯ ")
  [ "$ans" = "yes" ]
}

action=$(printf '%s\n' \
  'add      create worktree + window' \
  'switch   jump to a worktree window' \
  'list     show worktrees + status' \
  'merge    merge a worktree and clean up' \
  'remove   delete a worktree without merging' \
  'init     create .workmux.yaml here' \
  | fzf "${FZF_STYLE[@]}" --prompt='workmux ❯ ' --header='enter to select · esc to cancel' \
  | awk '{print $1}')

case "$action" in
  add)
    read -rp 'branch name: ' name
    [ -n "$name" ] && workmux add "$name"
    ;;
  switch)
    name=$(pick_worktree 'switch to') || exit 0
    [ -n "$name" ] && tmux select-window -t "$name"
    ;;
  list)
    workmux list; echo; read -n1 -s -r -p 'press any key'
    ;;
  merge)
    name=$(pick_worktree 'merge into main') || exit 0
    [ -n "$name" ] && confirm "merge $name?" && workmux merge "$name"
    ;;
  remove)
    name=$(pick_worktree 'REMOVE (no merge)') || exit 0
    [ -n "$name" ] && confirm "remove $name?" && workmux remove "$name"
    ;;
  init)
    workmux init
    ;;
esac
