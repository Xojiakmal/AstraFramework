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

- Yo'llar, middleware, shablonlar, formalar, WebSocket
- ORM: SQLite, PostgreSQL, MySQL/MariaDB, yashirin so'rovlarsiz
- Struct'dan o'zi yoziladigan migratsiyalar
- Ro'yxatdan o'tish, kirish, parolni tiklash, API kalitlari, rollar
- Navbat, takrorlanadigan ishlar, email, kesh
- OpenAPI hujjati va sinab ko'rish sahifasi
- Tarmoqsiz, tranzaksiyadagi testlar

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
- [Namuna: blog](examples/blog)

## Framework'ning o'zini sinash

```sh
sh tests/run.sh     # modullar, SQLite'da
sh tests/cli.sh     # `astra` buyrug'i boshidan oxirigacha
sh tests/docs.sh    # hujjatdagi namunalar
```
