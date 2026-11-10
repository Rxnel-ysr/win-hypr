#!/usr/bin/env bash
# Win+P: Project menu (PC screen only / Duplicate / Extend / Second screen only).
set -euo pipefail

# pressing Win+P again closes the menu, like Windows
if pgrep -x fuzzel >/dev/null; then pkill -x fuzzel; exit 0; fi

state="${XDG_CONFIG_HOME:-$HOME/.config}/win11-hypr/projection"
mkdir -p "$(dirname "$state")"

mode="${1:-}"
if [ -z "$mode" ]; then
  sel="$(printf '%s\n' "PC screen only" "Duplicate" "Extend" "Second screen only" |
    fuzzel --dmenu --prompt "Project  " --lines 4 --width 28 \
           --anchor top-right --x-margin 12 --y-margin 12)" || exit 0
  case "$sel" in
    "PC screen only")     mode=pc ;;
    "Duplicate")          mode=duplicate ;;
    "Extend")             mode=extend ;;
    "Second screen only") mode=second ;;
    *) exit 0 ;;
  esac
fi

# Need a second display for anything but PC-only / Extend
if [ "$mode" = duplicate ] || [ "$mode" = second ]; then
  ext=0
  for d in /sys/class/drm/card*-*; do
    [ "$(cat "$d/status" 2>/dev/null)" = connected ] || continue
    case "$(basename "$d")" in *-eDP*|*-LVDS*|*-DSI*) ;; *) ext=$((ext + 1)) ;; esac
  done
  if [ "$ext" -eq 0 ]; then
    notify-send -a Display -i video-display-symbolic "Project" "Couldn't find another display" || true
    exit 0
  fi
fi

printf '%s\n' "$mode" > "$state"
hyprctl reload
