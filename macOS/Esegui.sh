#!/bin/bash
set -euo pipefail

if [[ "$(/usr/bin/uname -s)" != Darwin ]]; then
    printf '%s\n' 'Questa sonda si esegue da macOS.' >&2
    exit 2
fi
if [[ "$(/usr/bin/uname -m)" != x86_64 || "$(/usr/bin/sw_vers -productVersion)" != 26.* ]]; then
    printf '%s\n' 'Per questo progetto serve avviare macOS 26 Tahoe su Intel.' >&2
    exit 2
fi
script_dir="$(cd "$(dirname "$0")" && pwd)"
project_dir="$(dirname "$script_dir")"
build_dir="$(/usr/bin/mktemp -d -t victus-tahoe)"
cleanup() {
    /bin/rm -f "$build_dir/prova-tahoe"
    /bin/rmdir "$build_dir"
}
trap cleanup EXIT

/bin/bash "$script_dir/Compila.sh" "$build_dir/prova-tahoe"
"$build_dir/prova-tahoe" "$project_dir/profilo.json" "$project_dir/fixtures/video"
