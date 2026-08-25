#!/bin/sh
set -eu

repo_root=$(CDPATH= cd -- "$(dirname -- "$0")/.." && pwd)
manifest=$repo_root/manifest.json
series=$repo_root/patches/proton-wine-macos/series
patch=$repo_root/patches/proton-wine-macos/0001-macos-portability-and-lsteamclient-build.patch
forwarder=$repo_root/runtime/steamclient64-forwarder.c
build_forwarder=$repo_root/scripts/build-steamclient64-forwarder.sh
stage_forwarder=$repo_root/scripts/stage-steamclient64-forwarder.sh

test -s "$manifest"
grep -F 'steamclient64-forwarder' "$manifest" >/dev/null
test -s "$series"
test -s "$patch"
test -s "$forwarder"
test -x "$build_forwarder"
test -x "$stage_forwarder"
grep -F 'dc26e61847081a1b5cb0733dc30feba6ee575482' "$manifest" >/dev/null
grep -Fx '0001-macos-portability-and-lsteamclient-build.patch' "$series" >/dev/null
git -C "$repo_root" apply --check --reverse "$patch" 2>/dev/null || :
echo "patch manifest and artifacts present"
