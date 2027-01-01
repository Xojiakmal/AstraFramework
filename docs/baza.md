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

### Kun va pul

Tug'ilgan kun kabi soatsiz sana: maydon `born: str`, qoidasi `migrate.day("born")`. Kodda `"2027-01-31"`, bazada `date` ustuni (SQLite'da matn). Foydalanuvchidan kelganini `check.day` bilan tekshiring. `astra/date` da `today shift days is_day` bor. Aniq vaqt esa Unix soniyasi bo'lib, `int` da saqlanadi.

Pulni `float` da saqlamang, yig'indi siljiydi. Eng kichik birligida `int` ishlating:

```raven
import astra/check
import astra/decimal

fn total(text: str) -> Result[str] {
    check.all([check.number("price", text, 2)])?
    let price = decimal.parse(text, 2).unwrap()
    let tax = decimal.share(price, 12, 100)
    // "12.50" -> 1250, soliq bilan "14.00"
    return ok(decimal.format(price + tax, 2))
}
```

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
| `update_all` | har xil qiymatli ko'p qator, bitta so'rovda |
| `upsert` | bor bo'lsa yangilaydi, yo'q bo'lsa qo'shadi |
| `sum avg min max group` | bazaning o'zida hisoblash |
| `after` | belgi (cursor) bo'yicha sahifa |
| `lock` | tranzaksiya tugaguncha qatorlarni band qiladi |
| `set remove increment` | shartga mos hamma qator; shartsiz chaqirilsa xato |
| `load load_many load_through` | bittaga, ko'pga va oraliq jadval orqali bog'langan yozuvlar |

Yashirin so'rov yo'q: bog'langan yozuv faqat `load...` chaqirilganda o'qiladi.

`eq` va `any` qiymat turini maydon bilan solishtiradi. `where` esa tekshirmaydi: unda qiymatni to'g'ri turda bering (MySQL'da `matn = 0` kutilmagan qatorlarga ham mos keladi). Foydalanuvchi yozgan qiymatni hech qachon shart matniga qo'shmang, faqat `?` orqali bering.

Murakkab so'rov uchun SQL'ning o'zi: `let rows: List[Hot] = db.select("select ...", [qiymatlar])?`.

### Ko'p qator va hisob-kitob

```raven
import astra/orm
import json
import models/post
import sql

struct Writer { user_id: int, n: int, last: int }

fn bulk(db: sql.Db, cursor: str) -> Result[void] {
    let posts = post.table(db)
    var changes: List[json.Json] = []
    for p in posts.limit(100).all()? { changes.push({"id": p.id, "title": p.title.trim()}) }
    posts.update_all(changes)?

    let top: List[Writer] = posts.limit(10).group("user_id", {"n": "count", "last": "max created_at"})?
    for w in top { print("{w.user_id}: {w.n}") }

    // Birinchi sahifada `cursor` bo'sh. Yangi yozuv qo'shilsa ham, sahifalar siljimaydi va oxirgisi ham tez ochiladi.
    let part = posts.order("-created_at").after(cursor, 20)?
    print("{part.items.len} {part.next.or_else("oxiri")}")

    // Ko'pga-ko'p jadval: bog'lanishlar aynan shu ro'yxat bo'lib qoladi.
    let change = orm.pivot(db, "post_tags", "post_id", "tag_id").sync(1, [3, 5])?
    print("{change.added} {change.removed}")
    return ok()
}
```

`upsert(rows, "sku", "price,title")` ikkinchi argumentdagi ustunlar bo'yicha takrorni topadi (unda `migrate.unique` bo'lishi kerak) va uchinchisidagilarni yangilaydi. `lock()` faqat tranzaksiya ichida ishlaydi: o'qib, tekshirib, keyin yozadigan joyda (masalan, balans) ikki so'rov bir-birini bosib ketmaydi.

### Yumshoq o'chirish

Struct'ga `deleted_at: Option[int]` qo'shib, jadvalni `orm.table(db, "posts").soft()` bilan oching. Shunda `delete` va `remove` qatorni o'chirmay belgilaydi, so'rovlar uni ko'rmaydi. `trashed()` faqat o'chirilganlar, `with_trashed()` hammasi, `restore()` qaytaradi, `erase()` butunlay o'chiradi. Takrorlanmas ustunda o'chirilgan qator qiymatni band qilib turadi.

### Sinov ma'lumoti

```raven
import astra/app
import astra/seed
import models/user
import sql

fn add(a: app.App) -> Result[app.App] {
    var x = a
    x.seed(fn(db: sql.Db) -> Result[void] {
        for i in 0..20 { user.table(db).create({"name": seed.name(), "email": seed.email()})? }
        return ok()
    })
    return ok(x)
}
```

`astra seed` hamma shunday funksiyani bitta tranzaksiyada bajaradi. `seed` da `name email phone words text time` bor. Buyruq `DATABASE_URL` dagi bazaga yozadi: haqiqiy bazada ishlatmang.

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
