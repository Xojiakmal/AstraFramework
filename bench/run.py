#!/usr/bin/env python3
"""Bir xil ilovani har serverda o'lchaydi: bench/run.py [server ...]. Docker kerak.

Yadrolar ajratilgan: server 0-7, PostgreSQL 8-11, yuk beruvchi 12-15. Serverlar navbat bilan ishlaydi.
"""
import html
import json
import os
import re
import subprocess
import sys
import time
import urllib.request

HERE = os.path.dirname(os.path.abspath(__file__))
TESTS = {"json": "/json", "1 so'rov": "/db", "20 so'rov": "/queries?n=20", "fortunes": "/fortunes", "20 yangilash": "/updates?n=20",
         # 20 ta o'qish va bitta ommaviy yozish: Laravel `upsert`, Django `bulk_update`, Astra `update_all`.
         "20 ommaviy": "/bulk?n=20"}
DJ = ["astra-django"]
OCTANE = "astra-octane php artisan octane:start --server=frankenphp --host=127.0.0.1 --port=8101 --admin-port=2101 --max-requests=100000000 --log-level=error".split()
SERVERS = {
    # Ishchilar soni: protsessorga bog'liq testlarda 8, bazani ko'p kutadiganlarida 32 tezroq. Ikkalasi ham o'lchanadi.
    "laravel-octane-8": (8101, OCTANE + ["--workers=8"]),
    "laravel-octane-32": (8101, OCTANE + ["--workers=32"]),
    "laravel-fpm": (8102, ["astra-fpm"]),
    "django-gunicorn": (8103, DJ + "gunicorn hello.wsgi -b 127.0.0.1:8103 -w 16 -k gthread --threads 4 --keep-alive 75 --backlog 4096 --log-level error".split()),
    "django-uvicorn": (8104, ["-e", "ASYNC=1", "-e", "POOL=8"] + DJ + "uvicorn hello.asgi:application --host 127.0.0.1 --port 8104 --workers 8 --loop uvloop --http httptools --no-access-log --log-level error".split()),
    "raven-web": (8105, ["astra-raven"]),
    "astra": (8106, ["astra-bench"]),
}
LEVELS = (64, 256)
SECONDS = int(os.environ.get("SECONDS_EACH", "3"))


def sh(*a, check=True):
    r = subprocess.run(a, capture_output=True, text=True)
    if check and r.returncode:
        sys.exit(f"{' '.join(a)}\n{r.stdout}{r.stderr}")
    return r.stdout


def up(name, cpus, *args):
    sh("docker", "rm", "-f", name, check=False)
    sh("docker", "run", "-d", "--name", name, "--network", "host", "--cpuset-cpus", cpus, "--ulimit", "nofile=65535:65535", *args)


def get(port, path):
    with urllib.request.urlopen(f"http://127.0.0.1:{port}{path}", timeout=10) as r:
        return r.read().decode()


def wait(port, path):
    for _ in range(100):
        try:
            return get(port, path)
        except OSError:
            time.sleep(0.2)
    sys.exit(f"{port} javob bermadi")


def verify(name, test, body):
    """Server haqiqatan to'liq ish bajaryaptimi."""
    if test == "fortunes":
        rows = re.findall(r"<tr><td>(\d+)</td><td>(.*?)</td></tr>", body)
        texts = [html.unescape(t) for _, t in rows]
        ok = len(rows) == 13 and texts == sorted(texts) and "<script>" not in body
    else:
        d = json.loads(body)
        if test == "json":
            ok = d == {"message": "Hello, World!"}
        else:
            rows = d if isinstance(d, list) else [d]
            ok = len(rows) == (1 if test == "1 so'rov" else 20) and all(set(r) == {"id", "randomnumber"} for r in rows)
            ok = ok and (test != "20 ommaviy" or len({r["id"] for r in rows}) == 20)
    if not ok:
        sys.exit(f"{name} / {test}: noto'g'ri javob: {body[:300]}")


def load(port, path, conns, seconds):
    out = sh("docker", "run", "--rm", "--network", "host", "--cpuset-cpus", "12-15", "--ulimit", "nofile=65535:65535",
             "astra-wrk", "-t4", f"-c{conns}", f"-d{seconds}s", "--latency", f"http://127.0.0.1:{port}{path}")
    bad = re.search(r"Non-2xx.*?(\d+)", out)
    errs = re.search(r"Socket errors: connect (\d+), read (\d+), write (\d+), timeout (\d+)", out)
    fail = (int(bad[1]) if bad else 0) + (sum(map(int, errs.groups())) if errs else 0)
    return float(re.search(r"Requests/sec:\s+([\d.]+)", out)[1]), re.search(r"99%\s+(\S+)", out)[1], fail


def main():
    names = sys.argv[1:] or list(SERVERS)
    up("astra-pg", "8-11", "--shm-size", "512m", "-e", "POSTGRES_USER=bench", "-e", "POSTGRES_PASSWORD=bench", "-e", "POSTGRES_DB=bench",
       "-v", f"{HERE}/db/init.sql:/docker-entrypoint-initdb.d/init.sql:ro", "postgres:18", "-c", "port=5433", "-c", "listen_addresses=127.0.0.1",
       "-c", "max_connections=300", "-c", "shared_buffers=512MB", "-c", "synchronous_commit=off")
    try:
        for _ in range(150):
            r = subprocess.run(["docker", "exec", "astra-pg", "psql", "-h", "127.0.0.1", "-p", "5433", "-U", "bench", "-tc", "select count(*) from fortune"],
                               capture_output=True, text=True)
            if r.stdout.strip() == "12":
                break
            time.sleep(0.2)
        else:
            sys.exit("PostgreSQL tayyor bo'lmadi")
        res = {}
        for name in names:
            port, args = SERVERS[name]
            up("astra-app", "0-7", *args)
            wait(port, "/json")
            for test, path in TESTS.items():
                verify(name, test, get(port, path))
                load(port, path, 64, 1)
                best = max(load(port, path, c, SECONDS) for c in LEVELS)
                res.setdefault(test, {})[name] = best
                print(f"{name:16} {test:13} {best[0]:>10.0f} so'rov/s  p99 {best[1]:>9}  xato {best[2]}", flush=True)
            sh("docker", "rm", "-f", "astra-app")
        out = os.path.join(HERE, "results.json")
        old = json.load(open(out)) if os.path.exists(out) else {}
        for t, r in res.items():
            old.setdefault(t, {}).update(r)
        json.dump(old, open(out, "w"), ensure_ascii=False, indent=1)
    finally:
        sh("docker", "rm", "-f", "astra-app", check=False)
        sh("docker", "rm", "-f", "-v", "astra-pg", check=False)


if __name__ == "__main__":
    main()
