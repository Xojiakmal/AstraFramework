#!/bin/sh
# Ombor testi haqiqiy S3 serverida (RustFS, vaqtinchalik konteyner): natija lokal papkaniki bilan bir xil bo'lsin.
cd "$(dirname "$0")/.." || exit 1
T=$(mktemp -d)
trap 'docker rm -f astra-s3-$$ >/dev/null 2>&1; rm -rf "$T"' EXIT
trap 'exit 1' HUP INT TERM
"${RAVEN:-raven}" build ${SANITIZE:+--sanitize} tests/storage.rv -o "$T/app" || exit 1
docker run -d --name astra-s3-$$ -p 127.0.0.1::9000 -e RUSTFS_ACCESS_KEY=astrasinov -e RUSTFS_SECRET_KEY=astrasinov123 rustfs/rustfs:1.1.0 /data >/dev/null || exit 1
url=http://127.0.0.1:$(docker port astra-s3-$$ 9000/tcp | sed 's/.*://')
n=0
until curl -fs "$url/health" >/dev/null; do
    n=$((n + 1)); [ $n -lt 60 ] || { echo "RustFS yoqilmadi"; exit 1; }
    sleep 1
done
S3_TEST_URL=$url/sinov timeout 120 "$T/app" > "$T/out" || { cat "$T/out"; exit 1; }
awk -v d="$T" '/^====/ { f = $2 == "" ? "" : d "/" $2; next } f { print > f }' "$T/out"
diff "$T/lokal" "$T/s3" && [ -s "$T/s3" ] && grep -q '^havolasiz: 403$' "$T/out" && echo "+ s3"
