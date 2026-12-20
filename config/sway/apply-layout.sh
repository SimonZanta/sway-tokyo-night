#!/bin/sh
# Apply the monitor/workspace layout from layout.json:
#   - assign each defined workspace to the matching active output
#     (outputs and workspaces are counted left to right; definitions beyond
#      the outputs that are actually connected are ignored)
#   - regenerate Waybar's workspace icons (sway-workspaces.json) and reload it
#   - start the configured apps, if installed, and move their windows to the
#     right workspace
#
# Usage:
#   apply-layout.sh                # update on the fly: new/empty workspaces get
#                                  # their apps launched, existing ones are kept
#   apply-layout.sh --all          # startup: launch every configured app
#   apply-layout.sh --no-launch    # only reassign workspaces and update icons
#   apply-layout.sh --wait         # wait for Sway outputs (used at login)
#
# Environment overrides: SWAY_LAYOUT, SWAY_ICONS, SWAY_ICONS_LOCAL,
# WAYBAR_WORKSPACES_JSON.

set -u

layout=${SWAY_LAYOUT:-$HOME/.config/sway/layout.json}
icons=${SWAY_ICONS:-$HOME/.config/sway/icons.json}
icons_local=${SWAY_ICONS_LOCAL:-$HOME/.config/sway/icons.local.json}
waybar_file=${WAYBAR_WORKSPACES_JSON:-$HOME/.config/waybar/sway-workspaces.json}

launch=missing
wait=0

for arg in "$@"; do
    case $arg in
        --all) launch=all ;;
        --no-launch) launch=none ;;
        --wait) wait=1 ;;
        -h|--help)
            sed -n '2,20p' "$0" | sed 's/^# \{0,1\}//'
            exit 0
            ;;
        *)
            echo "Usage: $0 [--all|--no-launch] [--wait]" >&2
            exit 2
            ;;
    esac
done

if [ ! -r "$layout" ]; then
    echo "Layout file not found: $layout" >&2
    exit 1
fi

if ! jq -e '.monitors | type == "array"' "$layout" >/dev/null 2>&1; then
    echo "Invalid layout file: $layout (expected an object with a \"monitors\" array)" >&2
    exit 1
fi

if ! command -v swaymsg >/dev/null 2>&1 || ! command -v jq >/dev/null 2>&1; then
    echo "apply-layout.sh needs swaymsg and jq" >&2
    exit 1
fi

tmp=$(mktemp -d "${TMPDIR:-/tmp}/sway-layout.XXXXXX") || exit 1
trap 'rm -rf "$tmp"' EXIT INT TERM
tab=$(printf '\t')

# Merge built-in icons with the optional user file.
if [ -r "$icons" ]; then
    cp "$icons" "$tmp/icons-base.json"
else
    printf '{}\n' > "$tmp/icons-base.json"
fi
if [ -r "$icons_local" ]; then
    cp "$icons_local" "$tmp/icons-local.json"
else
    printf '{}\n' > "$tmp/icons-local.json"
fi
if ! jq -s '.[0] * .[1]' "$tmp/icons-base.json" "$tmp/icons-local.json" > "$tmp/icons.json" 2>/dev/null; then
    echo "Invalid icons file: $icons or $icons_local (expected JSON objects)" >&2
    exit 1
fi

get_outputs() {
    swaymsg -t get_outputs 2>/dev/null |
        jq -r 'map(select(.active)) | sort_by([.rect.x, .rect.y]) | .[].name' 2>/dev/null
}

# Wait for Sway to finish setting up outputs at login.
outputs=
if [ "$wait" = 1 ]; then
    i=0
    while [ "$i" -lt 50 ]; do
        outputs=$(get_outputs)
        [ -n "$outputs" ] && break
        sleep 0.1
        i=$((i + 1))
    done
else
    outputs=$(get_outputs)
fi

if [ -z "$outputs" ]; then
    echo "No active outputs found" >&2
    exit 1
fi

present=$(printf '%s\n' "$outputs" | wc -l | tr -d ' ')
monitor_defs=$(jq '.monitors | length' "$layout")

# Assign the defined workspaces to the active outputs, left to right.
m=0
for out in $outputs; do
    m=$((m + 1))
    [ "$m" -le "$monitor_defs" ] || break
    count=$(jq -r --argjson idx "$((m - 1))" '(.monitors[$idx].workspaces // []) | length' "$layout")
    s=1
    while [ "$s" -le "$count" ]; do
        swaymsg "workspace $((m * 100 + s)):$s output $out" >/dev/null 2>&1
        s=$((s + 1))
    done
done

# Generate Waybar's workspace module. Icons are looked up by name in
# icons.json/icons.local.json; anything else is used as a literal glyph.
mkdir -p "$(dirname "$waybar_file")"
if ! jq -n --argjson n "$present" \
        --slurpfile layout "$layout" --slurpfile icons "$tmp/icons.json" '
    def ws_icon($ws; $s; $icons):
        (($ws[$s - 1].icon // "") | tostring) as $ic
        | if $ic == "" then ($s | tostring)
          elif ($icons | has($ic)) then $icons[$ic]
          else $ic end;
    {
      "sway/workspaces": {
        "disable-scroll": true,
        "all-outputs": false,
        "format": "{icon}",
        "sort-by-number": true,
        "format-icons": (
          (reduce range(0; $n) as $i ({};
            ($i + 1) as $p
            | (($layout[0].monitors[$i].workspaces // [])) as $ws
            | ($ws | length) as $base
            | reduce range(1; ([$base, 10] | max) + 1) as $s (.;
                . + {
                  ("\($p * 100 + $s):\($s)"):
                    (if $s <= $base then ws_icon($ws; $s; $icons[0])
                     else ($s | tostring) end)
                }
              )
          )) + { "default": "•" }
        )
      }
    }
' > "$waybar_file.tmp.$$"; then
    rm -f "$waybar_file.tmp.$$"
    echo "Failed to generate $waybar_file" >&2
    exit 1
fi
mv "$waybar_file.tmp.$$" "$waybar_file"

# Ask a running Waybar to reload the new workspace icons.
pkill -USR2 -x waybar 2>/dev/null || true

if [ "$launch" = none ]; then
    echo "Layout applied: $present monitor(s), icons -> $waybar_file"
    exit 0
fi

# Resolve an app alias or command to the command to run, or fail if the
# program is not installed.
resolve_app() {
    app=$1
    cmd=
    case $app in
        terminal)
            cmd=foot
            ;;
        browser)
            for b in google-chrome-stable google-chrome chromium chromium-browser brave-browser firefox firefox-esr; do
                if command -v "$b" >/dev/null 2>&1; then cmd=$b; break; fi
            done
            ;;
        chrome)
            for b in google-chrome-stable google-chrome chromium chromium-browser; do
                if command -v "$b" >/dev/null 2>&1; then cmd=$b; break; fi
            done
            ;;
        chromium)
            for b in chromium chromium-browser google-chrome-stable google-chrome; do
                if command -v "$b" >/dev/null 2>&1; then cmd=$b; break; fi
            done
            ;;
        firefox)
            for b in firefox firefox-esr; do
                if command -v "$b" >/dev/null 2>&1; then cmd=$b; break; fi
            done
            ;;
        brave)
            for b in brave-browser brave; do
                if command -v "$b" >/dev/null 2>&1; then cmd=$b; break; fi
            done
            ;;
        spotify)
            if command -v spotify >/dev/null 2>&1; then
                cmd=spotify
            elif [ -x /snap/bin/spotify ]; then
                cmd=/snap/bin/spotify
            fi
            ;;
        dbeaver)
            if command -v dbeaver >/dev/null 2>&1; then cmd=dbeaver; fi
            ;;
        *)
            cmd=$app
            ;;
    esac
    [ -n "$cmd" ] || return 1
    exe=${cmd%% *}
    case $exe in
        /*) [ -x "$exe" ] || return 1 ;;
        *) command -v "$exe" >/dev/null 2>&1 || return 1 ;;
    esac
    printf '%s\n' "$cmd"
}

: > "$tmp/launch.tsv"
: > "$tmp/map.jsonl"

# Build the launch list (workspace <TAB> command) and the window placement
# map (workspace + app_id/class tokens) for apps installed on this machine.
jq -r --argjson n "$present" '
    .monitors[0:$n] | to_entries[] | .key as $mi
    | (.value.workspaces // []) | to_entries[] | .key as $wi
    | (.value.apps // [])[] | select(type == "string")
    | "\(($mi + 1) * 100 + ($wi + 1)):\($wi + 1)\t\(.)"
' "$layout" | while IFS="$tab" read -r ws app; do
    [ -n "$ws" ] && [ -n "$app" ] || continue
    cmd=$(resolve_app "$app") || continue
    printf '%s\t%s\n' "$ws" "$cmd" >> "$tmp/launch.tsv"

    first=${cmd%% *}
    base=$(basename "$first" | tr 'A-Z' 'a-z')
    case $base in
        foot)
            matches='["foot"]'
            ;;
        google-chrome-stable|google-chrome|chromium|chromium-browser)
            matches='["google-chrome","google-chrome-stable","chromium","chromium-browser","chrome"]'
            ;;
        brave-browser|brave)
            matches='["brave-browser","brave"]'
            ;;
        firefox|firefox-esr)
            matches='["firefox","firefox-esr","navigator","org.mozilla.firefox"]'
            ;;
        *)
            matches=$(jq -cn --arg b "$base" '[$b]')
            ;;
    esac
    jq -cn --arg ws "$ws" --argjson m "$matches" '{ws: $ws, matches: $m}' >> "$tmp/map.jsonl"
done

if [ ! -s "$tmp/launch.tsv" ]; then
    echo "Layout applied: $present monitor(s), no configured apps installed"
    exit 0
fi

# Decide which apps to start.
: > "$tmp/launch-now.tsv"
if [ "$launch" = all ]; then
    cp "$tmp/launch.tsv" "$tmp/launch-now.tsv"
else
    # On-the-fly update: keep workspaces that already have windows as they
    # are; launch the apps for new or still-empty workspaces.
    swaymsg -t get_tree 2>/dev/null |
        jq -r '.. | objects | select(.type? == "workspace")
               | select((((.nodes // []) | length) +
                         ((.floating_nodes // []) | length)) > 0)
               | .name' > "$tmp/nonempty" 2>/dev/null || : > "$tmp/nonempty"
    while IFS="$tab" read -r ws cmd; do
        [ -n "$ws" ] || continue
        if ! grep -Fxq -- "$ws" "$tmp/nonempty"; then
            printf '%s\t%s\n' "$ws" "$cmd" >> "$tmp/launch-now.tsv"
        fi
    done < "$tmp/launch.tsv"
fi

if [ ! -s "$tmp/launch-now.tsv" ]; then
    echo "Layout applied: $present monitor(s), all configured workspaces already have windows"
    exit 0
fi

map_json=$(jq -s '.' "$tmp/map.jsonl")

# Move windows of the apps we are about to launch to their workspaces. The
# list of pending app entries lives inside jq, so two windows of the same app
# (e.g. two terminals) are placed on the right workspaces in launch order.
(
    timeout 120 swaymsg -t subscribe -m '["window"]' |
    jq -n --unbuffered -r --argjson map "$map_json" '
        foreach inputs as $e (
            {entries: $map, moved: [], out: ""};
            . as $st
            | ($e.container.id // null) as $id
            | ((($e.container.app_id // "") + " " +
                ($e.container.window_properties.class // ""))
               | ascii_downcase | split("[^a-z0-9]+"; "")
               | map(select(length > 0))) as $tokens
            | if $id != null and ($st.moved | index($id)) == null
                 and ($tokens | length) > 0
              then
                ([ $st.entries | to_entries[]
                   | select(.value as $en
                            | any($tokens[]; . as $t
                                | ($en.matches | index($t)) != null))
                   | .key ] | first) as $idx
                | if $idx != null then
                    {
                      entries: ($st.entries | to_entries
                                 | map(select(.key != $idx)) | map(.value)),
                      moved: ($st.moved + [$id]),
                      out: "[con_id=\($id)] move container to workspace \($st.entries[$idx].ws)"
                    }
                  else .out = "" end
              else .out = "" end;
            .out
        )
    ' |
    while IFS= read -r cmd; do
        [ -n "$cmd" ] && swaymsg "$cmd" >/dev/null 2>&1
    done
) >/dev/null 2>&1 &

# Give the subscriber a moment to connect before apps can open windows.
sleep 0.3

launched=0
while IFS="$tab" read -r ws cmd; do
    [ -n "$cmd" ] || continue
    sh -c "$cmd" >/dev/null 2>&1 &
    launched=$((launched + 1))
done < "$tmp/launch-now.tsv"

echo "Layout applied: $present monitor(s), $launched app(s) launched, icons -> $waybar_file"
