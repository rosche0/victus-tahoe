#!/bin/bash
set -euo pipefail

if [[ "$#" -ne 1 ]]; then
    printf '%s\n' 'Uso: bash macOS/Compila.sh percorso-eseguibile' >&2
    exit 2
fi
if ! /usr/bin/xcrun --find clang >/dev/null 2>&1; then
    printf '%s\n' 'La compilazione richiede Xcode o i Command Line Tools Apple.' >&2
    exit 2
fi

script_dir="$(cd "$(dirname "$0")" && pwd)"
exec /usr/bin/xcrun --sdk macosx clang -arch x86_64 -mmacosx-version-min=26.0 \
    -std=gnu11 -fobjc-arc -fblocks -Wall -Wextra -Werror=return-type \
    "$script_dir/ProvaTahoe.m" -o "$1" \
    -framework Foundation -framework IOKit -framework Metal -framework CoreGraphics \
    -framework CoreWLAN -framework IOBluetooth -framework AVFoundation \
    -framework VideoToolbox -framework CoreMedia -framework CoreVideo
