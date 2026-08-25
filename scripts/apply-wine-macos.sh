#!/bin/sh
set -eu

if [ "$#" -ne 1 ]; then
    echo "usage: $0 /path/to/clean-wine-checkout" >&2
    exit 2
fi

wine_root=$1
script_root=$(CDPATH= cd -- "$(dirname -- "$0")" && pwd)
patch_root=$script_root/../patches/proton-wine-macos

git -C "$wine_root" diff --quiet
git -C "$wine_root" diff --cached --quiet
git -C "$wine_root" apply --check "$patch_root/0001-macos-portability-and-lsteamclient-build.patch"
git -C "$wine_root" apply "$patch_root/0001-macos-portability-and-lsteamclient-build.patch"
