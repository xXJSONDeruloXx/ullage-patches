#!/bin/sh
set -eu

if [ "$#" -ne 3 ]; then
    echo "usage: $0 VERSION /path/to/bridge-root /path/to/output.tar.gz" >&2
    exit 2
fi

version=$1
bridge_root=$2
output=$3
case "$version" in
    ''|*[!A-Za-z0-9._+-]*)
        echo "invalid runtime version: $version" >&2
        exit 2
        ;;
esac
[ -d "$bridge_root" ] || {
    echo "bridge root is missing: $bridge_root" >&2
    exit 2
}

repo_root=$(CDPATH= cd -- "$(dirname -- "$0")/.." && pwd)
python3 - "$repo_root" "$bridge_root" "$version" "$output" <<'PY'
import hashlib
import gzip
import json
import os
import shutil
import subprocess
import sys
import tarfile
import tempfile
from pathlib import Path


repo_root = Path(sys.argv[1])
bridge_root = Path(sys.argv[2]).expanduser()
version = sys.argv[3]
output = Path(sys.argv[4]).expanduser()
required = (
    ("x86_64-unix/lsteamclient.so", "host-sidecar"),
    ("i386-windows/lsteamclient.dll", "win32"),
    ("x86_64-windows/lsteamclient.dll", "win64"),
    ("x86_64-windows/steamclient64.dll", "win64-forwarder"),
)


def digest(path):
    value = hashlib.sha256()
    with path.open("rb") as stream:
        for chunk in iter(lambda: stream.read(1024 * 1024), b""):
            value.update(chunk)
    return value.hexdigest()


def add_deterministic(archive, path, arcname):
    info = archive.gettarinfo(str(path), arcname=arcname)
    info.uid = 0
    info.gid = 0
    info.uname = ""
    info.gname = ""
    info.mtime = 0
    if info.isdir():
        info.mode = 0o755
        archive.addfile(info)
        for child in sorted(path.iterdir(), key=lambda item: item.name):
            add_deterministic(archive, child, f"{arcname}/{child.name}")
        return
    if not info.isreg():
        raise SystemExit(f"unsupported package entry: {path}")
    info.mode = 0o644
    with path.open("rb") as stream:
        archive.addfile(info, stream)


try:
    commit = subprocess.check_output(
        ["git", "-C", str(repo_root), "rev-parse", "HEAD"], text=True
    ).strip()
except (OSError, subprocess.CalledProcessError) as exc:
    raise SystemExit(f"could not determine patch repository commit: {exc}") from exc

status = subprocess.run(
    ["git", "-C", str(repo_root), "status", "--porcelain", "--untracked-files=all"],
    check=False,
    capture_output=True,
    text=True,
)
if status.returncode != 0:
    raise SystemExit("could not inspect patch repository status")
if status.stdout:
    raise SystemExit("patch repository must be clean before packaging")

patch_manifest = repo_root / "manifest.json"
source = {
    "repository": "https://github.com/xXJSONDeruloXx/ullage-patches",
    "commit": commit,
    "patch_manifest": "manifest.json",
    "patch_manifest_sha256": digest(patch_manifest),
}

temporary = Path(tempfile.mkdtemp(prefix="ullage-runtime-package."))
try:
    package_name = f"ullage-bridge-runtime-{version}"
    package_root = temporary / package_name
    package_bridge = package_root / "bridge"
    package_bridge.mkdir(parents=True)
    artifacts = []
    for relative, kind in required:
        source_file = bridge_root / relative
        if source_file.is_symlink() or not source_file.is_file():
            raise SystemExit(f"required bridge artifact is missing or a symlink: {source_file}")
        destination = package_bridge / relative
        destination.parent.mkdir(parents=True, exist_ok=True)
        shutil.copyfile(source_file, destination)
        artifacts.append(
            {
                "path": relative,
                "size": source_file.stat().st_size,
                "sha256": digest(source_file),
                "kind": kind,
            }
        )

    manifest = {
        "schema": 1,
        "runtime_id": "macos-x86_64-lsteamclient",
        "version": version,
        "platform": "darwin",
        "architecture": "x86_64",
        "artifact_root": "bridge",
        "source": source,
        "artifacts": artifacts,
    }
    (package_root / "manifest.json").write_text(
        json.dumps(manifest, indent=2, sort_keys=True) + "\n", encoding="utf-8"
    )
    output.parent.mkdir(parents=True, exist_ok=True)
    with output.open("wb") as stream:
        with gzip.GzipFile(fileobj=stream, mode="wb", filename="", mtime=0) as compressed:
            with tarfile.open(fileobj=compressed, mode="w") as archive:
                add_deterministic(archive, package_root, package_name)
finally:
    shutil.rmtree(temporary, ignore_errors=True)

print(f"built {output}")
PY
