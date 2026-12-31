# Run or build the Linux AppImage

[Redtide-x86_64.AppImage](https://github.com/patrickhaahr/redtide/releases/latest/download/Redtide-x86_64.AppImage) contains the desktop player for local folders or a Redtide server. The server is not included. Use the [Nix](nix.md) or [Docker Compose](compose.md) guide for that.

## Requirements

- An x86-64 Linux desktop with Wayland. X11 is untested.
- A GPU with Vulkan. Drivers for AMD, Intel and Nouveau are included, with slow software rendering as a fallback. The proprietary NVIDIA driver is taken from the host and is untested.
- PulseAudio, or PipeWire with its PulseAudio service (`pipewire-pulse`).
- FUSE to start the file directly. Without it, add `--appimage-extract-and-run`.
- Fonts for Chinese, Japanese and Korean titles, installed on the host.

FFmpeg, curl, certificates and every library are included. Nix is not needed.

## Run

```nu
chmod +x Redtide-x86_64.AppImage
./Redtide-x86_64.AppImage --local
```

Settings and history stay in `~/.local/state/redtide`, the same profile the other desktop builds use. Set `VK_DRIVER_FILES` to a Vulkan driver manifest to override the included drivers.

## Build

On x86-64 Linux with Git, jq and Nix, run the following from a checkout.

```nu
bash deploy/appimage.sh
```

The script packages the committed `HEAD`, ignores uncommitted application changes and prints the SHA-256 of `out/release/Redtide-x86_64.AppImage`. The first build compiles Redtide and runs its tests. The flake lock pins every bundled package, and [nix/appimage.nix](../nix/appimage.nix) pins the AppImage runtime. The build fails if a program still resolves a library outside the bundle.

Test the result in a container without `/nix`. A NixOS host can hide missing files.

## Licenses

The bundle includes GPL software such as FFmpeg and x264. `share/licenses/COMPONENTS` inside the AppImage lists each package and version. The release includes `Linux-sources.tsv` with the upstream sources. Use the tagged repository and its pinned Nixpkgs input for patches, mirror definitions and build instructions. Extract the contents with `--appimage-extract`.
