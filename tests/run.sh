#!/bin/sh
# Hamma test hamma bazada: sh tests/run.sh [nom...]
# RAVEN: raven dasturi. SQL_URLS: bo'sh joy bilan ajratilgan qo'shimcha sinov bazalari (jadvallari o'chiriladi!).
# Manzildagi TEST o'rniga test nomi qo'yiladi (baza oldindan yaratilgan bo'lsin).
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
    # Panic ishlatgan xotirasini qaytarmaydi.
    leaks=1
    [ "$1" = panic ] && leaks=0
    ASAN_OPTIONS=detect_leaks=$leaks SQL_URL=$2 TEST_DATABASE_URL=$2 timeout 120 "$T/$1" 2>&1 | sed -E 's|/tmp/astra-[A-Za-z0-9._-]+|TMP|g; s/127\.0\.0\.1:[0-9]+/HOST/g; s/(\bid=|"id":")[0-9a-f]{16}\b/\1ID/g'
}
if [ -n "$SAVE" ]; then
    for t; do run "$t" sqlite::memory: > "tests/$t.out" & done
    wait
fi

# Manzilda TEST bo'lsa, o'rniga test nomi qo'yiladi: har test o'z bazasida, hammasi parallel.
# Bo'lmasa, shu bazada testlar navbat bilan ishlaydi.
one() {
    run "$2" "$3" > "$T/$2.$1"
    if diff "tests/$2.out" "$T/$2.$1" > "$T/diff.$2.$1"; then echo "+ $2 (${3%%:*} $1)"; else
        echo "- $2 (${3%%:*} $1)"; head -20 "$T/diff.$2.$1"; echo "$2" >> "$T/bad"
    fi
}
on() {
    at=$1 url=$2
    shift 2
    for t; do
        case $url in
            *TEST*) one "$at" "$t" "$(echo "$url" | sed "s/TEST/$t/")" & ;;
            *) one "$at" "$t" "$url" ;;
        esac
    done
    wait
}
n=0
for url in sqlite::memory: "sqlite:$T/TEST.db" $SQL_URLS; do
    n=$((n + 1))
    on $n "$url" "$@" &
done
wait
[ ! -f "$T/bad" ]
