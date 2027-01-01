# AI yordamchilar uchun qo'llanma

Bu loyiha Raven tilida, Astra framework'ida yozilgan. Raven yangi til: sintaksisini boshqa tildan taxmin qilmang, shu yerdan va qo'shni fayllardan oling. Framework manbasi `vendor/astra/` da, metod imzosi kerak bo'lsa, o'sha yerdan qidiring (`grep -n "^fn" vendor/astra/orm.rv`).

## Buyruqlar

| Buyruq | Vazifasi |
|---|---|
| `astra serve` | ishga tushirish, kod o'zgarsa o'zi yangilanadi |
| `astra test [nom]` | `tests/main.rv`, har test alohida tranzaksiyada |
| `raven check main.rv` | tiplarni tekshirish, eng tez javob |
| `raven fmt .` | formatlash |
| `astra make:model Note title:str body:text user_id:ref --api` | model, `--api` bilan JSON handler ham |
| `astra make:handler about`, `astra make:job send_report` | sahifa va fondagi ish |
| `astra make:migration`, `astra migrate`, `astra status` | modellardagi farqdan migratsiya, uni bazaga qo'llash, holati |
| `astra routes` | hamma yo'l |
| `astra make:client ts [FAYL]` | API uchun tipli TypeScript mijoz |

Ish tugadi deyishdan oldin: `raven fmt .`, `raven check main.rv`, `astra test`.

## Tuzilishi

- `main.rv`: kirish nuqtasi. `site.rv`: hamma qism yig'iladigan joy, yangi modulning `add` funksiyasi shu yerda chaqiriladi (`make:...` o'zi qo'shadi).
- `models/`: struct, jadval va qoidalar. `handlers/`: yo'llar. `jobs/`: fondagi ishlar. `templates/`, `static/`, `tests/main.rv`.
- `migrations/`: `make:migration` yozadi, qo'lda yozilmaydi. Qo'llangan migratsiya o'zgartirilmaydi, yangisi qo'shiladi.
- `.env`: sozlama va kalitlar, git'ga kirmaydi. Yangi sozlama `.env.example` ga ham yoziladi.
- `vendor/astra/`: o'zgartirilmaydi, `astra update` uni almashtiradi.

## Model va handler

```raven
import astra/app
import astra/check
import astra/orm
import sql
import web

struct Note {
    id: int
    title: str
    body: str
    user_id: int
    created_at: int
}

struct Input { title: str, body: str }

struct Query { page: Option[int] }

fn table(db: sql.Db) -> orm.Table[Note] { return orm.table(db, "notes") }

// Birovniki bo'lsa ham, yo'q bo'lsa ham 404.
fn mine(c: app.Ctx) -> Result[Note] { return web.found(table(c.db).eq("id", c.req.int("id")?).eq("user_id", c.user()?).first()?) }

// Ikkinchi parametr JSON yoki formadan o'qiladi, javob o'zi JSON bo'ladi.
fn create(c: app.Ctx, f: Input) -> Result[Note] {
    check.all([check.length("title", f.title.trim(), 3, 200), check.required("body", f.body)])?
    return table(c.db).create(orm.with(f, {"user_id": c.user()?}))
}

fn index(c: app.Ctx, q: Query) -> Result[orm.Page[Note]] { return table(c.db).eq("user_id", c.user()?).order("-id").page(q.page.or_else(1), 20) }

fn delete(c: app.Ctx) -> Result[void] { return table(c.db).delete(mine(c)?.id) }

fn view(c: app.Ctx) -> Result[web.Reply] { return c.page("note.html", {"note": mine(c)?}) }

fn _api(g: app.App) -> Result[app.App] {
    var x = g
    x.need_user()
    x.get_with("/notes", index)
    x.post("/notes", create)
    x.doc("Yangi yozuv", 201)
    x.delete("/notes/:id", delete)
    return ok(x)
}

fn add(a: app.App) -> Result[app.App] {
    var x = a
    x.model(table(a.db), [])
    x.page("/notes/:id", view)
    x.group("/api", _api)?
    return ok(x)
}
```

- `a.page` HTML sahifa, `a.form` HTML forma (POST), `a.get/post/put/delete` JSON, `a.get_with` manzildagi `?...` ni struct'ga o'qiydi.
- Xato: `return web.fail(403, "Mumkin emas")`. Tekshiruv xatosi 422, topilmagan yozuv 404, kirmagan odam 401 bo'lib o'zi qaytadi.
- Shablonda `{{ x }}` ekranlanadi: `{% for n in notes %}...{% end %}`, `{% if x %}...{% else %}...{% end %}`.

## Raven sintaksisi

```raven
struct Item { name: str, price: int, tag: Option[str] }

enum Size { small, large }

fn label(s: Size) -> str {
    return match s {
        small => "kichik"
        large => "katta"
    }
}

fn first(all: List[Item]) -> Result[Item] {
    if all.len == 0 { return err("bo'sh") }
    return ok(all[0])
}

fn total(all: List[Item]) -> int {
    var sum = 0
    for x in all { sum += x.price }
    return sum
}

fn main() -> Result[void] {
    let all = [Item(name: "Non", price: 4000, tag: none), Item(name: "Suv", price: 2000, tag: some("yangi"))]
    let cheap = all.filter(fn(x) => x.price < 3000)
    match all[0].tag {
        some(t) => print(t)
        none => print("belgisi yo'q")
    }
    var names: List[str] = []
    for i, x in all { names.push("{i + 1}. {x.name}") }
    print(names.join(", "), first(cheap)?.name, total(all), label(Size.small))
    return ok()
}
```

## Ko'p uchraydigan xatolar

- `;`, `null`, `try/catch`, `class`, `async`, `x ? a : b`, `&&`, `||`, `!x` yo'q. O'rniga: yangi qator, `Option`, `Result` va `?`, struct, oddiy funksiya, `if x { a } else { b }`, `and`, `or`, `not`.
- Hamma narsa nusxa: `var b = a` dan keyin `b` ni o'zgartirish `a` ga ta'sir qilmaydi. Closure ham nusxa oladi, tashqi o'zgaruvchini o'zgartira olmaydi: yig'ish uchun `for`.
- `inout` parametr `&x` bilan beriladi: `c.login(id, &rep)?`. O'zgaradigan qiymat `var` bo'lsin.
- Qiymat beradigan `if` va `match` shoxida bitta ifoda turadi, `return` yozilmaydi.
- Matn ichida `{x}` qiymat qo'yadi, qavsning o'zi kerak bo'lsa `\{`. `"a" + 1` emas, `"a{1}"`.
- `Result` tashlab ketilmaydi: `f()?` yoki `let _ = f()`. Bo'sh `[]`, `{}`, `none` ga tip yoziladi.
- `_` bilan boshlangan nom faqat o'z modulida ko'rinadi. Import qilingan nom modul nomi bilan yoziladi: `user.table(c.db)`.
- Pul `float` emas: butun son yoki `astra/decimal`.

## Xavfsizlik

- Yozuvni `id` bo'yicha olganda egasini ham tekshiring (`mine` yoki `c.may`): `find` ning o'zi egasini bilmaydi.
- SQL'ga qiymat faqat `?` orqali beriladi: `db.query("select * from notes where id = ?", [id])`. Matnga `{id}` qo'ymang.
- Foydalanuvchi bergan manzilga `http.safe` bilan boring: u ichki tarmoq manzillarini to'sadi.
- Kirishning yangi yo'li `account.enter` orqali o'tsin, aks holda ikki bosqichli kirish aylanib o'tiladi.
- Parol, kalit va `.env` mazmuni kodga, logga va javobga yozilmaydi.
