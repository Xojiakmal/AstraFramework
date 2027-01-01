<p align="center"><img src="docs/img/logo.png" alt="Astra logotipi" width="320"></p>

# Astra

[Raven](https://github.com/Xojiakmal/RavenLanguage) tili uchun to'liq veb-framework. Dastur bitta mashina kodidagi faylga yig'iladi.

```raven
import astra/app
import astra/check
import astra/orm
import models/post

struct NewPost { title: str, body: str }

fn create(c: app.Ctx, p: NewPost) -> Result[post.Post] {
    check.all([check.length("title", p.title, 3, 200)])?
    return post.table(c.db).create(orm.with(p, {"user_id": c.user()?}))
}

fn add(a: app.App) -> Result[app.App] {
    var x = a
    x.post("/api/posts", create)
    return ok(x)
}
```

Shu bitta funksiya JSON yoki formani o'qiydi, tekshiradi, bazaga yozadi, javob qaytaradi va OpenAPI hujjatida ko'rinadi.

## Ichida nima bor

- Yo'llar, middleware, shablonlar, formalar, WebSocket, oqimli javob va SSE
- Fayl yuklash, lokal papka va S3 ombori
- ORM: SQLite, PostgreSQL, MySQL/MariaDB, yashirin so'rovlarsiz; ommaviy yozish, kursorli sahifalash, yumshoq o'chirish
- Struct'dan o'zi yoziladigan migratsiyalar
- Ro'yxatdan o'tish, Google va GitHub bilan kirish, ikki bosqichli kirish, parolni tiklash, API kalitlari, rollar va ruxsat qoidalari
- CSP, imzolangan havolalar, `/health`, `/ready`, Prometheus metrikalari, sekin SQL logi
- Navbat, takrorlanadigan ishlar, email, kesh; bir necha server uchun umumiy xabar va so'rov cheklovi
- Xabarlar o'zbek, ingliz va rus tillarida
- OpenAPI hujjati, sinab ko'rish sahifasi va tipli TypeScript mijoz
- Yangi loyihada AI yordamchilar uchun `AGENTS.md`
- Tarmoqsiz, tranzaksiyadagi testlar

## Tezlik

Bir xil ilova, bitta mashina, bitta PostgreSQL, hammasi ORM orqali. So'rov/s, 2027-01-02, AMD Ryzen 7 PRO 5850U (serverga 8 oqim, bazaga 4 oqim ajratilgan):

| Test | Astra | Eng tez Laravel 13 | Eng tez Django 6.1 | Eng yaxshisidan |
|---|---:|---:|---:|---:|
| JSON | 249026 | 8257 | 15617 | 15.9 baravar |
| 1 so'rov | 71780 | 5389 | 5060 | 13.3 baravar |
| 20 so'rov | 4012 | 964 | 635 | 4.2 baravar |
| Fortunes (HTML) | 74953 | 4640 | 4112 | 16.2 baravar |
| 20 yangilash | 1611 | 463 | 333 | 3.5 baravar |
| 20 o'qish, ommaviy yozish | 3210 | 854 | 395 | 3.8 baravar |

Noutbukdagi bir martalik o'lchov. Shartlar, hamma variantlar va o'zingiz o'lchash uchun buyruqlar: [bench](bench/README.md).

## O'rnatish

Linux, C kompilyatori va Raven kerak.

```sh
git clone https://github.com/Xojiakmal/AstraFramework.git
cd AstraFramework && sh install.sh
astra new blog && cd blog && astra migrate && astra serve
```

## Hujjat

- [Boshlash](docs/boshlash.md)
- [Yo'llar, sahifalar va API](docs/yollar.md)
- [Baza](docs/baza.md)
- [Foydalanuvchi, token va rollar](docs/kirish.md)
- [Navbat, jadval, email va kesh](docs/fon.md)
- [Testlar](docs/test.md)
- [Serverga qo'yish](docs/serverga.md)
- [0.1 dan 0.2 ga o'tish](docs/yangilash.md)
- [Namuna: blog](examples/blog)

## Framework'ning o'zini sinash

```sh
sh tests/run.sh     # modullar, SQLite'da
sh tests/cli.sh     # `astra` buyrug'i boshidan oxirigacha
sh tests/docs.sh    # hujjatdagi namunalar
```
