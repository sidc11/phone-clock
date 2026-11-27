#!/usr/bin/env bash
# Copy the source to the phone over USB, build it there and restart the clock.
#   tools/deploy.sh
#   PHONE=user@1.2.3.4 tools/deploy.sh
set -euo pipefail

PHONE="${PHONE:-user@172.16.42.1}"
ROOT="$(cd "$(dirname "$0")/.." && pwd)"

echo "==> Setting phone time from this PC"
ssh "$PHONE" "sudo date -s @$(date +%s) >/dev/null"

echo "==> Copying source to $PHONE"
tar -C "$ROOT" -czf - CMakeLists.txt src qml system devices |
    ssh "$PHONE" "rm -rf /tmp/phone-clock && mkdir -p /tmp/phone-clock && tar -C /tmp/phone-clock -xzf -"

echo "==> Building and installing on the phone"
ssh "$PHONE" "sudo sh /tmp/phone-clock/system/install.sh /tmp/phone-clock"
