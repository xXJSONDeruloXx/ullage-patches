#!/bin/sh
set -eu

repo_root=$(CDPATH= cd -- "$(dirname -- "$0")/.." && pwd)
manifest=$repo_root/manifest.json
series=$repo_root/patches/proton-wine-macos/series
patch=$repo_root/patches/proton-wine-macos/0001-macos-portability-and-lsteamclient-build.patch
patch_lsteamclient=$repo_root/patches/proton-wine-macos/0002-lsteamclient-macos-host-helpers.patch
forwarder=$repo_root/runtime/steamclient64-forwarder.c
build_forwarder=$repo_root/scripts/build-steamclient64-forwarder.sh
stage_forwarder=$repo_root/scripts/stage-steamclient64-forwarder.sh
package_runtime=$repo_root/scripts/package-bridge-runtime.sh

test -s "$manifest"
grep -F 'steamclient64-forwarder' "$manifest" >/dev/null
test -s "$series"
test -s "$patch"
test -s "$patch_lsteamclient"
test -s "$forwarder"
test -x "$build_forwarder"
test -x "$stage_forwarder"
test -x "$package_runtime"
sh -n "$package_runtime"
grep -F 'dc26e61847081a1b5cb0733dc30feba6ee575482' "$manifest" >/dev/null
grep -Fx '0001-macos-portability-and-lsteamclient-build.patch' "$series" >/dev/null
grep -Fx '0002-lsteamclient-macos-host-helpers.patch' "$series" >/dev/null
git -C "$repo_root" apply --check --reverse "$patch" 2>/dev/null || :
grep -F 'Steam_IsKnownInterface' "$patch_lsteamclient" >/dev/null
grep -F '#include <wchar.h>' "$patch_lsteamclient" >/dev/null
grep -F 'macos-x86_64-lsteamclient' "$manifest" >/dev/null
echo "patch manifest and artifacts present"
