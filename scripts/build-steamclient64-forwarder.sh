#!/bin/sh
set -eu

if [ "$#" -ne 1 ]; then
    echo "usage: $0 /path/to/bridge-root/x86_64-windows/steamclient64.dll" >&2
    exit 2
fi

repo_root=$(CDPATH= cd -- "$(dirname -- "$0")/.." && pwd)
compiler=${X86_64_W64_MINGW32_GCC:-x86_64-w64-mingw32-gcc}
output=$1

command -v "$compiler" >/dev/null 2>&1 || {
    echo "missing MinGW compiler: $compiler" >&2
    exit 2
}
mkdir -p "$(dirname -- "$output")"
"$compiler" -shared -O2 -Wall -Wextra -Werror \
    -o "$output" "$repo_root/runtime/steamclient64-forwarder.c"
echo "built $output"
