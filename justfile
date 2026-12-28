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

server: deps
    mkdir -p out
    blood build redtide.main -o out/redtide-server

desktop: deps
    mkdir -p out
    blood build desktop.main -o out/redtide

web: deps
    mkdir -p out/web
    BLOOD_WASM_LD="$REDTIDE_WEB_LINKER" EM_CACHE="$PWD/.devenv/emcache" blood build web --cdylib --target wasm32-unknown-unknown -o out/web/redtide.js
    esbuild "$BLOOD_SOURCE/pkg/ui/web/js/render.js" --bundle --format=iife --global-name=BloodRenderer --define:import.meta.url=location.href --outfile=out/web/renderer.js
    install -m644 "$BLOOD_SOURCE/pkg/ui/linux/shaders.wgsl.inc" out/web/ui.wgsl
    install -m644 client/web/{index.html,LICENSE.blood-ui,app.webmanifest,icon.svg,icon-192.png,icon-512.png} out/web/

android: deps
    bash mobile/android/build.sh

fixture:
    mkdir -p out/library
    test -e out/library/Orbit.mp4 || ffmpeg -hide_banner -loglevel error -nostdin -n -f lavfi -i testsrc2=size=960x540:rate=24 -f lavfi -i sine=frequency=420:sample_rate=48000 -t 128 -af volume=0.07 -c:a aac -c:v libx264 -threads 6 -preset veryfast -crf 22 -pix_fmt yuv420p -g 48 -movflags +faststart out/library/Orbit.mp4
