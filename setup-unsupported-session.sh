#!/bin/sh
# Register a GDM session that runs sway with --unsupported-gpu, so the
# external GPU (which may use an unsupported driver, e.g. proprietary or
# DisplayLink) can be used. Also useful on desktops whose only GPU is
# external. This is experimental; see the README for the caveats.
#
# Usage: ./setup-unsupported-session.sh
#
# Sway's output is appended to logs/error.log in the project root.

set -u

project_dir=$(CDPATH= cd -- "$(dirname -- "$0")" && pwd -P)
log_file=${SWAY_LOG:-$project_dir/logs/error.log}
log_dir=$(dirname -- "$log_file")
sessions_dir=${WAYLAND_SESSIONS_DIR:-/usr/share/wayland-sessions}
session_file="$sessions_dir/sway-unsupported.desktop"

mkdir -p -- "$log_dir" || {
    echo "Failed to create log directory: $log_dir" >&2
    exit 1
}

# GDM wraps the Exec command in double quotes, so the command inside the
# single-quoted /bin/sh -c string cannot itself contain shell-quoted paths.
case $log_file in
    *[!A-Za-z0-9_./:@%+=,-]*)
        echo "Path contains characters unsupported in the GDM session entry: $log_file" >&2
        exit 1
        ;;
esac

found=
for c in /dev/dri/by-path/pci-*-card; do
    [ -e "$c" ] || continue
    case $c in
        *platform*) continue ;;
    esac
    drm=$(basename "$(readlink -f "$c")")
    drv=$(basename "$(readlink -f "/sys/class/drm/$drm/device/driver" 2>/dev/null)")
    case $drv in
        nvidia|nvidia-drm|evdi)
            echo "Unsupported GPU: $c ($drv)"
            found=1
            ;;
    esac
done

if [ -z "$found" ]; then
    echo "No GPU with a known unsupported driver found." >&2
    echo "The session will still be registered; it can still be used on a" >&2
    echo "desktop whose only GPU is the external one, or when Sway needs the" >&2
    echo "external GPU for outputs." >&2
fi

echo "This session is unsupported by sway. Use it when Sway needs the external"
echo "GPU (for example a monitor wired to it), or on a desktop whose only GPU"
echo "is the external one."

sudo=
if ! mkdir -p "$sessions_dir" 2>/dev/null; then
    sudo=sudo
    $sudo mkdir -p "$sessions_dir"
fi
if [ ! -w "$sessions_dir" ]; then
    sudo=sudo
fi

if ! $sudo tee "$session_file" >/dev/null <<EOF
[Desktop Entry]
Name=Sway (unsupported GPU)
Comment=Sway with --unsupported-gpu for unsupported GPU drivers
Exec=/bin/sh -c 'exec sway --unsupported-gpu >>$log_file 2>&1'
Type=Application
DesktopNames=sway;wlroots
EOF
then
    echo "Failed to write $session_file" >&2
    exit 1
fi

echo "Wrote $session_file"
echo "Log out and choose \"Sway (unsupported GPU)\" at the login screen."
