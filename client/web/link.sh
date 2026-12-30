#!/usr/bin/env bash
set -euo pipefail
inputs=${2#@}
output=$4
llvm=$(em-config LLVM_ROOT)
here=$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)
work=$(mktemp -d)
trap 'rm -rf "$work"' EXIT

lower() {
    "$1/llvm-dis" "$2" -o - | sed -E '
        /^\^[0-9]+ = /d
        s/"target-cpu"="generic"/"target-cpu"="mvp"/
        s/\+simd128,\+bulk-memory,\+mutable-globals,\+sign-ext,\+nontrapping-fptoint/+mutable-globals/
        /^define /s/@(memcpy|memmove|memset)\(/@native.\1(/
        s/@llvm\.wasm\.(anytrue|alltrue|bitmask)\.v16i8/@plain.\1/g
        s/@llvm\.wasm\.swizzle/@plain.swizzle/g' | "$1/llvm-as" - -o "$3"
}
export -f lower

at=0
while read -r object; do
    [[ $object == *.o ]] || { echo "Unexpected linker input: $object" >&2; exit 1; }
    printf '%s\0%s\0' "$object" "$work/$at.o"
    echo "$work/$at.o" >> "$work/inputs"
    at=$((at + 1))
done < "$inputs" | xargs -0 -n 2 -P "$(nproc)" bash -c 'set -euo pipefail; lower "$0" "$1" "$2"' "$llvm"
"$llvm/llvm-as" "$here/plain.ll" -o "$work/plain.o"

emcc "@$work/inputs" "$work/plain.o" -O1 -Wl,-mllvm,-mcpu=mvp -sMALLOC=none -sINITIAL_MEMORY=128MB -sSTACK_SIZE=1MB \
    -sENVIRONMENT=web -sFILESYSTEM=0 -sDYNAMIC_EXECUTION=0 -sSINGLE_FILE \
    -sSINGLE_FILE_BINARY_ENCODE=0 -sEXPORTED_RUNTIME_METHODS=HEAPU8,stringToUTF8 \
    -sBINARYEN_EXTRA_PASSES=--signext-lowering,--llvm-nontrapping-fptoint-lowering \
    -lembind.js -lemval.js -o "$work/web.js"
esbuild "$work/web.js" --target=chrome68 --outfile="$output"
