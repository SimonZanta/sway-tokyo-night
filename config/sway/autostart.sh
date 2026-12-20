#!/bin/sh
# Startup applications and workspace layout.
#
# The layout lives in ~/.config/sway/layout.json (monitors, workspaces, apps
# and icons). apply-layout.sh assigns the workspaces to the connected outputs,
# updates the Waybar icons and starts the configured apps that are installed.

exec ~/.config/sway/apply-layout.sh --all --wait "$@"
