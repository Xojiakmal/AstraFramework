# Serverga qo'yish

`astra build -o app` bitta dastur yasaydi. Serverda Raven va Astra kerak emas, faqat dastur va yonidagi `templates/`, `static/`, `migrations/` hamda `.env`. Bazaga qarab tizimda SQLite, `libpq` yoki `libmariadb` kutubxonasi bo'lsin, xat uchun `libcurl`.

Serverdagi tizim siz yig'gan tizimdan eski bo'lsa, dastur ishga tushmasligi mumkin (glibc): shu tizimning o'zida yoki Docker'da yig'ing.

## systemd

`/etc/systemd/system/blog.service`:

```ini
[Unit]
After=network-online.target
Wants=network-online.target

[Service]
User=blog
WorkingDirectory=/srv/blog
ExecStartPre=/srv/blog/app migrate
ExecStart=/srv/blog/app serve
Restart=always

[Install]
WantedBy=multi-user.target
```

`blog-work.service` ham shunday, faqat `ExecStartPre` siz va `ExecStart=/srv/blog/app work` bilan. Ikkalasini yoqish: `systemctl enable --now blog blog-work`. To'xtatilganda server ochiq so'rovlarni, ishchi boshlangan ishlarni tugatadi.

## HTTPS

Astra HTTPS'ni o'zi bermaydi, oldiga Caddy yoki nginx qo'yiladi. Caddy sertifikatni o'zi oladi:

```
blog.uz {
    reverse_proxy 127.0.0.1:8000
}
```

nginx'da `X-Forwarded-For`, `X-Forwarded-Proto` va `Host` sarlavhalarini uzating, WebSocket bo'lsa `Upgrade` ni ham. Proksi boshqa kompyuterda bo'lsa, manzilini `site.rv` da `a.proxies` ga yozing.

## Tekshiruv ro'yxati

- `APP_URL` haqiqiy manzil: xatlardagi havolalar shundan boshlanadi.
- `MAIL_URL` `log` emas.
- `.env` ni faqat dastur foydalanuvchisi o'qiydi: `chmod 600 .env`.
- Baza nusxasi olinadi. SQLite uchun faylni oddiy ko'chirish yetmaydi: `sqlite3 app.db ".backup nusxa.db"`.
- Bir necha server: PostgreSQL yoki MySQL, `CACHE=database`. So'rov cheklovlari har jarayonda alohida sanaladi.
