#!/bin/sh
# Build and install Phone Clock on a postmarketOS device. Runs ON THE DEVICE as root:
#   sudo sh system/install.sh [source-dir]
set -eu

SRC="${1:-$(cd "$(dirname "$0")/.." && pwd)}"
BUILD=/var/cache/phone-clock-build
PREFIX=/opt/phone-clock

if [ "$(id -u)" -ne 0 ]; then
    echo "Run as root (sudo sh $0)" >&2
    exit 1
fi

# Runtime: Qt Quick, Mesa GPU drivers, fonts, ALSA tools.
# Build: compiler, CMake, Qt headers.
PKGS="qt6-qtbase qt6-qtdeclarative mesa-dri-gallium mesa-egl mesa-gbm font-roboto alsa-utils alsa-ucm-conf \
      g++ make cmake samurai qt6-qtbase-dev qt6-qtdeclarative-dev qt6-qtshadertools"
missing=""
for p in $PKGS; do
    apk info -e "$p" >/dev/null 2>&1 || missing="$missing $p"
done
if [ -n "$missing" ]; then
    echo "==> Installing packages:$missing (needs internet)"
    # shellcheck disable=SC2086
    apk add $missing
fi

echo "==> Building (the first build takes a few minutes)"
cmake -S "$SRC" -B "$BUILD" -G Ninja -DCMAKE_BUILD_TYPE=Release -DCMAKE_INSTALL_PREFIX="$PREFIX" -Wno-dev >/dev/null
cmake --build "$BUILD"
cmake --install "$BUILD" >/dev/null
mkdir -p /var/lib/phone-clock /etc/phone-clock
rm -rf "$PREFIX/phoneclock" "$PREFIX/share/phone-clock"   # left over from older versions

# Device profile: first devices/<compatible>.conf that matches this device.
if [ -r /proc/device-tree/compatible ]; then
    for c in $(tr '\0' ' ' < /proc/device-tree/compatible); do
        profile="$SRC/devices/$(echo "$c" | tr ',' '-').conf"
        if [ -f "$profile" ]; then
            echo "==> Device profile: $(basename "$profile")"
            install -m644 "$profile" /etc/phone-clock/device.conf
            break
        fi
    done
fi

echo "==> Installing the service"
if command -v systemctl >/dev/null 2>&1; then
    install -m644 "$SRC/system/phone-clock.service" /etc/systemd/system/phone-clock.service
    mkdir -p /etc/systemd/logind.conf.d
    install -m644 "$SRC/system/logind-power-key.conf" /etc/systemd/logind.conf.d/phone-clock.conf
    # The clock owns the screen; the text login on tty1 is not needed.
    # (Undo with: systemctl unmask getty@tty1)
    systemctl mask getty@tty1.service >/dev/null 2>&1 || true
    systemctl daemon-reload
    systemctl enable phone-clock.service >/dev/null
    systemctl restart phone-clock.service
    echo "==> Done. Logs: journalctl -u phone-clock -f"
else
    install -m755 "$SRC/system/phone-clock.openrc" /etc/init.d/phone-clock
    rc-update add phone-clock default >/dev/null
    rc-service phone-clock restart
    echo "==> Done. Logs: /var/log/phone-clock.log"
fi
