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

## Kuzatuv

Yangi loyihada `a.watch()` yoqilgan:

| Manzil | Javob |
|---|---|
| `/health` | jarayon tirik bo'lsa 200 |
| `/ready` | baza javob bersa va migratsiyalar bajarilgan bo'lsa 200, aks holda 503. Sababi faqat logda |
| `/metrics` | Prometheus matni. `METRICS_TOKEN` (kamida 16 belgi) berilmasa yoki noto'g'ri bo'lsa 404 |

Prometheus sozlamasi:

```yaml
scrape_configs:
  - job_name: blog
    authorization: { credentials: TOKEN }
    static_configs: [{ targets: ["127.0.0.1:8000"] }]
```

- Har javobda `X-Request-Id` bor, shu so'rovning log qatorlarida ham o'sha raqam turadi. `LOG=json` har qatorni JSON qiladi.
- 500 ms dan uzoq SQL logga yoziladi. Chegara: `a.slow_sql`. `astra serve` bitta so'rovda ko'p takrorlangan SQL'ni ham aytadi: odatda `with` unutilgan bo'ladi.
- Xato sahifasida sabab, SQL va sarlavhalar faqat `astra serve` da va faqat shu kompyuterdan ko'rinadi.

## Brauzer himoyasi

`a.csp = app.CSP` faqat o'z saytingizdagi skript va uslubga ruxsat beradi. Sahifa ichidagi `<script>` va `<style>` ga `nonce="{{ csp_nonce }}"` yozing, `onclick=` va `style=` atributlari ishlamaydi. Boshqa manzil kerak bo'lsa, qatorning o'zini yozing, `'nonce'` o'rniga har javobda yangi qiymat qo'yiladi. `a.hsts = 31536000` brauzerga bir yil faqat HTTPS bilan kirishni aytadi, HTTP'da yuborilmaydi.

Foydalanuvchi bergan manzilga so'rov yuborsangiz (webhook, rasm havolasi), `http.request` emas, `http.safe` ishlating: u ichki tarmoqqa ulanmaydi.

## Tekshiruv ro'yxati

- `APP_KEY` bor (`astra key` yozadi) va nusxasi xavfsiz joyda.

- `APP_URL` haqiqiy manzil: xatlardagi havolalar shundan boshlanadi.
- `MAIL_URL` `log` emas.
- `.env` ni faqat dastur foydalanuvchisi o'qiydi: `chmod 600 .env`.
- Baza nusxasi olinadi. SQLite uchun faylni oddiy ko'chirish yetmaydi: `sqlite3 app.db ".backup nusxa.db"`.
- `STORAGE=local` bo'lsa, `storage/` papkasining ham nusxasi olinadi.
- Bir necha server: PostgreSQL yoki MySQL, `CACHE=database`, `CHANNELS=database` (real vaqt xabarlari) va `LIMITS=database` (so'rov cheklovlari). Ularsiz har jarayon o'zi uchun ishlaydi. Yuklangan fayllar uchun `STORAGE=s3`.
