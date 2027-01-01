#!/bin/sh
# `make:client ts` yasagan fayl `tsc --strict` dan o'tadi va jonli server bilan ishlaydi: sh tests/ts.sh
# Docker kerak. RAVEN: raven dasturi.
set -eu
cd "$(dirname "$0")/.."
RAVEN=${RAVEN:-raven}
T=$(mktemp -d)
pid=
stop() { [ -z "$pid" ] || kill "$pid" 2>/dev/null || :; rm -rf "$T"; }
trap stop EXIT
trap 'exit 1' HUP INT TERM
cp tests/ts/use.ts "$T/use.ts"
"$RAVEN" build ${SANITIZE:+--sanitize} tests/ts/main.rv -o "$T/app"
"$T/app" make:client ts "$T/client.ts"
if "$T/app" make:client go > "$T/log" 2>&1; then echo "- noma'lum til o'tdi"; exit 1; fi
PORT=0 "$T/app" serve > "$T/log" 2>&1 &
pid=$!
n=0
until at=$(sed -n 's|^http://[a-z0-9.]*:\([0-9]*\).*|\1|p' "$T/log") && [ -n "$at" ]; do
    n=$((n + 1)); [ $n -lt 100 ] || { cat "$T/log"; exit 1; }
    sleep 0.1
done
# Fayllar konteyner ichida nusxalanadi: node_modules egasi root bo'lib qolmasin.
docker run --rm --network host -v "$T:/in:ro" node:24-alpine sh -euc '
    mkdir /w && cp /in/*.ts /w && cd /w && echo "{\"type\":\"module\"}" > package.json
    npm install --silent --no-audit --no-fund --ignore-scripts typescript@7.1.2 @types/node@24
    npx tsc --strict --noEmit --noUncheckedIndexedAccess --exactOptionalPropertyTypes --allowImportingTsExtensions --erasableSyntaxOnly --target es2022 --module nodenext --types node use.ts
    node use.ts "$1"' sh "http://127.0.0.1:$at"
