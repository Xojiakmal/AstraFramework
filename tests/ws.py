# Oddiy WebSocket mijozi: birinchi xabarni faylga yozadi va server yopguncha kutadi.
# curl bu ishni faqat ayrim yig'malarida qiladi. python3 ws.py HOST:PORT YO'L COOKIE FAYL
import socket
import sys

host, path, cookie, out = sys.argv[1:]
name, port = host.rsplit(":", 1)
c = socket.create_connection((name, int(port)), 20)
c.settimeout(20)
c.sendall(
    f"GET {path} HTTP/1.1\r\nHost: {host}\r\nUpgrade: websocket\r\nConnection: Upgrade\r\nCookie: {cookie}\r\n"
    "Sec-WebSocket-Key: dGhlIHNhbXBsZSBub25jZQ==\r\nSec-WebSocket-Version: 13\r\n\r\n".encode()
)
f = c.makefile("rb")
if b" 101 " not in f.readline():
    sys.exit(1)
while f.readline() not in (b"\r\n", b""):
    pass
head = f.read(2)
with open(out, "wb") as o:
    o.write(f.read(head[1]))
f.read()
