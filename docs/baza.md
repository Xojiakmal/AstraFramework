# Baza

SQLite, PostgreSQL va MySQL/MariaDB bir xil kod bilan ishlaydi, farqi faqat `DATABASE_URL` da.

## Model

```raven
import astra/app
import astra/migrate
import astra/orm
import sql

struct Product {
    id: int
    name: str
    about: str
    price: int
    shop_id: Option[int]
    created_at: int
}

fn table(db: sql.Db) -> orm.Table[Product] { return orm.table(db, "products") }

fn add(a: app.App) -> Result[app.App] {
    var x = a
    x.model(table(a.db), [migrate.long("about"), migrate.unique("name"), migrate.index("price,id")])
    return ok(x)
}
```

Struct maydonlari jadval ustunlari, `Option` bo'lsa `null` mumkin. `created_at` va `updated_at` (Unix soniyasi) o'zi to'ldiriladi.

Qoidalar: `unique("a,b")`, `index("a")`, `key("a,b")` (`id` siz jadval), `long("matn")`, `size("nom", 50)`. Bog'lanishlar: `refs("shop_id", "shops")` bog'langan qatorni o'chirtirmaydi, `cascade` birga o'chiradi, `nullify` ustunni `null` qiladi.

`str` ustuni MySQL'da 255 belgigacha: uzun matnga `long` yozing.

## So'rovlar

```raven
import models/post
import models/user
import sql

fn samples(db: sql.Db, me: int) -> Result[void] {
    let posts = post.table(db)
    // O'qish
    let one = posts.find(1)?
    let mine = posts.eq("user_id", me).order("-id").limit(10).all()?
    let some = posts.any("id", [1, 2, 3]).count()?
    let found = posts.search(["title", "body"], "raven").page(1, 20)?
    let fresh = posts.where("created_at > ? and user_id <> ?", [1700000000, me]).first()?

    // Yozish
    let p = posts.create({"title": "Salom", "body": "Matn", "user_id": me})?
    posts.update(p.id, {"title": "Yangi"})?
    posts.eq("user_id", me).set({"title": "Hammasi"})?
    posts.delete(p.id)?

    // Bog'langan yozuvlar: nechta maqola bo'lsa ham, bitta so'rov.
    let authors = user.table(db).load(mine, fn(x: post.Post) -> int { return x.user_id })?
    for x in mine { print("{x.title}: {authors[x.user_id].name}") }
    print("{one.id} {some} {found.total} {fresh.is_some()}")
    return ok()
}
```

| Metod | Vazifasi |
|---|---|
| `where eq any search order limit skip` | shart qo'shadi, bazaga hali bormaydi |
| `all first find count exists page` | o'qiydi; `find` topmasa 404 |
| `create create_all update delete` | bitta yoki ko'p qator |
| `set remove increment` | shartga mos hamma qator; shartsiz chaqirilsa xato |
| `load load_many load_through` | bittaga, ko'pga va oraliq jadval orqali bog'langan yozuvlar |

Yashirin so'rov yo'q: bog'langan yozuv faqat `load...` chaqirilganda o'qiladi.

`eq` va `any` qiymat turini maydon bilan solishtiradi. `where` esa tekshirmaydi: unda qiymatni to'g'ri turda bering (MySQL'da `matn = 0` kutilmagan qatorlarga ham mos keladi). Foydalanuvchi yozgan qiymatni hech qachon shart matniga qo'shmang, faqat `?` orqali bering.

Murakkab so'rov uchun SQL'ning o'zi: `let rows: List[Hot] = db.select("select ...", [qiymatlar])?`.

## Tranzaksiya

```raven
import models/post
import sql

fn move_all(db: sql.Db, from: int, to: int) -> Result[void] {
    return db.tx(fn(d: sql.Db, n: int) -> Result[void] {
        post.table(d).eq("user_id", from).set({"user_id": n})?
        d.exec("delete from users where id = ?", [from])?
        return ok()
    }, to)
}
```

Funksiya `err` qaytarsa, hammasi bekor bo'ladi. Ichida tashqaridagi `db` emas, berilgan `d` ishlatiladi. Ichma-ich `tx` ham mumkin.

## Migratsiya

1. Struct yoki qoidani o'zgartiring.
2. `astra make:migration`: farqni topib, `migrations/` ga yozadi. Ustun yo'qolib, yangisi paydo bo'lsa, nomi almashganmi deb so'raydi; ma'lumot o'chadigan qadamda ham tasdiq so'raydi.
3. Faylni ko'rib, git'ga qo'shing.
4. `astra migrate`.

`astra rollback` oxirgi `migrate` ni qaytaradi: tuzilish tiklanadi, lekin o'chirilgan ustundagi ma'lumot qaytmaydi. O'z SQL'ingiz uchun `astra make:migration nom --empty`. Testlar modellar migratsiyadan farq qilsa, ishlamaydi.

## Qaysi baza

Bitta serverda SQLite yetadi. Yozish ko'p yoki server bir nechta bo'lsa, PostgreSQL yoki MySQL. Juda eski SQLite'da bitta fayldan parallel o'qish bo'lmaydi, so'rovlar navbat bilan ishlaydi.
