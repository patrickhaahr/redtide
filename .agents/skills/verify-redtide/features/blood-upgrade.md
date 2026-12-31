# Blood upgrades

## What to change

1. Set `version` and both hashes in `devenv.nix`, then set `toolchain` in `workspace.blood` and `mobile/android/workspace.blood`.
2. Drop `client/desktop/side_buttons.patch` and the `source` wrapper in `devenv.nix` if the new Linux host reports the side buttons itself. The wrapper commits the patch on top of the release, so both locks name that commit. Run `blood pkg lock` in the root. Build the emulator APK, regenerate the lock in `out/android` if it is stale and copy it to `mobile/android/package.lock`.
3. Compare the AWS-LC archive in Blood's `pkg/tls/awslc/package.blood` with `nix/package.nix`. The sandbox cannot download it, so the package seeds Blood's cache by hash. Both builds copy the license and notice from the archive.
4. Update the version in `AGENTS.md`, `client/PLAYBACK.md` and [Android](android.md#touch-scrolling).

## TLS

The Linux and Android clients use `tls.awslc`. Each network thread provides its own `tls.awslc.Live`, because Android's activity returns while threads keep running. The server speaks plain HTTP on loopback and provides `tls.Disabled`.

Check trust on Android with a server on this computer. The Linux client only connects to loopback HTTP. Clients require a dot in HTTPS host names, so `https://localhost` never reaches TLS. Use a name that resolves to 127.0.0.1 and a self-signed certificate. For Android, build with that `REDTIDE_ORIGIN`, reverse the port and watch `openssl s_server -msg`. Expect a ClientHello followed by `unknown_ca`. Without a ClientHello, check that the name resolves and the port accepts connections on the device before suspecting the system roots. Restore the household APK afterwards, because the build replaces `out/redtide.apk`.

## Web

LG TVs run Chromium 68. The build embeds WebAssembly as base64 in `out/web/redtide.js`. Decode it to a file and validate that with `wasm-opt --mvp-features --enable-mutable-globals` from Binaryen. A newer compiler can enable features that TVs reject while every desktop browser still works. `client/web/link.sh` rewrites LLVM output by matching text, so start there when linking fails.

## Checks

Run `just check` with `BLOOD_NO_VERDICT_CACHE=1`, `just playback`, both [Nix](nix.md) checks and the emulator APK. Open a copy of a database created by the previous release. Drive playback on the browser, Linux and [Android](android.md), including a fast flick and a held drag.
