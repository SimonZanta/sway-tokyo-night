#!/bin/sh
# Switch to / move a window to workspace slot <n> on the focused monitor.
# Workspaces are named <p*100+s>:<s>, where p is the active output index from
# left to right (1, 2, ...) and s is the slot on that output (1, 2, ...).

layout=${SWAY_LAYOUT:-$HOME/.config/sway/layout.json}

n=${1:-1}
action=${2:-}

out=$(swaymsg -t get_outputs 2>/dev/null |
    jq -r 'map(select(.active)) | sort_by([.rect.x, .rect.y]) |
           map(select(.focused)) | .[0].name // empty' 2>/dev/null)
if [ -z "$out" ]; then
    out=$(swaymsg -t get_workspaces 2>/dev/null |
        jq -r 'map(select(.focused)) | .[0].output // empty' 2>/dev/null)
fi
[ -n "$out" ] || exit 0

p=$(swaymsg -t get_outputs 2>/dev/null |
    jq -r --arg out "$out" 'map(select(.active)) |
           sort_by([.rect.x, .rect.y]) | map(.name) | index($out) + 1' 2>/dev/null)
case $p in
    ''|null|*[!0-9]*) exit 0 ;;
esac

if [ "$n" = new ]; then
    base=$(jq -r --argjson p "$p" \
        '(.monitors[$p - 1].workspaces // []) | length' "$layout" 2>/dev/null)
    case $base in
        ''|null|*[!0-9]*) base=0 ;;
    esac
    max=$(swaymsg -t get_workspaces 2>/dev/null |
        jq -r --arg out "$out" '
            [ .[] | select(.output == $out) | .name |
              capture(":(?<s>[0-9]+)$")? | .s | tonumber ] | max // 0' 2>/dev/null)
    case $max in
        ''|null|*[!0-9]*) max=0 ;;
    esac
    [ "$max" -lt "$base" ] && max=$base
    n=$((max + 1))
fi

case $n in
    ''|*[!0-9]*) exit 0 ;;
esac

target="$((p * 100 + n)):$n"
if [ "$action" = move ]; then
    swaymsg "move container to workspace $target" >/dev/null 2>&1
else
    swaymsg "workspace $target" >/dev/null 2>&1
fi
