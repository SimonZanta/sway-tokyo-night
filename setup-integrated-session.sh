#!/bin/sh
# Register a GDM session that runs sway on a supported GPU (the integrated
# GPU on a laptop, or any supported GPU). Unsupported GPUs are left out of
# the compositor, but stay available to compute workloads.
#
# Usage: ./setup-integrated-session.sh
#
# Sway's output is appended to logs/error.log in the project root.

set -u

project_dir=$(CDPATH= cd -- "$(dirname -- "$0")" && pwd -P)
log_file=${SWAY_LOG:-$project_dir/logs/error.log}
log_dir=$(dirname -- "$log_file")
sessions_dir=${WAYLAND_SESSIONS_DIR:-/usr/share/wayland-sessions}
session_file="$sessions_dir/sway-integrated.desktop"
gpu_link=${SWAY_GPU_LINK:-/etc/sway/integrated-gpu}

mkdir -p -- "$log_dir" || {
    echo "Failed to create log directory: $log_dir" >&2
    exit 1
}

# GDM wraps the Exec command in double quotes, so the command inside the
# single-quoted /bin/sh -c string cannot itself contain shell-quoted paths.
for path in "$gpu_link" "$log_file"; do
    case $path in
        *[!A-Za-z0-9_./:@%+=,-]*)
            echo "Path contains characters unsupported in the GDM session entry: $path" >&2
            exit 1
            ;;
    esac
done

is_unsupported_driver() {
    case $1 in
        nvidia|nvidia-drm|evdi) return 0 ;;
        *) return 1 ;;
    esac
}

# Pick the primary supported GPU: prefer a boot VGA device, otherwise fall
# back to the first supported PCI card found.
gpu=
fallback=
for c in /dev/dri/by-path/pci-*-card; do
    [ -e "$c" ] || continue
    case $c in
        *platform*) continue ;;
    esac
    drm=$(basename "$(readlink -f "$c")")
    drv=$(basename "$(readlink -f "/sys/class/drm/$drm/device/driver" 2>/dev/null)")
    [ -n "$drv" ] || continue
    is_unsupported_driver "$drv" && continue
    boot=$(cat "/sys/class/drm/$drm/device/boot_vga" 2>/dev/null || echo 0)
    if [ "$boot" = 1 ]; then
        gpu=$c
        break
    fi
    [ -n "$fallback" ] || fallback=$c
done

[ -n "$gpu" ] || gpu=$fallback

if [ -z "$gpu" ]; then
    echo "Could not find a supported PCI GPU." >&2
    echo "If your only GPU is an external one with an unsupported driver," >&2
    echo "use ./setup-unsupported-session.sh instead." >&2
    exit 1
fi

echo "GPU selected for the integrated session: $gpu"

sudo=
if ! mkdir -p "$sessions_dir" 2>/dev/null; then
    sudo=sudo
    $sudo mkdir -p "$sessions_dir"
fi
if [ ! -w "$sessions_dir" ]; then
    sudo=sudo
fi

# WLR_DRM_DEVICES is a colon-separated list, so the by-path name (which
# contains colons) cannot be used directly. Point a colon-free symlink at it
# and hand that to wlroots instead.
link_dir=$(dirname "$gpu_link")
if ! mkdir -p "$link_dir" 2>/dev/null; then
    sudo=sudo
    $sudo mkdir -p "$link_dir"
fi
if [ ! -w "$link_dir" ]; then
    sudo=sudo
fi

if ! $sudo ln -sfn "$gpu" "$gpu_link"; then
    echo "Failed to create $gpu_link" >&2
    exit 1
fi
echo "GPU link: $gpu_link -> $gpu"

if ! $sudo tee "$session_file" >/dev/null <<EOF
[Desktop Entry]
Name=Sway (integrated GPU)
Comment=Sway on a supported GPU; unsupported GPUs stay available to compute
Exec=/bin/sh -c 'exec env WLR_DRM_DEVICES=$gpu_link sway >>$log_file 2>&1'
Type=Application
DesktopNames=sway;wlroots
EOF
then
    echo "Failed to write $session_file" >&2
    exit 1
fi

echo "Wrote $session_file"
echo "Log out and choose \"Sway (integrated GPU)\" at the login screen."
