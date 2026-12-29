# Install Redtide with Docker Compose

Read the [installation checklist](../INSTALL.md) first. Use Docker Engine and the Compose plugin on an x86-64 Linux host. The [Compose file](../compose.yaml) uses host networking. Redtide binds to `127.0.0.1` on the selected port. There is no port mapping to add. For other devices use a private HTTPS proxy.

## Obtain the image

If you already have a trusted Redtide image archive and matching `compose.yaml`, skip the build. Otherwise run this in the Redtide checkout on an x86-64 Linux builder with Nix flakes enabled.

```nu
mkdir out
nix build $"git+file://(pwd)#image" --out-link out/image
install -m644 out/image out/redtide.tar.gz
```

Transfer `out/redtide.tar.gz` and `compose.yaml` to the Docker host, keeping the relative paths below or adjusting the archive path. The runtime host only needs Docker and Compose. Commands use Nushell. If `redtide:local` already exists, preserve the old image with a unique tag before loading the new one.

```nu
docker compose version
docker image ls redtide
docker load -i out/redtide.tar.gz
```

The archive supplies `redtide:local`. Compose uses a local image and never pulls one. Set `REDTIDE_IMAGE` to a different tag if you retag the image.

## Save the deployment configuration

For a **new** installation, run as a non-root user who can use Docker, read the existing media directory and own the private local state. Keep this directory outside Git. For an existing installation, use its original project directory, project name, data path and media path. Skip new state and account creation.

```nu
let project = ($env.HOME | path join .local share redtide-compose)
mkdir $project
chmod 700 $project
cp compose.yaml $project
cd $project
```

Edit the media path, port and [signup policy](../INSTALL.md#signup-policy) before running the next block. This creates a private `.env` file beside `compose.yaml` for subsequent shells. If your media permissions depend on a group, select a numeric GID that can read the media.

```nu
let media = "/mnt/media"
let data = (pwd | path join data)
mkdir $data
chmod 700 $data
ls -d $media
[
    $"REDTIDE_USER=(id -u):(id -g)"
    $"REDTIDE_DATA='($data)'"
    $"REDTIDE_MEDIA='($media)'"
    "REDTIDE_PORT=8787"
    "REDTIDE_ALLOW_SIGNUPS="
    "REDTIDE_AUTO_POSTERS="
    "REDTIDE_IMAGE=redtide:local"
] | str join (char nl) | save .env
chmod 600 .env
docker compose config
```

Check the resolved image, non-root UID and GID, absolute paths and port. [Shell variables can override the file](https://docs.docker.com/compose/how-tos/environment-variables/variable-interpolation/). Clear conflicting `REDTIDE_*` values before continuing. `REDTIDE_ALLOW_SIGNUPS=` leaves signup under administrator control. Set it to `false` or `true` for an enforced choice.

Leave `REDTIDE_AUTO_POSTERS=` empty to ask an administrator about [posters and metadata](../INSTALL.md#online-posters) on first sign-in. Lookup starts off. Administrators can change the choice under **Settings → Server**. Set `true` or `false` to enforce a value. After editing the file, use `docker compose up -d` to recreate the service with its new environment.

| Host | Container | Access |
| --- | --- | --- |
| `REDTIDE_DATA` | `/data` | Read/write, holds SQLite, snapshots, artwork and optional local plugins |
| `REDTIDE_MEDIA` | `/media` | Read-only, must exist and contain the intended files |

For an optional [Android download](../README.md#build-the-android-apk), place the private APK at `out/redtide.apk` under `REDTIDE_DATA`. Keep the signing key elsewhere.

## Create the first administrator

Run all remaining Compose commands from the directory containing the saved files. For an empty installation only, replace `alex` with the desired administrator name. The [one-off container](https://docs.docker.com/reference/cli/docker/compose/run/) takes the password from stdin and writes the database to the same bind mount as the service.

```nu
if not ("data/library.sqlite" | path exists) {
    input --suppress-output "Admin password: " | docker compose run --rm -T redtide user-add library.sqlite alex
}
```

For agent setup, replace the hidden `input` expression with `open --raw $passwordFile` from the [private prompt](../INSTALL.md#password-handling). Keep `-T`. Confirm that user creation succeeded and `data/library.sqlite` exists before starting. Never use a fresh database to work around an absent volume.

## Start and verify

```nu
docker compose up -d
docker compose ps
docker compose logs --tail 30 redtide
```

Expect a running container and a loopback listener. Open [the web player](http://127.0.0.1:8787/) at your configured port. Follow the [installation checks](../INSTALL.md#verify-the-installation). The restart policy is `unless-stopped`. Ensure the Docker daemon starts at boot if the server needs to come back unattended.

## Update, stop and recover

- **Change settings** by editing `.env`, checking `docker compose config` and running [`docker compose up -d --force-recreate`](https://docs.docker.com/reference/cli/docker/compose/up/). A plain restart keeps the old container configuration.
- **Upgrade** after taking a [backup](../README.md#back-up-and-restore). Preserve the current image with a unique tag, load the replacement archive and review the matching Compose file. Recreate the service and verify the image, library, sessions and playback. Keep the matching database backup with the old image.
- **Stop** with `docker compose down`. The two bind directories remain on the host. Run `docker compose up -d` from the same directory to start again.
- **Recover** into a new file. With the service stopped, choose a real snapshot filename and run `docker compose run --rm -T redtide restore recovered.sqlite /data/library.sqlite.backups/YYYY-MM-DD.sqlite`. Verify the recovered database before replacing anything. Restoring drops sessions. Keep the original file and its SQLite sidecars together.

If the service repeatedly exits, read the startup logs. Check for an uninitialized database, another writer, an in-use port or a mount the configured UID and GID cannot access. Avoid running the container as root to mask a permissions error.
