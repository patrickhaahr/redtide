default:
    @just --list

check:
    blood check
    blood lint
    blood test
    just build

build: server desktop web

server:
    mkdir -p out
    blood build redtide.main -o out/redtide-server

desktop:
    mkdir -p out
    blood build desktop.main -o out/redtide

web:
    mkdir -p out/web
    blood build web --cdylib --target wasm32-unknown-unknown -o out/web/surface.wasm
    install -m644 "$BLOOD_SOURCE"/pkg/ui/web/js/{abi,trap,host,window,render,editor}.js out/web/
    install -m644 "$BLOOD_SOURCE/pkg/ui/linux/shaders.wgsl.inc" out/web/ui.wgsl
    install -m644 client/web/{index.html,LICENSE.blood-ui} out/web/

fixture:
    mkdir -p out/library
    ffmpeg -hide_banner -loglevel error -nostdin -y -f lavfi -i testsrc2=size=960x540:rate=24 -f lavfi -i sine=frequency=420:sample_rate=48000 -t 128 -af volume=0.07 -c:a aac -c:v libx264 -threads 6 -preset veryfast -crf 22 -pix_fmt yuv420p -g 48 -movflags +faststart out/library/Orbit.mp4
