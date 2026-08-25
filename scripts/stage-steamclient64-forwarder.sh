#!/bin/sh
set -eu

if [ "$#" -ne 2 ]; then
    echo "usage: $0 /path/to/wine-prefix /path/to/steamclient64.dll" >&2
    exit 2
fi

prefix=$1
forwarder=$2
steam_dir="$prefix/drive_c/Program Files (x86)/Steam"
target="$steam_dir/steamclient64.dll"
backup="$target.original"

[ -f "$prefix/system.reg" ] || {
    echo "Wine prefix is not initialized: $prefix" >&2
    exit 2
}
[ -f "$forwarder" ] || {
    echo "forwarder is missing: $forwarder" >&2
    exit 2
}
[ -d "$steam_dir" ] || {
    echo "Wine Steam directory is missing: $steam_dir" >&2
    exit 2
}
[ ! -L "$target" ] || {
    echo "refusing to replace symlink: $target" >&2
    exit 2
}

if [ -f "$target" ] && cmp -s "$target" "$forwarder"; then
    echo "already staged: $target"
    exit 0
fi

if [ -f "$target" ] && [ ! -e "$backup" ]; then
    cp -p "$target" "$backup"
    chmod 600 "$backup"
fi
cp -p "$forwarder" "$target"
echo "staged $target"
if [ -f "$backup" ]; then
    echo "original=$backup"
fi
