# Boshlash

Kerak: Linux, C kompilyatori (gcc yoki clang) va [Raven](https://github.com/Xojiakmal/RavenLanguage).

```sh
git clone https://github.com/Xojiakmal/AstraFramework.git
cd AstraFramework && sh install.sh

astra new blog
cd blog
astra migrate
astra serve
```

`http://localhost:8000` da tayyor sayt ochiladi: ro'yxatdan o'tish, kirish va parolni tiklash ishlaydi, API hujjati `/docs` da. Kod o'zgarsa, `astra serve` dasturni o'zi qayta yig'adi.

## Loyiha tuzilishi

| Joy | Nima |
|---|---|
| `main.rv` | dastur boshi, odatda tegilmaydi |
| `site.rv` | sozlamalar va hamma qismlar ro'yxati |
| `models/` | jadvallar |
| `handlers/` | sahifalar va API |
| `jobs/` | fonda bajariladigan ishlar |
| `templates/`, `static/` | HTML shablonlar va CSS, rasm, JS |
| `migrations/` | bazadagi o'zgarishlar tarixi |
| `tests/main.rv` | testlar |
| `vendor/astra/` | framework nusxasi, `astra update` yangilaydi |
| `.env` | shu kompyuter sozlamalari, git'ga kirmaydi |

Har bir modulda `add(a)` funksiyasi bor: u o'z yo'llari, jadvali yoki ishini ilovaga qo'shadi. `site.rv` ularni birma-bir chaqiradi, `astra make:...` yangisini o'zi yozib qo'yadi.

## Birinchi jadval va API

```sh
astra make:model Post title:str body:text user_id:ref --api
astra make:migration
astra migrate
astra test
```

Birinchi buyruq `models/post.rv` va `/api/posts` yo'llarini yozadi: o'qish hammaga ochiq, yozish kirganlarga, o'zgartirish faqat egasiga. Ikkinchisi struct'dagi o'zgarishni migratsiya fayliga aylantiradi, uchinchisi uni bazada bajaradi.

Maydon turlari: `str`, `text`, `int`, `float`, `bool`, `day` (`2027-01-31`), `ref`. Oxiriga `:null`, `:unique`, `:index` qo'shiladi.

To'liq namuna: [examples/blog](../examples/blog). Unda sayt, JSON API, izoh haqida xat va haftalik xat bor.

## Buyruqlar

| Buyruq | Vazifasi |
|---|---|
| `astra serve` | server |
| `astra test [so'z]` | testlar, so'z berilsa nomida shu so'z borlari |
| `astra make:model`, `make:handler`, `make:job` | tayyor fayl |
| `astra make:migration [nom] [--yes] [--empty]` | migratsiya yozish; `--yes` savollarga rozi bo'ladi, `--empty` qo'lda SQL yozish uchun |
| `astra migrate`, `rollback`, `status` | migratsiyani bajarish, qaytarish, holati |
| `astra seed [SON]` | `a.seed` bilan yozilgan sinov ma'lumoti; son berilsa, har safar bir xil |
| `astra work [--queue a,b] [--threads N] [--limit SONIYA] [--once]` | navbat va jadval ishchisi |
| `astra failed`, `retry ID\|all`, `forget ID\|all` | muvaffaqiyatsiz ishlar |
| `astra schedule`, `astra routes` | jadvaldagi ishlar va yo'llar ro'yxati |
| `astra build [-o FAYL]` | serverga qo'yiladigan dastur |
| `astra key` | `.env` ga yangi `APP_KEY` yozish |
| `astra update [--force]` | loyihadagi framework'ni yangilash. `vendor/astra` qo'lda o'zgartirilgan yoki o'rnatilgan versiya eskiroq bo'lsa to'xtaydi, `--force` baribir almashtiradi |

## Sozlamalar

Qiymat avval muhit o'zgaruvchisidan, keyin `.env` dan olinadi.

| Nom | Boshlang'ich | Izoh |
|---|---|---|
| `DATABASE_URL` | `sqlite:app.db` | yoki `postgres://ism:parol@host/baza`, `mysql://ism:parol@host/baza` |
| `DATABASE_POOL` | avtomatik | bazaga ulanishlar soni |
| `HOST`, `PORT` | `127.0.0.1`, `8000` | |
| `WORKERS` | yadrolarga qarab | so'rov bajaradigan oqimlar |
| `APP_KEY` | `astra new` yozadi | imzo va shifr kaliti, kamida 32 belgi. Yo'q bo'lsa `astra key` |
| `LOG` | `text` | `json` log yig'uvchi dastur uchun |
| `METRICS_TOKEN` | | `/metrics` kaliti, [Kuzatuv](serverga.md#kuzatuv) |
| `ZONE` | `0` | UTC'dan farq, soatda. Yozgi vaqtga o'tish hisobga olinmaydi |
| `CACHE` | `memory` | bir necha server bo'lsa `database` |
| `CHANNELS` | `memory` | real vaqt xabarlari hamma serverga yetishi uchun `database` |
| `LIMITS` | `memory` | so'rov cheklovlari hamma serverga umumiy bo'lishi uchun `database` |
| `APP_NAME`, `APP_URL` | | hujjatdagi nom va xatlardagi havolalar boshi |
| `MAIL_URL`, `MAIL_FROM`, `MAIL_USER`, `MAIL_PASSWORD`, `MAIL_TLS` | | [Email](fon.md#email) |

O'zingiznikini ham qo'shsa bo'ladi: handler'da `c.env("NOM")?`.
