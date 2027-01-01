#!/bin/sh
# Hamma test hamma bazada: sh tests/run.sh [nom...]
# RAVEN: raven dasturi. SQL_URLS: bo'sh joy bilan ajratilgan qo'shimcha sinov bazalari (jadvallari o'chiriladi!).
# SANITIZE=1: xotira xatolari ham tekshiriladi. SAVE=1: xotiradagi SQLite natijasi yangi namuna bo'ladi.
cd "$(dirname "$0")/.." || exit 1
RAVEN=${RAVEN:-raven}
T=$(mktemp -d)
trap 'rm -rf "$T"' EXIT
[ $# = 0 ] && set -- $(ls tests/*.rv | sed 's|.*/||; s|\.rv$||')

# Har test bir marta yig'iladi, hammasi parallel.
for t; do
    "$RAVEN" build ${SANITIZE:+--sanitize} "tests/$t.rv" -o "$T/$t" > "$T/$t.log" 2>&1 || echo "$t" >> "$T/bad" &
done
wait
if [ -f "$T/bad" ]; then cat "$T"/*.log; exit 1; fi

run() {
    SQL_URL=$2 TEST_DATABASE_URL=$2 timeout 120 "$T/$1" 2>&1 | sed -E 's|/tmp/astra-[A-Za-z0-9._-]+|TMP|g'
}
if [ -n "$SAVE" ]; then
    for t; do run "$t" sqlite::memory: > "tests/$t.out" & done
    wait
fi

# Bitta bazada testlar navbat bilan, har xil bazalarda parallel.
on() {
    at=$1 url=$2
    shift 2
    for t; do
        run "$t" "$url" > "$T/$t.$at"
        if diff "tests/$t.out" "$T/$t.$at" > "$T/diff.$t.$at"; then echo "+ $t (${url%%:*} $at)"; else
            echo "- $t (${url%%:*} $at)"; head -20 "$T/diff.$t.$at"; echo "$t" >> "$T/bad"
        fi
    done
}
n=0
for url in sqlite::memory: "sqlite:$T/a.db" $SQL_URLS; do
    n=$((n + 1))
    on $n "$url" "$@" &
done
wait
[ ! -f "$T/bad" ]
