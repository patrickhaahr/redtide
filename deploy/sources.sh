set -euo pipefail

image=$1
work=$(mktemp -d)
trap 'rm -rf "$work"' EXIT
cd "$work"
"$image" --appimage-extract share/licenses/COMPONENTS >/dev/null
nix-store -qR "$(nix-store -q --deriver "$image")" | grep '\.drv$' |
    xargs -n100 nix derivation show |
    jq -c '.derivations[] | (.structuredAttrs // .env) as $e |
        {name, src: $e.src, urls: ($e.urls // $e.url), out: .env.out, rev: $e.rev}' |
    jq -rs --rawfile components squashfs-root/share/licenses/COMPONENTS '
        INDEX(.[] | select(.out); .out) as $sources |
        INDEX(.[] | select(.src); .name) as $packages |
        ($components | split("\n")[] | select(length > 0)) as $name |
        ($name | sub("-(lib|bin|out|dev|libgcc)$"; "") | sub("^dejavu-fonts-"; "dejavu-fonts-full-")) as $key |
        $sources[$packages[$key].src // ""] as $src |
        [$name, ($src.urls // "See pinned Nix build" | if type == "array" then .[0] else . end), ($src.rev // "")] | @tsv'
