default:
    @just --list

deps:
    blood pkg fetch

check: deps
    blood check
    blood lint
    blood test
    just build

build: server desktop web

playback:
    mkdir -p out
    rm -rf out/blood-playback
    mkdir out/blood-playback
    cp -R client/{mpv,html_video,browser} out/blood-playback/
    cp client/PLAYBACK.md out/blood-playback/README.md
    sed 's@members: .*@members: ["mpv", "html_video", "browser"]@; /grants:/,$d' workspace.blood > out/blood-playback/workspace.blood
    echo '}' >> out/blood-playback/workspace.blood
    cd out/blood-playback && blood pkg lock && blood check && blood lint && blood test
    cd out && tar --sort=name --mtime=@0 --owner=0 --group=0 -czf blood-playback.tar.gz blood-playback/{workspace.blood,package.lock,README.md,browser,html_video,mpv}

plugins: deps
    mkdir -p out/plugins
    blood build release_info.main --release --target wasm32-wasip1 -o out/plugins/release-details.wasm

server: deps plugins
    mkdir -p out
    blood build redtide.main -o out/redtide-server

desktop: deps
    mkdir -p out
    blood build desktop.main -o out/redtide

web: deps
    mkdir -p out/web
    BLOOD_WASM_LD="$REDTIDE_WEB_LINKER" EM_CACHE="$PWD/.devenv/emcache" blood build web --cdylib --target wasm32-unknown-unknown -o out/web/redtide.js
    cd "$BLOOD_SOURCE/pkg/ui/web/js" && esbuild render.js --bundle --format=iife --target=chrome68 --global-name=BloodRenderer --define:import.meta.url=location.href --outfile="$OLDPWD/out/web/renderer.js"
    sed -i 's/{s}px system-ui,sans-serif/{s}px Inter,Arial,sans-serif/g' out/web/renderer.js
    install -m644 "$BLOOD_SOURCE/pkg/ui/linux/shaders.wgsl.inc" out/web/ui.wgsl
    install -m644 client/web/{index.html,LICENSE.blood-ui,LICENSE.inter,inter.woff2,app.webmanifest,icon-192.png,icon-512.png,tmdb.webp} out/web/
    install -m644 client/webos/index.html out/web/webos.html
    install -m644 client/webos/icon.png out/web/webos-icon.png
    install -m644 client/webos/icon-large.png out/web/webos-icon-large.png

android: deps
    bash mobile/android/build.sh

android-emulator: deps
    bash mobile/android/build.sh --emulator

deploy:
    @if test -e /etc/systemd/user/redtide.service || test -L "$HOME/.config/systemd/user/redtide.service" || test -L "$HOME/.local/share/systemd/user/redtide.service"; then echo "Redtide has a managed user service. Update its Nix package instead." >&2; exit 1; fi
    test -f /mnt/media/.media-online
    test -f "$HOME/.local/share/redtide/library.sqlite"
    test -x out/redtide-server && test -f out/web/index.html && test -s out/web/redtide.js
    mkdir -p "$HOME/.config/systemd/user"
    install -d -m700 "$HOME/.local/share/redtide/out/web"
    nix-store --realise "$REDTIDE_RUNTIME" --add-root "$HOME/.local/share/redtide/runtime"
    install -m700 out/redtide-server "$HOME/.local/share/redtide/out/"
    install -Dm600 out/plugins/release-details.wasm "$HOME/.local/share/redtide/out/plugins/release-details.wasm"
    install -m600 out/web/{index.html,redtide.js,renderer.js,ui.wgsl,LICENSE.blood-ui,LICENSE.inter,inter.woff2,app.webmanifest,icon-192.png,icon-512.png,tmdb.webp,webos.html,webos-icon.png,webos-icon-large.png} "$HOME/.local/share/redtide/out/web/"
    if test -f out/redtide.apk; then install -m600 out/redtide.apk "$HOME/.local/share/redtide/out/"; fi
    install -m644 deploy/redtide.service "$HOME/.config/systemd/user/"
    systemctl --user daemon-reload
    systemctl --user enable redtide.service
    systemctl --user restart redtide.service

showcase:
    #!/usr/bin/env bash
    set -euo pipefail
    mkdir -p out/showcase
    cp -R design/library/. out/showcase/
    for metadata in out/showcase/*/*.nfo; do
        [[ "${metadata##*/}" != tvshow.nfo ]] || continue
        video="${metadata%.nfo}.mp4"
        [[ ! -s "$video" ]] || continue
        ffmpeg -v error -nostdin -y -loop 1 -framerate 10 -i "${metadata%/*}/fanart.webp" -f lavfi -i anullsrc=r=48000:cl=stereo -t 128 \
            -vf scale=1280:720 -pix_fmt yuv420p -c:v libx264 -threads 4 -preset veryfast -tune stillimage -g 50 -crf 20 -c:a aac -movflags +faststart "$video.part.mp4"
        mv "$video.part.mp4" "$video"
    done

fixture:
    mkdir -p out/library
    test -e out/library/Orbit.mp4 || ffmpeg -hide_banner -loglevel error -nostdin -n -f lavfi -i testsrc2=size=960x540:rate=24 -f lavfi -i sine=frequency=420:sample_rate=48000 -t 128 -af volume=0.07 -c:a aac -c:v libx264 -threads 6 -preset veryfast -crf 22 -pix_fmt yuv420p -g 48 -movflags +faststart out/library/Orbit.mp4

fixture-series: fixture
    install -d -m700 out/verification/library/Coast
    cp out/library/Orbit.mp4 out/verification/library/Orbit.mp4
    printf '%s\n' '<movie><title>Orbit</title><premiered>2026-03-20</premiered><plot>From the dark side of Earth, the observatory picks up a signal it cannot explain.</plot></movie>' > out/verification/library/Orbit.nfo
    printf '%s\n' '<tvshow><title>Coast</title><premiered>2026-01-19</premiered></tvshow>' > out/verification/library/Coast/tvshow.nfo
    printf '%s\n' '<episodedetails><title>Tidal pool</title><season>1</season><episode>1</episode><plot>The first tide of the year.</plot></episodedetails>' > 'out/verification/library/Coast/Coast S01E01.nfo'
    printf '1\n00:00:00,250 --> 00:01:14,000\nInto the water\n\n2\n00:01:14,100 --> 00:02:06,000\nLight on the horizon\n' > out/verification/embedded.srt
    printf '1\n00:00:01,000 --> 00:01:14,000\nI havet\n\n2\n00:01:14,100 --> 00:02:06,000\nLys i horisonten\n' > 'out/verification/library/Coast/Coast S01E01.da.srt'
    ffmpeg -v error -nostdin -y -i out/library/Orbit.mp4 -i out/verification/embedded.srt -map 0:v -map 0:a -map 0:a -map 1:s -c copy -c:s ass -metadata:s:a:0 language=eng -metadata:s:a:1 language=dan -metadata:s:s:0 language=eng 'out/verification/library/Coast/Coast S01E01.mkv'
    ffmpeg -v error -nostdin -y -i out/library/Orbit.mp4 -t 12 -c copy -movflags +faststart 'out/verification/library/Coast/Coast S01E02.mp4'
