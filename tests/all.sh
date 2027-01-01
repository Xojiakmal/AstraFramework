#!/bin/sh
# Hamma test beshta bazada: SQLite (xotira va fayl), PostgreSQL, MySQL, MariaDB. sh tests/all.sh [nom...]
# Docker, libpq va libmariadb kerak. Serverlar vaqtinchalik, oxirida o'chiriladi. RAVEN va SANITIZE: run.sh dagidek.
cd "$(dirname "$0")/.." || exit 1
[ $# = 0 ] && set -- $(ls tests/*.rv | sed 's|.*/||; s|\.rv$||')
id=$$
trap 'docker rm -f astra-pg-$id astra-my-$id astra-maria-$id >/dev/null 2>&1' EXIT
trap 'exit 1' HUP INT TERM
docker run -d --name astra-pg-$id -p 127.0.0.1::5432 --tmpfs /var/lib/postgresql -e POSTGRES_PASSWORD=sinov postgres:18 -c max_connections=300 >/dev/null || exit 1
docker run -d --name astra-my-$id -p 127.0.0.1::3306 --tmpfs /var/lib/mysql -e MYSQL_ROOT_PASSWORD=sinov mysql:9.7 --skip-log-bin --innodb-flush-log-at-trx-commit=0 >/dev/null || exit 1
docker run -d --name astra-maria-$id -p 127.0.0.1::3306 --tmpfs /var/lib/mysql -e MARIADB_ROOT_PASSWORD=sinov mariadb:lts >/dev/null || exit 1

# Birinchi yoqilishda server o'zini sozlaydi va tarmoqni faqat tayyor bo'lganda ochadi: shuning uchun TCP orqali so'raladi.
sql() {
    case $1 in
        pg) docker exec -i -e PGPASSWORD=sinov astra-pg-$id psql -qh 127.0.0.1 -U postgres ;;
        my) docker exec -i astra-my-$id mysql -h127.0.0.1 -uroot -psinov ;;
        maria) docker exec -i astra-maria-$id mariadb -h127.0.0.1 -uroot -psinov ;;
    esac 2>/dev/null
}
port() { docker port "astra-$1-$id" "$2/tcp" | sed 's/.*://'; }
for d in pg my maria; do
    n=0
    until echo "select 1;" | sql $d >/dev/null; do
        n=$((n + 1)); [ $n -lt 120 ] || { echo "$d yoqilmadi"; exit 1; }
        sleep 1
    done
    for t; do echo "create database t_$t;"; done | sql $d || exit 1
done
SQL_URLS="postgres://postgres:sinov@127.0.0.1:$(port pg 5432)/t_TEST mysql://root:sinov@127.0.0.1:$(port my 3306)/t_TEST mysql://root:sinov@127.0.0.1:$(port maria 3306)/t_TEST" sh tests/run.sh "$@"
