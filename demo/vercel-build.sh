#!/usr/bin/env bash
set -e

FLUTTER=/tmp/adika-flutter/bin/flutter

"$FLUTTER" build web \
  --release \
  --no-pub \
  --base-href /app/ \
  --output build/demo/app \
  --no-web-resources-cdn \
  --no-wasm-dry-run

cp demo/index.html build/demo/index.html
test -s build/demo/app/index.html
test -s build/demo/app/main.dart.js
