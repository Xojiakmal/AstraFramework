#!/bin/sh
# Hujjatdagi har bir to'liq `raven` namunasi (AGENTS.md dagisi ham) namuna blog ichida tekshiriladi: sh tests/docs.sh
cd "$(dirname "$0")/.." || exit 1
RAVEN=${RAVEN:-raven}
T=$(mktemp -d)
trap 'rm -rf "$T"' EXIT
cp -rL examples/blog "$T/p"
awk -v dir="$T/p" '
    /^```raven$/ { n++; f = dir "/doc_" n ".rv"; print FILENAME ":" FNR > (dir "/doc_" n ".at"); next }
    /^```/ { if (f) close(f); f = "" }
    f { print > f }
' README.md docs/*.md template/AGENTS.md
cd "$T/p" || exit 1
bad=0
for f in doc_*.rv; do
    m=${f%.rv}
    if grep -q '^fn main' "$f"; then main=$f; else
        main=run_$m.rv
        printf 'import %s\n\nfn main() {}\n' "$m" > "$main"
    fi
    if "$RAVEN" check "$main" > "$T/log" 2>&1 && "$RAVEN" fmt --check "$f" >> "$T/log" 2>&1; then echo "+ $(cat "$m.at")"; else
        echo "- $(cat "$m.at")"; cat "$T/log"; bad=1
    fi
done
exit $bad
