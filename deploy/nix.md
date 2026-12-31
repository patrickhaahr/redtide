# Install Redtide with Nix

Use x86-64 Linux, Nix with flakes enabled and a Git checkout. Run the Nushell commands from the repository root.

## Desktop only

On a Wayland desktop with Vulkan and PipeWire or PulseAudio, launch the player as your regular user.

```nu
nix run $"git+file://(pwd)" -- --local
```

Select **Choose folder**, open a media directory, then select **Add this folder**. Choose **Keep everything local** or **Enable automatic lookup** when asked. [Posters and metadata](../INSTALL.md#online-posters) stays off until enabled. You can also add several folders at launch. Replace the example paths with your own.

```nu
nix run $"git+file://(pwd)" -- --local ($env.HOME | path join Videos) "/mnt/Films and TV"
```

For a development build, run `devenv shell -- just desktop` followed by `devenv shell -- ./out/redtide --local`. Both versions use the same [local profile](../README.md#watch-local-folders). Use [Home Manager](#home-manager) to install and configure the launcher, or add `packages.x86_64-linux.redtide` to your user packages for the launcher alone. Standalone playback needs no service.

### Flake input

Add the following input to the flake that manages the desktop or server. Point at a committed Redtide checkout accessible to the machine evaluating the configuration. Use the absolute path and preserve the host’s existing inputs.

```nix
inputs.redtide.url = "git+file:///home/alex/dev/redtide";
inputs.redtide.inputs.nixpkgs.follows = "nixpkgs";
```

Both modules can share this input. The examples below assume `outputs = inputs@{ nixpkgs, ... }: ...` so that `inputs.redtide` is in scope. If an existing lock predates desktop support, run `nix flake update redtide` in the configuration repository and review the lockfile.

### Home Manager

With [the input](#flake-input) in place, add the following module to the existing `homeManagerConfiguration.modules` list, or use it as the value of `home-manager.users.alex` on NixOS. Replace the example path. This installs the launcher independently of `services.redtide`.

```nix
{
  imports = [ inputs.redtide.homeManagerModules.default ];
  programs.redtide = {
    enable = true;
    mode = "standalone";
    mediaDirectories = [ "/mnt/Films and TV" ];
    autoPosters = false;
    autoplay = true;
    subtitles = {
      language = "da";
      size = 100;
    };
  };
}
```

For a shared library, use the [server client settings](#connect-to-an-existing-server) instead. To support both modes, leave `mode` unset and specify `serverUrl` alongside your local preferences.

Check for an existing manual `redtide/config.json` before activation. Preserve its settings in the module and move the original aside if Home Manager will manage that file. Apply your usual Home Manager or NixOS configuration. For a standalone Home Manager flake with a profile named `alex`, run these commands from its configuration repository.

```nu
home-manager switch --flake $"git+file://(pwd)#alex"
redtide
```

Verify the [desktop installation](../INSTALL.md#desktop-installation). With only `enable = true;`, Home Manager installs the player and leaves the configuration file alone.

### Desktop settings

Omit a playback or source setting or set it to `null` to leave it under app control. Reopen Redtide after changing the configuration.

- A fixed mode hides the source switch. Without it, Redtide remembers the in-app choice. Explicit `--local` or a numeric port overrides the launch mode and allows switching for that run. A port selects loopback even with a configured URL.
- `mediaDirectories` replaces the active local folder list in order. Supply non-overlapping absolute paths as strings. Removing a folder preserves history. Unsetting this option unlocks the last applied list. While managed, add and remove controls are hidden and command-line folder arguments are rejected.
- Online lookup, autoplay and subtitles only affect standalone playback. Removing these overrides restores the saved preferences. [Online lookup](../INSTALL.md#online-posters) sends title information to TMDB. Subtitle size accepts 75, 100, 130 or 170 percent. Language accepts a track language code or `"-"` for off. You can still pick another track for a movie.

### Manual configuration

Without Home Manager, the same desktop settings can be written to `$XDG_CONFIG_HOME/redtide/config.json` (normally `~/.config/redtide/config.json`). For example,

```json
{
  "mode": "standalone",
  "media_directories": ["/mnt/Films and TV"],
  "auto_posters": false,
  "autoplay": true,
  "subtitle_language": "da",
  "subtitle_size": 100
}
```

### Connect to an existing server

On the server machine, launch `redtide 8787` with the actual port. For another computer, use the server’s [private HTTPS proxy](../INSTALL.md#signup-policy). The desktop needs the origin only, with a lowercase DNS name and optional port. Omit any path, trailing slash or credentials. Keep passwords out of the Nix store and sign in through Redtide.

In the [Home Manager module](#home-manager), replace the `programs.redtide` block with the following.

```nix
programs.redtide = {
  enable = true;
  mode = "server";
  serverUrl = "https://media.example.net";
};
```

For [manual configuration](#manual-configuration), use this JSON instead.

```json
{"mode": "server", "server_url": "https://media.example.net"}
```

Apply the configuration and run `redtide` without arguments. Confirm the expected account and library. For a local server you can also set the origin explicitly to `http://127.0.0.1:8787`.

## Shared library

For server setup, follow the [installation guide](../INSTALL.md) first. Run the package commands as the Linux account that owns the library. Replace `alex`, `/mnt/media` and `8787` with your values. The Redtide username and Linux account may differ.

## Build the package

From the Redtide repository root, build the [flake](../flake.nix) and check it.

```nu
let source = $"git+file://(pwd)"
mkdir out
nix build $source --out-link out/nix
nix flake check $source
let server = (pwd | path join out nix bin redtide-server)
let data = ($env.HOME | path join .local share redtide)
let db = ($data | path join library.sqlite)
let media = "/mnt/media"
ls -d $media
```

The package supplies both binaries, the web player, FFmpeg and ffprobe. It runs without a development shell. `nix run $"($source)#server" -- ...` exposes the same server CLI. Use `nix develop $source` for Blood development.

## Create the first administrator

**Only for a new installation.** If the database exists, skip creation and retain its owner and media paths. If an expected database is absent, locate the correct state directory before continuing. Use the same Nushell session as the build.

```nu
mkdir $data
chmod 700 $data
if not ($db | path exists) {
    ^$server user-add $db alex
}
```

Choose the password at the hidden prompt. For an agent with a [private password file](../INSTALL.md#password-handling), substitute `open --raw $passwordFile | ^$server user-add $db alex` for the interactive command. Check that the command succeeded before starting the server.

Choose **one** of the following ways to run Redtide.

## Foreground server

```nu
^$server serve $db $media 8787
```

Pass additional absolute media directories before the port, in priority order. To force a signup policy for this process, prefix the command with `REDTIDE_ALLOW_SIGNUPS=false` or `REDTIDE_ALLOW_SIGNUPS=true`. Leave it unset for administrator control. Leave `REDTIDE_AUTO_POSTERS` unset for administrator control of [online posters and metadata](../INSTALL.md#online-posters). Prefix the command with `REDTIDE_AUTO_POSTERS=true` or `REDTIDE_AUTO_POSTERS=false` to lock that setting.

Open [the web player](http://127.0.0.1:8787/) or run `./out/nix/bin/redtide 8787` on a Wayland desktop with Vulkan. [Verify the installation](../INSTALL.md#verify-the-installation) from another terminal. Ctrl+C stops the foreground server.

## NixOS user service

Use the [NixOS module](../nix/module.nix) to start Redtide at boot. Build the package and [initialize the database](#create-the-first-administrator) first. Stop any foreground server using that database.

### Configure the host

Add the [flake input](#flake-input) if needed. In the host's `nixpkgs.lib.nixosSystem` call, append both entries below to the existing `modules` list.

```nix
modules = [
  inputs.redtide.nixosModules.default
  {
    users.users.alex.linger = true;
    services.redtide = {
      enable = true;
      user = "alex";
      mediaDirectories = [ "/mnt/media" ];
      port = 8787;
      allowSignups = null;
      autoPosters = null;
    };
  }
];
```

The unit runs only for that existing Linux user and skips startup until `~/.local/share/redtide/library.sqlite` exists. Lingering starts the user manager at boot without a desktop login. Use absolute quoted strings for media paths. [Choose a signup policy](../INSTALL.md#signup-policy) before allowing remote devices. With `autoPosters = null;`, a new server asks an administrator about [online posters and metadata](../INSTALL.md#online-posters) on first sign-in. The choice remains editable in **Settings → Server**. Set `true` or `false` to lock the server setting. The desktop **Folders** switch remains independent.

### Build and activate

From the **host configuration repository**, use its normal verification and activation procedure. The commands below assume a standard NixOS flake whose configuration key matches the short hostname. Review the build and lockfile before activating. For a host with a kernel specialisation or custom boot hook, follow its own procedure and verify both the running system and the saved boot entry.

```nu
let host = $"git+file://(pwd)#(hostname -s)"
nixos-rebuild build --flake $host
```

With authorization to make the change persistent, run the following [NixOS switch](https://nixos.org/manual/nixos/stable/#sec-changing-config).

```nu
sudo nixos-rebuild switch --flake $host
```

Check as the service owner. For an existing installation, inspect the unit before restarting. Move a superseded manual unit, enablement link or drop-in to a private rollback directory only after confirming its identity and the replacement unit. Run `systemctl --user daemon-reload` after changing those files.

```nu
systemctl --user daemon-reload
systemctl --user start redtide
systemctl --user is-enabled redtide
systemctl --user show redtide -p ActiveState -p FragmentPath -p DropInPaths -p ExecStart
loginctl show-user (whoami) -p Linger
readlink -f /run/current-system/sw/bin/redtide-server
```

Expect `enabled`, `ActiveState=active`, `Linger=yes`, a module unit under `/etc/systemd/user` and an executable from the active package in the Nix store. Check `journalctl --user -u redtide -n 40 --no-pager` for startup failures. If the service was skipped, check the Linux user and database path. If it is running an old executable after an upgrade, restart it when playback is idle. Complete the [installation checks](../INSTALL.md#verify-the-installation).

## Maintenance

- For an upgrade, take a [snapshot](../README.md#back-up-and-restore), keep the old generation and commit the desired Redtide revision. In the host flake, update just the Redtide input with `nix flake update redtide`. Inspect the lockfile, rebuild, activate and verify again. Use the host’s normal rollback procedure with a matching database if needed. The manual `just deploy` recipe is for unmanaged installations.
- To offer a [private Android build](../README.md#build-the-android-apk), run `install -Dm600 out/redtide.apk ~/.local/share/redtide/out/redtide.apk` as the service owner from the Redtide checkout. The service reads it without a restart. Keep the APK and signing key out of the Nix store.
