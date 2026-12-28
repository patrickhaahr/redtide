# Docker Compose on Linux

Use Docker Engine with Compose on x86-64 Linux. The [Compose service](../compose.yaml) uses host networking so Redtide listens on the host's [loopback address](http://127.0.0.1:8787/) without publishing a port. Use a private HTTPS proxy for other devices.

Build the image from the checkout using Nix flakes and Nushell. It includes the packaged server, browser assets, FFmpeg and bundled plugins.

```nu
mkdir out
nix build $"git+file://(pwd)#image" --out-link out/image
install -m644 out/image out/redtide.tar.gz
```

For a host without Nix, copy `out/redtide.tar.gz` and `compose.yaml` there. Run the following beside `compose.yaml`, adjusting the archive and media paths. Compose uses the locally loaded `redtide:local` image and never pulls it. Set `REDTIDE_IMAGE` if you have tagged it differently.

```nu
docker load -i out/redtide.tar.gz
$env.REDTIDE_USER = $"(id -u):(id -g)"
$env.REDTIDE_DATA = ($env.HOME | path join .local share redtide-compose)
$env.REDTIDE_MEDIA = ($env.HOME | path join Videos)
mkdir $env.REDTIDE_DATA
chmod 700 $env.REDTIDE_DATA
docker compose config
```

Use a non-root account with read access to the existing media directory and write access to the private data directory on local disk. Keep the two directories separate. The container mounts media read-only at `/media` and keeps SQLite, snapshots, artwork and optional local plugins in `/data`. An optional private APK goes in `out/redtide.apk` under the data directory.

Set `REDTIDE_PORT` to change the default port of 8787. Set `REDTIDE_ALLOW_SIGNUPS` to `"false"` or `"true"` to override the administrator's setting. Leaving it empty or unset uses the saved setting, initially enabled.

For a new library, create the first administrator once before starting the service. Enter the password at the hidden prompt.

```nu
input --suppress-output "Admin password: " | docker compose run --rm -T redtide user-add library.sqlite alex
docker compose up -d
```

Keep the environment variables available for subsequent Compose commands. Run `docker compose up -d` again after changing the environment or loading a replacement image. Use `docker compose down` to stop the service and keep the data.
