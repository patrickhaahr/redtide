# Metadata plugins

## Sub-features

Discovery, administrator-only activation, release tags, independent failures and persistence.

## Driving it with Ardia and Nix

Copy a generated clip into the scratch library as `Comet 1080p x265.mkv`. Place a regular file containing `invalid` at `plugins/broken.wasm` beside the scratch database. Open **Settings → Server** as ava and choose **Scan now**. Both plugins start disabled.

1. Enable **Release details**. Confirm the count increases and Comet displays **1080p · HEVC**. Add a matching NFO with a plot, rescan, and check the plot takes precedence.
2. Enable **broken**. Expect a failure message. Remove the bad file and restart the disposable server. Expect **Release details** to stay active and the missing plugin to offer Disable.
3. Disable both. Remove the NFO, rescan and verify the release details disappear. Watch history should be unchanged.
4. As lou, confirm no admin controls appear. Run the Nix flake check to exercise a viewer’s rejected toggle and actual WASI execution under the packaged server.

## Gotchas

Never put plugins in the media share. Wait for the startup scan to finish before checking status. Refresh the library on a second device to see updated descriptions. A missing Wasmtime executable or an unreadable module must leave the rest of the library usable.
