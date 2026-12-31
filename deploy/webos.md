# Install Redtide on an LG TV

Use [Homebrew Channel](https://www.webosbrew.org) on webOS 5 or later. The TV needs access to a Redtide server over HTTPS.

## Install from GitHub

1. Open Homebrew Channel settings and select **Add repository**.
2. Enter the GitHub Raw feed URL in Homebrew Channel.

   ```text
   https://raw.githubusercontent.com/patrickhaahr/redtide/master/webos.json
   ```

3. Go back, select **Redtide** and choose **Install**.
4. Open Redtide, enter your own server’s HTTPS address (for example, `https://redtide.example.com`) and select **Connect**.

Redtide remembers the address after connecting. Press **Up** during startup to change it.

On a TV without root access, renew the Developer Mode session before it expires to keep installed apps.

## Serve it over HTTPS

Put Redtide behind a reverse proxy with a certificate from a public authority such as Let's Encrypt. TVs reject private and self-signed certificates. The certificate needs a P-256 or RSA key, because Homebrew Channel on webOS 6 can't download from a server with a P-384 key. The proxy must pass `Host` and `X-Forwarded-Proto`, stream media without buffering and allow uploads of 8 MiB. The TV must be able to resolve and reach the address. LG TVs have no dependable Tailscale client.

## Updates

The TV loads the player from your server, so server upgrades update the player automatically. Keep the GitHub Raw feed in Homebrew Channel for launcher updates.

## Remote control

| Key | Action |
|---|---|
| Arrows | Move between items. In the player, Left and Right seek. |
| OK | Select. In the player, play or pause. In a text field, open the keyboard. |
| Down or Up on the timeline | Reach the buttons to its right or left |
| Back | Close a menu, go back or leave the app |
| Play, Pause, Stop, Rewind, Fast forward | Control playback |

Pressing Home pauses the video and saves the position.
