#!/bin/sh
# Startup applications, popup scaling and workspace layout.
#
# Popup sizes (fuzzel, mako) are scaled from the connected display size. The
# layout lives in ~/.config/sway/layout.json (monitors, workspaces, apps and
# icons). apply-layout.sh assigns the workspaces to the connected outputs,
# updates the Waybar icons and starts the configured apps that are installed.

~/.config/sway/apply-popup-scale.sh --wait || true
exec ~/.config/sway/apply-layout.sh --all --wait "$@"
