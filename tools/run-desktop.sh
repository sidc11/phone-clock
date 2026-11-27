#!/usr/bin/env bash
# Build and run the clock in a window on this PC for UI development.
# Hardware calls do nothing here; data goes to ./.devdata
#   tools/run-desktop.sh                     # interactive window
#   tools/run-desktop.sh --screenshots shots # render every screen to PNG
#
# Needs: Qt 6 (qt6-base qt6-declarative), cmake, ninja, a C++ compiler, Roboto font
#   sudo pacman -S qt6-base qt6-declarative cmake ninja ttf-roboto
set -euo pipefail

ROOT="$(cd "$(dirname "$0")/.." && pwd)"
cd "$ROOT"
cmake -S . -B build-desktop -G Ninja -DCMAKE_BUILD_TYPE=Debug >/dev/null
cmake --build build-desktop

export PHONE_CLOCK_DATA="$ROOT/.devdata"
mkdir -p "$PHONE_CLOCK_DATA"
if [[ " $* " == *" --screenshots "* ]]; then
    export QT_QPA_PLATFORM=offscreen QT_QUICK_BACKEND=software
    # absolute output path
    args=()
    while [[ $# -gt 0 ]]; do
        if [[ $1 == --screenshots ]]; then args+=("$1" "$(realpath -m "$2")"); shift 2; else args+=("$1"); shift; fi
    done
    exec build-desktop/phone-clock "${args[@]}"
fi
exec build-desktop/phone-clock "$@"
