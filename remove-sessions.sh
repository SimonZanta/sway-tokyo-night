#!/bin/sh
# Remove the GDM session entries created by setup-integrated-session.sh and
# setup-unsupported-session.sh.
#
# Usage:
#   ./remove-sessions.sh              # remove both
#   ./remove-sessions.sh integrated   # remove only the integrated one
#   ./remove-sessions.sh unsupported  # remove only the unsupported one

set -u

sessions_dir=${WAYLAND_SESSIONS_DIR:-/usr/share/wayland-sessions}
gpu_link=${SWAY_GPU_LINK:-/etc/sway/integrated-gpu}

case ${1:-all} in
    all)
        files="sway-integrated.desktop sway-unsupported.desktop"
        links="$gpu_link"
        ;;
    integrated)
        files="sway-integrated.desktop"
        links="$gpu_link"
        ;;
    unsupported)
        files="sway-unsupported.desktop"
        links=
        ;;
    *)
        echo "Usage: $0 [all|integrated|unsupported]" >&2
        exit 1
        ;;
esac

removed=

if [ -d "$sessions_dir" ]; then
    for f in $files; do
        path="$sessions_dir/$f"
        if [ -e "$path" ]; then
            sudo=
            if [ ! -w "$sessions_dir" ]; then
                sudo=sudo
            fi
            if ! $sudo rm -f "$path"; then
                echo "Failed to remove $path" >&2
                exit 1
            fi
            echo "Removed $path"
            removed=1
        fi
    done
fi

if [ -n "$links" ] && [ -L "$links" ]; then
    sudo=
    if [ ! -w "$(dirname "$links")" ]; then
        sudo=sudo
    fi
    if ! $sudo rm -f "$links"; then
        echo "Failed to remove $links" >&2
        exit 1
    fi
    echo "Removed $links"
    removed=1
fi

if [ -z "$removed" ]; then
    echo "Nothing to remove."
fi
