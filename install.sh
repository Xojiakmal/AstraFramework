#!/bin/sh
# Astra'ni o'rnatadi: ./install.sh   (o'chirish: ./install.sh --remove)
# Joyi: ~/.local/bin/astra va ~/.local/share/astra. Boshqa joy: PREFIX=/usr/local ./install.sh
# Kerak: raven (RAVEN=/yo'l/raven bilan ham ko'rsatsa bo'ladi).
set -eu
[ -n "${PREFIX:-}" ] || PREFIX=${HOME:?HOME berilmagan}/.local
case $PREFIX in /*) ;; *) PREFIX=$PWD/$PREFIX ;; esac
bin=$PREFIX/bin
home=$PREFIX/share/astra
root=$(CDPATH='' cd -- "$(dirname -- "$0")" && pwd)

if [ "${1:-}" = --remove ]; then
    # Faqat o'zi qo'ygan papka o'chiriladi.
    [ ! -f "$home/astra/VERSION" ] || rm -rf "$home"
    rm -f "$bin/astra"
    echo "O'chirildi: $bin/astra"
    exit
elif [ $# -gt 0 ]; then
    echo "noma'lum tanlov: $1 (faqat --remove bor)" >&2
    exit 2
fi
if [ -e "$home" ] && [ ! -f "$home/astra/VERSION" ]; then
    echo "$home bor, lekin Astra emas. Boshqa PREFIX tanlang." >&2
    exit 1
fi

RAVEN=${RAVEN:-raven}
if ! command -v "$RAVEN" >/dev/null 2>&1; then
    echo "Kerak: Raven. Uni https://github.com/Xojiakmal/RavenLanguage dan o'rnatib, qayta ishga tushiring." >&2
    exit 1
fi

mkdir -p "$bin" "$PREFIX/share"
new=$PREFIX/share/.astra.$$
trap 'rm -rf "$new"' EXIT
trap 'exit 1' HUP INT TERM
mkdir "$new"
cp -R "$root/astra" "$root/template" "$new/"
if ! "$RAVEN" build "$root/cli/main.rv" -o "$new/cli" > "$new/log" 2>&1; then
    cat "$new/log" >&2
    echo "Astra yig'ilmadi. Raven eski bo'lishi mumkin: uni yangilab, qayta urinib ko'ring." >&2
    exit 1
fi
rm "$new/log"
rm -rf "$home"
mv "$new" "$home"
cat > "$bin/.astra.$$" <<'SH'
#!/bin/sh
ASTRA_HOME=$(CDPATH='' cd -- "$(dirname -- "$(readlink -f -- "$0")")/../share/astra" && pwd) || exit 1
export ASTRA_HOME
exec "$ASTRA_HOME/cli" "$@"
SH
chmod 755 "$bin/.astra.$$"
mv -f "$bin/.astra.$$" "$bin/astra"
echo "O'rnatildi: $bin/astra ($("$bin/astra" --version))"

case :$PATH: in
*":$bin:"*) echo "Boshlash: astra new blog" ;;
*) echo "Oxirgi qadam: $bin ni PATH ga qo'shing va terminalni qayta oching." ;;
esac
