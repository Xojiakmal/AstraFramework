#!/bin/sh
# `astra` buyrug'i toza papkada: o'rnatish, yangi loyiha, tayyor fayllar, migratsiya va testlar.
# RAVEN: raven dasturi.
set -eu
root=$(CDPATH='' cd -- "$(dirname -- "$0")/.." && pwd)
RAVEN=$(command -v "${RAVEN:-raven}")
export RAVEN
T=$(mktemp -d)
pid=
stop() { [ -z "$pid" ] || kill "$pid" 2>/dev/null || :; rm -rf "$T"; }
trap stop EXIT
trap 'exit 1' HUP INT TERM
unset DATABASE_URL TEST_DATABASE_URL APP_NAME HOST PORT 2>/dev/null || :
fail() { echo "- $1"; cat "$T/out"; exit 1; }
# Buyruq o'tishi va chiqishida matn bo'lishi kerak.
good() {
    want=$1; shift
    "$@" > "$T/out" 2>&1 || fail "$*"
    grep -qF -- "$want" "$T/out" || fail "$*: \`$want\` yo'q"
}
bad() {
    want=$1; shift
    if "$@" > "$T/out" 2>&1; then fail "$*: xato bo'lishi kerak edi"; fi
    grep -qF -- "$want" "$T/out" || fail "$*: \`$want\` yo'q"
}

good "O'rnatildi" env PREFIX="$T/a b" sh "$root/install.sh"
PATH=$T/a\ b/bin:$PATH
cd "$T"
good "astra $(cat "$root/astra/VERSION")" astra --version
good "astra new NOM" astra
bad "loyihasi yo'q" astra migrate
bad "lotin harflari" astra new "a b"
good "Tayyor" astra new ichki/blog-1
bad "allaqachon bor" astra new ichki/blog-1
cd ichki/blog-1
grep -q '^APP_NAME=blog-1$' .env
grep -qE '^APP_KEY=[0-9a-f]{64}$' .env && grep -q '^APP_KEY=$' .env.example
bad "allaqachon" astra key
sed -i.bak 's/^APP_KEY=.*/APP_KEY=/' .env && rm .env.bak
good "APP_KEY" astra key
grep -qE '^APP_KEY=[0-9a-f]{64}$' .env
[ -f .gitignore ] && [ -f .env.example ] && [ ! -f gitignore ] && [ ! -f env.example ] && [ -f AGENTS.md ]
good "8 ta o'tdi, 0 ta yiqildi" astra test
good "1 ta o'tdi, 0 ta yiqildi" astra test bosh

bad "band" astra make:model Import a:str
bad "band" astra make:handler index
bad "maydon" astra make:model Post title
bad "maydon" astra make:model Post title:string
bad "takrorlangan" astra make:model Post a:int a:str
bad "o'zi qo'shiladi" astra make:model Post id:int
good "models/category.rv" astra make:model Category name:str:unique
good "handlers/blog_posts.rv" astra make:model BlogPost title:str:index body:text price:float:null born:day due:day:null:index user_id:ref category_id:ref:null editor_id:ref:users:null open:bool --api
good "handlers/tags.rv" astra make:model Tag name:str:unique --api
good "templates/about.html" astra make:handler about
good "jobs/send_report.rv" astra make:job send-report
bad "modul bor" astra make:handler send_report
bad "modul bor" astra make:model category a:int
"$RAVEN" fmt --check . > "$T/out" 2>&1 || fail "raven fmt"
good "categories jadvali" astra make:migration
good "+ 0002" astra migrate
good "/api/blog_posts/:id" astra routes
good "O'zgarish yo'q" astra make:migration
good "+ web/api.ts" sh -c 'mkdir web && astra make:client ts web/api.ts'
grep -q '"GET /api/blog_posts/:id"' web/api.ts || fail "web/api.ts"
bad "foydalanish" astra make:client go
bad "sinov ma'lumoti yozilmagan" astra seed

cat > tests/main.rv <<'R'
import astra/auth
import astra/test
import jobs/send_report
import models/user
import site

fn main() -> Result[void] { return test.run(site.build, [test.case("tayyor fayllar", all)]) }

fn all(t: test.Client) -> Result[void] {
    let ali = user.table(t.db).create({"name": "Ali", "email": "a@a.uz"})?
    let vali = user.table(t.db).create({"name": "Vali", "email": "v@a.uz"})?
    let a = t.as_user(ali.id)?
    let v = t.as_user(vali.id)?
    let post = {"title": "Bir", "body": "Matn", "born": "2027-01-31", "open": "x"}
    test.status(t.post("/api/blog_posts", post)?, 401)?
    test.status(a.post("/api/blog_posts", post)?, 400)?
    let res = a.request("POST", "/api/blog_posts", {"Content-Type": "application/json"}, "\{\"title\":\"Bir\",\"body\":\"Matn\",\"born\":\"2027-01-31\",\"open\":true\}")?
    test.status(res, 201)?
    test.has(res, "\"user_id\":{ali.id}")?
    let id = res.body.split("\"id\":")[1].split(",")[0]
    let body = "\{\"title\":\"Ikki\",\"body\":\"Matn\",\"born\":\"2027-01-31\",\"due\":\"2027-02-01\",\"open\":true\}"
    let json = {"Content-Type": "application/json"}
    test.status(v.request("PUT", "/api/blog_posts/{id}", json, body)?, 404)?
    test.status(v.delete("/api/blog_posts/{id}")?, 404)?
    test.has(a.request("PUT", "/api/blog_posts/{id}", json, body)?, "Ikki")?
    test.status(a.request("PUT", "/api/blog_posts/{id}", json, body.replace("Ikki", ""))?, 422)?
    test.status(a.request("PUT", "/api/blog_posts/{id}", json, body.replace("02-01", "02-30"))?, 422)?
    test.has(t.get("/api/blog_posts")?, "Ikki")?
    test.has(t.get("/api/blog_posts/{id}")?, "Ikki")?
    test.status(a.delete("/api/blog_posts/{id}")?, 204)?
    test.status(t.get("/api/blog_posts/{id}")?, 404)?
    test.status(a.post("/api/tags", {"name": "yangi"})?, 201)?
    test.status(a.post("/api/tags", {"name": "yangi"})?, 409)?
    test.has(t.page("/about")?, "About")?
    send_report.push(t.db, send_report.Data(id: 7))?
    return test.equal(t.work("default")?, 1)
}
R
good "1 ta o'tdi, 0 ta yiqildi" astra test

good "$(cat "$root/astra/VERSION")" astra update
# Qo'lda o'zgartirilgan, eski yoki noma'lum nusxa jimgina almashtirilmaydi.
echo "// meniki" >> vendor/astra/orm.rv
echo "// meniki" > vendor/astra/mening.rv
rm vendor/astra/date.rv
bad "  orm.rv" astra update
for w in "mening.rv (qo'shilgan)" "date.rv (o'chirilgan)"; do grep -qF "$w" "$T/out" || fail "update: $w"; done
grep -q "// meniki" vendor/astra/orm.rv
good "->" astra update --force
[ -f vendor/astra/date.rv ] && [ ! -f vendor/astra/mening.rv ]
good "->" astra update
echo 99.10.0 > vendor/astra/VERSION
bad "eski (99.10.0)" astra update
good "99.10.0 ->" astra update --force
rm vendor/astra/SUMS
bad "0.1 versiyadan" astra update
good "->" astra update --force
good "+ 0002" astra status
astra build -o "$T/dastur" > "$T/out" 2>&1 || fail "astra build"
good "blog_posts" "$T/dastur" routes

# Server: kod o'zgarsa, yangilanadi, SIGTERM bilan to'xtaydi.
PORT=0 astra serve > "$T/log" 2>&1 &
pid=$!
at() { sed -n 's|^http://[a-z0-9.]*:\([0-9]*\).*|\1|p' "$T/log" | tail -1; }
wait_for() {
    n=0
    until p=$(at) && [ -n "$p" ] && curl -fsS "http://127.0.0.1:$p/$1" 2>/dev/null | grep -qF "$2"; do
        n=$((n + 1)); [ $n -lt 300 ] || { cp "$T/log" "$T/out"; fail "serve: /$1 da \`$2\` yo'q"; }
        sleep 0.1
    done
}
wait_for "" "Astra ishlayapti"
sed -i 's|"/about"|"/haqida"|' handlers/about.rv
wait_for haqida "About"
# Xato sahifasi ishlab chiqishda sababini ko'rsatadi, yig'ilgan dasturda yo'q.
sed 's|return c.page("about.html", {})|return err("ichki <sir>")|' handlers/about.rv > "$T/about" && cp "$T/about" handlers/about.rv
grep -q "ichki <sir>" handlers/about.rv || fail "about.rv o'zgarmadi"
n=0
until p=$(at) && curl -sS -H 'Accept: text/html' "http://127.0.0.1:$p/haqida" 2>/dev/null > "$T/out" && grep -qF 'ichki &lt;sir&gt;' "$T/out"; do
    n=$((n + 1)); [ $n -lt 300 ] || fail "ishlab chiqish sahifasida xato matni yo'q"
    sleep 0.1
done
grep -qF "SQL (" "$T/out"
kill -TERM "$pid"; wait "$pid" || :
astra build -o "$T/dastur" > "$T/out" 2>&1 || fail "astra build"
PORT=0 "$T/dastur" serve > "$T/log" 2>&1 &
pid=$!
wait_for health ok
code=$(curl -sS -o "$T/out" -w '%{http_code}' -H 'Accept: text/html' "http://127.0.0.1:$(at)/haqida")
[ "$code" = 500 ] && ! grep -q "sir\|SQL (" "$T/out" || fail "xato matni serverda ko'rindi: $code"
kill -TERM "$pid"; wait "$pid" || :
pid=
if curl -fsS "http://127.0.0.1:$(at)/" >/dev/null 2>&1; then fail "server to'xtamadi"; fi
cd "$T"
good "O'chirildi" env PREFIX="$T/a b" sh "$root/install.sh" --remove
[ ! -e "$T/a b/bin/astra" ] && [ ! -e "$T/a b/share/astra" ]
echo "+ cli"
