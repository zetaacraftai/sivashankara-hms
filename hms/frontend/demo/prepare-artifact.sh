#!/usr/bin/env bash
# Copies dist-demo into a folder that a static host which refuses ".data" files can serve:
# the PGlite file-system bundle is shipped as base64 text instead.   Usage: demo/prepare-artifact.sh <out-dir>
set -euo pipefail
OUT=${1:?output folder}
mkdir -p "$OUT/assets"
cp dist-demo/demo.html "$OUT/index.html"
cp dist-demo/assets/*.js dist-demo/assets/*.css dist-demo/assets/*.wasm dist-demo/assets/*.woff2 "$OUT/assets/"
DATA=$(ls dist-demo/assets/ | grep '\.data$')
base64 -w0 "dist-demo/assets/$DATA" > "$OUT/assets/pglite-data.txt"
sed -i "s#$DATA#pglite-data.txt#g" "$OUT"/assets/demo-*.js
echo "ready: $OUT"
