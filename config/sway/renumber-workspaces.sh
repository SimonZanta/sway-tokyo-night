#!/bin/sh
# Renumber extra workspaces (slots above the ones defined in layout.json) so
# that each monitor's workspaces stay contiguous, e.g. 104:4, 105:5.

layout=${SWAY_LAYOUT:-$HOME/.config/sway/layout.json}

swaymsg -t subscribe -m '["workspace"]' | while read -r _; do
    bases=$(jq -c '[.monitors[]? | ((.workspaces // []) | length)]' "$layout" 2>/dev/null)
    [ -n "$bases" ] || bases='[]'
    swaymsg -t get_workspaces 2>/dev/null | jq -r --argjson bases "$bases" '
        map(select(.num > 0)
            | (.num / 100 | floor) as $p
            | (.num % 100) as $s
            | . + {p: $p, s: $s, base: ($bases[$p - 1] // 0)})
        | map(select(.p >= 1 and .s > .base))
        | group_by(.p)[]
        | sort_by(.s)
        | to_entries[]
        | (.value.p) as $p
        | (.value.base) as $b
        | ($b + .key + 1) as $ns
        | select(.value.s != $ns)
        | "rename workspace \(.value.name) to \($p * 100 + $ns):\($ns)"
    ' | while read -r cmd; do
        [ -n "$cmd" ] && swaymsg "$cmd" >/dev/null 2>&1
    done
done
