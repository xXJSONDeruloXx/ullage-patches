# ullage-patches

Small, reproducible patch sets for the upstream projects that Ullage may need on macOS.

Ullage itself remains the launcher and Steam integration layer. This repository is deliberately separate so upstream-sensitive Wine/Proton portability work can be reviewed, rebased, and discarded without making the main launcher repository a fork of a large dependency.

## Policy

- Pin every patch set to an exact upstream commit.
- Keep patches hand-authored and narrowly scoped.
- Do not vendor Wine, Proton, lsteamclient, DXMT, Steamworks SDK output, runtime bundles, or machine-specific paths here.
- Treat generated files as build outputs; regenerate them from the pinned source.
- Fork a project only when a durable behavioral change cannot be maintained as a small patch series.

The current target is an experimental macOS portability layer for the Wine tree embedded by Valve Proton. It disables Linux-only fsync/ntsync paths where necessary, supplies the macOS loader/compiler guards, and enables Proton's existing `dlls/lsteamclient` build input. It is not an upstream-ready Proton port. The second patch accounts for the macOS Steam client omitting two Linux-side helper exports and keeps the sidecar source self-contained when compiling against the macOS SDK. A matching Proton `lsteamclient` source tree must be supplied under the Wine checkout's `dlls/lsteamclient` path before applying the series.

## Usage

The patch set expects a clean checkout of the pinned Wine source, including the `dlls/lsteamclient` source supplied by the matching Proton source tree:

```sh
./scripts/apply-wine-macos.sh /path/to/wine
```

Use `./scripts/verify.sh` to check repository structure and patch applicability against a checkout. The scripts never assume a user, Steam library, game, prefix, or runtime location.

## Relationship to Ullage

The launcher contract and Steam appcache mapping live in [Ullage](https://github.com/xXJSONDeruloXx/ullage). This repository only records dependency changes needed to produce a compatible Wine/lsteamclient runtime. The pinned source and patch series are the provenance boundary between those projects.

## 64-bit Steamworks forwarder

The Proton lsteamclient PE image is named `lsteamclient.dll`. Some 64-bit
Steamworks DLLs ask Wine to load that image as `steamclient64.dll`; with the
current macOS Wine loader this alias can stall inside `CreateInterface` before
`SteamAPI_Init` returns. The small forwarder in `runtime/` keeps lsteamclient
under its canonical name and forwards only `CreateInterface`.

Build it into the Ullage bridge runtime and stage it in each 64-bit prefix:

```sh
./scripts/build-steamclient64-forwarder.sh \
  /path/to/bridge-root/x86_64-windows/steamclient64.dll
./scripts/stage-steamclient64-forwarder.sh \
  /path/to/prefix \
  /path/to/bridge-root/x86_64-windows/steamclient64.dll
```

The staging helper preserves an existing DLL as `steamclient64.dll.original`
the first time it replaces one. Ullage verifies that the staged target matches
the bridge artifact and never overwrites it during a launch.
