# Yo'llar, sahifalar va API

## JSON API

Handler oddiy funksiya. Unga kelgan ma'lumot struct bo'lib keladi, qaytargani JSON bo'lib ketadi, OpenAPI hujjati ham shu turlardan yoziladi.

```raven
import astra/app
import astra/check
import astra/orm
import models/post

struct Query { page: Option[int] }

struct Input { title: str, body: str }

// GET /api/posts?page=2
fn index(c: app.Ctx, q: Query) -> Result[orm.Page[post.Post]] { return post.table(c.db).order("-id").page(q.page.or_else(1), 20) }

// GET /api/posts/5
fn show(c: app.Ctx) -> Result[post.Post] { return post.table(c.db).find(c.req.int("id")?) }

// POST /api/posts
fn create(c: app.Ctx, f: Input) -> Result[post.Post] {
    check.all([check.length("title", f.title, 3, 200), check.required("body", f.body)])?
    return post.table(c.db).create(orm.with(f, {"user_id": c.user()?}))
}

fn add(a: app.App) -> Result[app.App] {
    var x = a
    x.get_with("/api/posts", index)
    x.get("/api/posts/:id", show)
    x.post("/api/posts", create)
    x.doc("Yangi maqola", 201)
    return ok(x)
}
```

| Metod | Handler | Javob |
|---|---|---|
| `get` | `fn(c) -> Result[T]` | JSON |
| `get_with` | `fn(c, q) -> Result[T]`, `q` manzildagi `?a=1` dan | JSON |
| `post`, `put`, `patch` | `fn(c, f) -> Result[T]`, `f` JSON yoki formadan | JSON |
| `delete` | `fn(c) -> Result[void]` | 204 |
| `action` | `fn(c, f) -> Result[void]` | 204 |
| `page` | `fn(c) -> Result[web.Reply]` | HTML, GET |
| `form` | `fn(c, f) -> Result[web.Reply]` | HTML formadan POST |
| `route(metod, yo'l, f)` | `fn(c) -> Result[web.Reply]` | fayl yuklash, webhook va boshqa holatlar |

`a.doc(izoh, kod)` oxirgi yo'lning hujjatdagi izohi va javob kodini belgilaydi.

`c.req` so'rovning o'zi: `int("id")`, `arg("nom")`, `header`, `cookie`, `file("rasm")`, `ip`, `body`. To'liq ro'yxat Raven'ning `web` moduli hujjatida.

## Tekshirish

`check.all([...])?` hamma xatoni birdan yig'adi va 422 qaytaradi: `{"error": ..., "fields": {"title": "Kamida 3 ta belgi bo'lsin"}}`.

Tayyorlari: `required`, `length`, `range`, `one_of`, `email`, `url`, `day`, `number`, `matches` (naqsh). O'z shartingiz: `check.that("end", p.end > p.start, "Tugashi boshlanishidan keyin bo'lsin")`.

```raven
import astra/app
import astra/check
import models/user

struct Address { city: str }

struct Item { count: int }

struct Order { email: str, phone: str, address: Address, items: List[Item] }

fn rules(c: app.Ctx, f: Order) -> Result[void] {
    return check.all([
        check.email("email", f.email),
        // O'z xabaringiz.
        check.matches("phone", f.phone, """\+998\d{9}""").say("Telefon +998 bilan yozilsin"),
        // Bazaga qarab: bor yoki hali yo'q.
        check.exists("email", user.table(c.db).eq("email", f.email))?
    ] + check.inside("address", [check.required("city", f.address.city)]) + check.each("items", f.items, fn(x: Item) -> List[check.Check] { return [check.range("count", x.count, 1, 99)] }))
}
```

Ichki maydon xatosi `address.city`, ro'yxatniki `items.0.count` nomi bilan keladi. `check.unique` qiymat band emasligini tekshiradi, lekin ikki parallel so'rovdan faqat bazadagi `migrate.unique` saqlaydi: u 409 qaytaradi.

### Xabarlar tili

`a.langs = ["uz", "ru", "en"]` yozilsa, framework xabarlari brauzer so'ragan tilda chiqadi, birinchisi asosiy til. Middleware'da `lang.set("ru")` tanlovni almashtiradi (`astra/lang`), shablonda joriy til `lang` nomi bilan ko'rinadi. O'zingiz yozgan xabarlar tarjima qilinmaydi: ular uchun `lang.current()` ga qarang.

## Sahifa va forma

```raven
import astra/app
import astra/check
import astra/orm
import models/post
import web

struct Form { title: str, body: str }

fn blank(c: app.Ctx) -> Result[web.Reply] { return c.form("posts/form.html", {}, {}) }

fn save(c: app.Ctx, f: Form) -> Result[web.Reply] {
    let wrong = check.errors([check.length("title", f.title, 3, 200)])
    if wrong.len > 0 { return c.form("posts/form.html", f, wrong) }
    let p = post.table(c.db).create(orm.with(f, {"user_id": c.user()?}))?
    return web.redirect("/posts/{p.id}")
}

fn add(a: app.App) -> Result[app.App] {
    var x = a
    x.page("/posts/new", blank)
    x.form("/posts/new", save)
    return ok(x)
}
```

`c.page(shablon, qiymatlar)` shablonni chiqaradi, `c.form(shablon, old, errors)` esa unga yozilgan qiymatlar va xatolarni ham beradi:

```html
{% extends "base.html" %}
{% block main %}
<form method="post">
<input name="title" value="{% if old.title %}{{ old.title }}{% end %}">
{% if errors.title %}<small>{{ errors.title }}</small>{% end %}
<button>Saqlash</button>
</form>
{% end %}
```

`{{ x }}` HTML belgilarini zararsizlantiradi, `{{ x | raw }}` esa yo'q: uni foydalanuvchi yozgan matnga ishlatmang. Boshqa saytdan yuborilgan formalar o'zi rad etiladi, alohida CSRF maydoni kerak emas.

## Guruh va middleware

```raven
import astra/app
import models/user
import web

fn seen(c: app.Ctx, next: fn(app.Ctx) -> Result[web.Reply]) -> Result[web.Reply] {
    var x = c
    // Shablonlarda {{ brand }} bo'lib ko'rinadi.
    x.vars["brand"] = "Astra"
    var rep = next(x)?
    rep.headers["X-Frame-Options"] = "DENY"
    return ok(rep)
}

fn stats(c: app.Ctx) -> Result[Map[str, int]] { return ok({"users": user.table(c.db).count()?}) }

fn admin(g: app.App) -> Result[app.App] {
    var x = g
    x.need("admin")
    x.get("/stats", stats)
    return ok(x)
}

fn add(a: app.App) -> Result[app.App] {
    var x = a
    x.use(seen)
    x.group("/admin", admin)?
    return ok(x)
}
```

Guruhdagi `use`, `need_user()` va `need("rol")` faqat shu guruh yo'llariga ta'sir qiladi.

## Xatolar

Handler `err` qaytarsa, kodi javob kodiga aylanadi: `web.fail(403, "Ruxsat yo'q")`, `web.found(x)?` (yo'q bo'lsa 404). Kodsiz xato va dastur ichidagi panic 500 beradi: matni faqat logga yoziladi, mijozga ko'rinmaydi. API JSON oladi, brauzer esa `a.error_view` shablonini. Kirmagan odam `a.login` sahifasiga o'tkaziladi va kirgach qaytib keladi.

## WebSocket

```raven
import astra/app
import web

fn chat(c: app.Ctx, s: web.Socket) -> Result[void] {
    c.user()?
    s.join("chat")
    while true {
        match s.recv() {
            some(text) => web.publish("chat", text)
            none => return ok()
        }
    }
    return ok()
}

fn add(a: app.App) -> Result[app.App] {
    var x = a
    x.ws("/chat", chat)
    return ok(x)
}
```

`web.publish` faqat shu jarayondagi ulanishlarga yetadi, bir necha server bo'lsa umumiy vositachi kerak.

## Hujjat

`a.docs("/docs")` hamma JSON yo'lini ko'rsatadigan va shu yerdan sinab ko'radigan sahifani ochadi, `/docs/openapi.json` boshqa dasturlar uchun. Yangi loyihada u faqat `astra serve` da ochiq (`if a.dev`). Serverda ochib, lekin yopiq qilish uchun uni `need_user()` li guruh ichida chaqiring.
