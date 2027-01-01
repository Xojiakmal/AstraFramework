# Testlar

```raven
import astra/test
import models/user
import site

fn main() -> Result[void] { return test.run(site.build, [test.case("yopiq sahifa", closed), test.case("API", api)]) }

fn closed(t: test.Client) -> Result[void] {
    test.status(t.page("/posts/new")?, 303)?
    let ali = user.table(t.db).create({"name": "Ali", "email": "ali@sayt.uz"})?
    return test.status(t.as_user(ali.id)?.page("/posts/new")?, 200)
}

fn api(t: test.Client) -> Result[void] {
    test.status(t.post("/api/posts", {"title": "Salom", "body": "Matn"})?, 401)?
    return test.has(t.get("/api/posts")?, "\"total\":0")
}
```

`astra test` tarmoqsiz ishlaydi: so'rov to'g'ridan-to'g'ri ilovaga boradi. Har test tranzaksiya ichida bajariladi va bekor qilinadi, shuning uchun bir-biriga xalaqit bermaydi.

| Chaqiruv | Vazifasi |
|---|---|
| `t.get post put patch delete` | JSON so'rov |
| `t.page(yo'l)`, `t.form(yo'l, maydonlar)` | brauzerdek so'rov |
| `t.as_user(id)?` | shu odam nomidan yuboradigan yangi mijoz |
| `t.keep(javob)` | javobdagi cookie'lar bilan davom etadigan mijoz |
| `t.work("default")?` | navbatdagi ishlarni bajaradi, sonini qaytaradi |
| `t.mails()?` | yuborilgan xatlar |
| `test.that equal status has` | tekshiruvlar |

Baza odatda xotiradagi SQLite. Serverdagi bazani ham sinash uchun **alohida bo'sh baza** bering: `TEST_DATABASE_URL=postgres://... astra test`.
