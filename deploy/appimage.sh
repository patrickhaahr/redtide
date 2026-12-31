#!/usr/bin/env bash
set -euo pipefail

root="$(cd "$(dirname "$0")/.." && pwd)"
revision="$(git -C "$root" rev-parse HEAD)"
output="$root/out/release/Redtide-x86_64.AppImage"

REDTIDE_FLAKE="git+file://$root?rev=$revision&shallow=1" REDTIDE_ROOT="$root" \
    nix --extra-experimental-features 'nix-command flakes' build --impure --no-link --print-out-paths --print-build-logs --expr '
        let
          flake = builtins.getFlake (builtins.getEnv "REDTIDE_FLAKE");
          pkgs = flake.inputs.nixpkgs.legacyPackages.x86_64-linux;
        in
        pkgs.callPackage (/. + builtins.getEnv "REDTIDE_ROOT" + "/nix/appimage.nix") {
          inherit (flake.packages.x86_64-linux) redtide;
        }
    ' | {
    read -r built
    install -Dm755 "$built" "$output"
    bash "$root/deploy/sources.sh" "$built" > "$root/out/release/Linux-sources.tsv"
}
(cd "$root/out/release" && sha256sum Redtide-x86_64.AppImage)
