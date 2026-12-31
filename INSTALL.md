# Install Redtide: agent guide

First identify what the owner wants to install. Check existing configuration and state before asking for missing details.

| Goal | Installation path |
| --- | --- |
| Play local folders on Linux | [Launch the desktop player](deploy/nix.md#desktop-only) or [manage it with Home Manager](deploy/nix.md#home-manager). No account or service is required. |
| Connect a Linux player to an existing server | [Configure the server address](deploy/nix.md#connect-to-an-existing-server) and sign in with an existing account. |
| Host a shared library | Follow [Server installation](#server-installation) below. |

## Desktop installation

Check the user’s existing Home Manager settings, `$XDG_CONFIG_HOME/redtide/config.json` (normally `~/.config/redtide/config.json`) and local profile under `$XDG_STATE_HOME/redtide` (normally `~/.local/state/redtide`). Keep `player.sqlite` and its sidecars private. Before managing folders, check the full ordered list against the existing library. The configured list replaces the active one. Check the owner’s [online lookup](#online-posters) preference for local folders separately from the server policy.

Launch Redtide as the desktop user without arguments to check the configured startup mode. For local folders, check the folder list, scan results and lookup setting. For a server connection, check the expected library after sign-in. Reopen the app to verify the choice persists. Avoid changing existing watch history. Report which settings are managed. Stop here for a desktop-only install.

## Server installation

Use one server per library on x86-64 Linux. The server includes the browser player, media tools and the optional **Release details** plugin. All commands below and in the two guides use Nushell. Start in a Redtide Git checkout unless you already have the Docker archive and Compose file.

Choose the install style from the host. Use the NixOS module on NixOS, the Nix package where Nix with flakes is installed, and Docker Compose everywhere else. Keep the style of an existing installation unless the owner asks to switch.

| Host | Follow this guide | State directory |
| --- | --- | --- |
| NixOS with a user service | [NixOS](deploy/nix.md#nixos-user-service) | `~/.local/share/redtide` for the service owner |
| Linux with Nix flakes | [Foreground server](deploy/nix.md#foreground-server) | `~/.local/share/redtide` by default in the example |
| Linux with Docker Engine and Compose | [Docker Compose](deploy/compose.md) | Host path `REDTIDE_DATA` mounted at `/data` |

## Before making changes

1. Identify the service owner, existing installation, local state directory, absolute media paths in priority order, port and signup policy. Use the existing configuration where available. Check the user service, existing Compose projects and the listener before starting another instance.
2. Keep the SQLite database, thumbnails, snapshots and plugins on private local disk outside the media tree. The owner needs write access to state and read and traverse access to the media. Check the actual mount before indexing a network share. Never create an empty replacement media directory when a mount is missing.
3. For an existing library, preserve the database, sidecars and folder order. Take a [backup](REFERENCE.md#back-up-and-restore) and retain the prior package or image before upgrading. Keep the existing administrator. Stop the old writer before starting a replacement. For an older database that needs an owner, follow [the migration procedure](REFERENCE.md#upgrading-an-existing-library).
4. For a fresh install, choose a Redtide administrator name such as `alex`. The first `user-add` account is the administrator. The web signup form only creates viewers. If initialization was interrupted, check the database and startup error before retrying.

```nu
^uname -m
^ss -ltn 'sport = :8787'
```

Replace `8787` throughout with the chosen port. For a new installation the port should be free. Ordinary media directories are scanned recursively for MP4 and MKV files. A root containing a regular `.media-online` marker requires both `movies/` and `shows/`. Only those two subdirectories are indexed there. After a successful marked scan, a missing marker makes the root offline. [Media layout and sidecars](REFERENCE.md#media-and-data)

## Password handling

Use the hidden terminal prompt when a person is present. For agent-driven setup, request the new administrator password via a private secret prompt with file delivery. Pass that one-line file to the guide's stdin command and remove it after the attempt, including on failure. Never put passwords in arguments, environment files, chat, logs or Git. Host elevation uses a separate OS credential.

## Signup policy

**Signups start open. Anyone who can reach the service can register and view the entire library.** Keep the listener on loopback. For another device, use a private HTTPS proxy that preserves the original Host header. Keep the endpoint off the public internet.

| Control | NixOS `services.redtide.allowSignups` | Compose or server `REDTIDE_ALLOW_SIGNUPS` |
| --- | --- | --- |
| Administrator controls signup under **Settings → Users** | `null` or omitted | Empty or unset |
| Require open signup | `true` | `true` |
| Require closed signup | `false` | `false` |

Explicit settings lock the in-app control. Removing the override restores the saved policy after restart or container recreation. Closing signup leaves existing accounts and sessions intact.

## Online posters

**Posters and metadata** starts off. Choose **Enable automatic lookup** to fill missing details in the background or **Keep everything local** to use the files you have. If you close setup without answering, the question returns next time. Redtide remembers either answer across restarts.

- **Desktop** asks after the first folder is added. Select the folder icon to change the local choice. Home Manager’s `programs.redtide.autoPosters` or JSON `auto_posters` locks it when explicitly set to `true` or `false`. Remove the override and reopen the player to restore the saved choice or prompt.
- **Server** asks an administrator on first sign-in. Viewers skip the question. Change the shared choice in **Settings → Server**. Refresh there to see new matches.

Existing server accounts and desktop libraries with folders keep their prior settings when upgraded. For an unattended install, set an explicit server policy if the owner has specified one. Leave lookup off for private libraries unless the owner opts in.

Leave `services.redtide.autoPosters` unset or `null` on NixOS, or `REDTIDE_AUTO_POSTERS` unset or empty for Compose and foreground runs, to use the saved server setting. An explicit `true` or `false` locks it. An override hides the question. Removing it restores the saved value or asks at the next administrator sign-in if nobody has answered. Apply the configuration and restart the service or recreate the container when changing an override. Changes in Settings take effect immediately.

Redtide sends the movie or series title and year to [TMDB](https://www.themoviedb.org) over HTTPS. It skips ambiguous matches. An IMDb ID in the NFO, such as `<uniqueid type="imdb">tt1375666</uniqueid>`, skips title search. Each cast photo is fetched the first time someone opens that title. No API key, inbound port, media upload or directory path is needed.

SQLite stores matched details and WebP posters separately from local edits. Missing episode names and plots can come from the matching season and episode. Local metadata and artwork keep priority. New episodes can trigger an immediate check. Redtide retries incomplete results and misses on a scan after seven days, or sooner if a title, year or ID changes. Turning lookup off stops new automatic requests. Manual poster searches still contact TMDB.

TMDB's terms limit caching to six months. With lookup on, Redtide renews details, covers, backdrops and posters chosen from TMDB after five months. Anything not renewed is deleted at six months. Uploaded posters and local files never expire. After an upgrade from a version that used another provider, earlier details and covers stay until TMDB replaces them.

Check the pencil, labelled **Edit poster**, on a movie and a series as an administrator. [Poster controls and file formats](REFERENCE.md#posters)

## Verify the installation

Run on the server after startup, in a second terminal for a foreground install. These checks do not need credentials or change state.

```nu
let port = 8787
let origin = $"http://127.0.0.1:($port)"
let page = (http get --full --max-time 5sec $origin | get status)
let signup = (http get --max-time 5sec $"($origin)/api/signup" | get allow_signups)
let library = (http get --full --allow-errors --max-time 5sec $"($origin)/api/library" | get status)
{page: $page, allow_signups: $signup, signed_out_library: $library}
```

Expect `page` to be `200`, `allow_signups` to match the intended policy and `signed_out_library` to be `401`. Then check the following.

- Open [the web player](http://127.0.0.1:8787/) at the configured port. Sign in with the administrator account. If prompted, choose the [lookup policy](#online-posters), then check **Settings → Server**. Allow the initial scan to finish. Confirm the intended folders are online and the expected titles appear.
- On a fresh setup, play a title, pause, reopen it and confirm Resume. Check that the selected service survives a restart. On an existing server, avoid changing someone’s watch history or interrupting playback.
- Use **Settings → Server → Back up now** and confirm the private snapshot under `library.sqlite.backups/`. Keep a separate copy off the server.
- For an agent handoff, report the running package or image, URL, service owner, data path, mount status, signup policy and tests performed. Distinguish built, running, enabled at boot and actually reboot-tested. Omit credentials, session values and private filenames.

If the page loads but the library is empty, check the mount, permissions and scan status. For a lock error, locate the other process using the database. Leave SQLite files and the lock in place. See [account access](REFERENCE.md#accounts-and-access), [plugins](plugins/README.md) and [restore](REFERENCE.md#back-up-and-restore).
