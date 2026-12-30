# Install Redtide on an LG TV

The Redtide server is also a [Homebrew Channel](https://www.webosbrew.org) repository. It builds the TV app on request with its own address inside, so there is nothing to type on the TV. It supports webOS 5 and later. The TV needs Homebrew Channel.

## Serve it over HTTPS

Put Redtide behind a reverse proxy with a certificate from a public authority such as Let's Encrypt. TVs reject private and self-signed certificates. The certificate needs a P-256 or RSA key, because Homebrew Channel on webOS 6 can't download from a server with a P-384 key. The proxy must pass `Host` and `X-Forwarded-Proto`, stream media without buffering and allow uploads of 8 MiB. The TV must be able to resolve and reach the address. LG TVs have no dependable Tailscale client.

Check the repository from a machine on the same network as the TV. Replace the address with yours.

```nu
http get https://redtide.example.com/webos.json | get packages.0.manifest
```

`ipkUrl` must start with the same HTTPS address.

## Add the repository on the TV

1. Open Homebrew Channel and select the settings icon.
2. Select **Add repository** and enter `https://redtide.example.com/webos.json`.
3. Go back, open **Redtide** and select **Install**.

On a TV without root access, Developer Mode removes apps when its session expires. Renew the session before then.

## Updates

The app opens the player from your server, so upgrading the server updates the TV too. Homebrew Channel offers an **Update** button only when the small startup app changes. Developers raise `VERSION` in [`server/webos/webos.blood`](../server/webos/webos.blood) for that. If the server's address changes, uninstall the app and install it from the new repository.

## Remote control

| Key | Action |
|---|---|
| Arrows | Move between items. In the player, Left and Right seek. |
| OK | Select. In the player, play or pause. In a text field, open the keyboard. |
| Down or Up on the timeline | Reach the buttons to its right or left |
| Back | Close a menu, go back or leave the app |
| Play, Pause, Stop, Rewind, Fast forward | Control playback |

Pressing Home pauses the video and saves the position.
