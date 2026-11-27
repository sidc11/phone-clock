#!/usr/bin/env bash
# Connect the phone to Wi-Fi (asks for the password on the phone side).
#   tools/wifi.sh "My Network Name"
set -euo pipefail

PHONE="${PHONE:-user@172.16.42.1}"
if [ $# -ne 1 ]; then
    echo "usage: $0 \"<wifi name>\"" >&2
    ssh "$PHONE" "nmcli -f SSID,SIGNAL,SECURITY device wifi list" || true
    exit 1
fi
ssh -t "$PHONE" "sudo nmcli --ask device wifi connect \"$1\" && nmcli -t -f NAME,DEVICE connection show --active"
