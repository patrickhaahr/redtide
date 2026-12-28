# Native Nix

## Sub-features

A sandboxed x86-64 Linux package builds the server, immutable browser assets and desktop player. The NixOS module selects one existing Linux user and starts their service when a local database exists.

## How to get to it (user POV)

Choose Redtide in the desktop launcher or open the loopback address in a browser. The service and clients share the same port. Use the private synthetic accounts from the [verification guide](../SKILL.md).

## Driving it

Build from a tracked checkout. Run these Nushell commands from the root with Nix flakes enabled.

```nu
let source = $"git+file://(pwd)"
mkdir out
nix build $source --out-link out/nix
nix flake check $source
nix develop $source --command blood --version
nix path-info -Sh (readlink -f out/nix)
```

Check the installed files under `out/nix`. The two binaries, desktop entry, icon and web assets must be present. No personal APK, keystore or database may be packaged. For compiler changes, use `nix build $source --no-link --rebuild` to check reproducibility. Keep the generated renderer independent of the Blood source store path.

Use the absolute package path from a disposable working directory. Run the server with the synthetic database, an absolute media directory and an unused port. Verify the served web files against `share/redtide/web`. Check signed-out access, sign in, play and pause the fixture on the native client, then resume in a private browser profile. Confirm the second user's history is separate. Stop and restart only the disposable server and try Retry.

For changes to the module, use a disposable NixOS VM with two lingering users and a non-default port. Set the first as the owner. Verify startup skips an absent database. Create both users' libraries through `user-add` and try to start each user unit. Only the configured owner's unit should run. Verify a media path with spaces, a literal dollar sign and a percent sign. Check loopback access, authentication, the web bundle and the SQLite file's permissions. Reboot without a desktop login and confirm service recovery and the same session.

## Compose

Follow the [Compose guide](../../../../deploy/compose.md) with an unused project name, local tag and loopback port. Use disposable state and media directories. Check the user is non-root, the media mount is read-only and the service is unreachable on non-loopback interfaces. Test signup open, closed and managed across restarts. Enable **Release details**, check the metadata, trigger a backup and inspect a decoded frame of a burned ASS stream. Include a Japanese and a Chinese cue with different characters to detect missing fonts. Remove just this test project and its unique image tag afterward.

## Gotchas

A user-local service file can shadow the module. Inspect the active `FragmentPath` and `ExecStart`, including after activation. Keep private artifacts outside the store. A service upgrade must preserve the existing user, database, folder order, private download and account sessions. Never run a live deployment to test the package.
