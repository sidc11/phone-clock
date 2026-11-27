#!/usr/bin/env bash
# Take a screenshot of what the phone shows right now.
#   tools/screenshot.sh [out.png]
set -euo pipefail

PHONE="${PHONE:-user@172.16.42.1}"
OUT="${1:-phone-screen.png}"
ssh "$PHONE" "sudo pkill -USR1 -x phone-clock && sleep 1 && sudo cat /tmp/phone-clock.png" > "$OUT"
echo "saved $OUT"
