# Foydalanuvchi, token va rollar

Yangi loyihada ro'yxatdan o'tish, kirish, chiqish va parolni tiklash tayyor: `handlers/account.rv`.

```raven
import astra/app
import astra/auth
import models/user
import web

struct Login { email: str, password: str }

fn enter(c: app.Ctx, f: Login) -> Result[web.Reply] {
    let id = c.attempt("users", "email", f.email.trim().lower(), f.password)?
    var rep = web.redirect(c.next("/"))?
    c.login(id, &rep)?
    return ok(rep)
}

fn me(c: app.Ctx) -> Result[user.User] { return user.table(c.db).find(c.user()?) }

// Dasturlar uchun kalit: `Authorization: Bearer KALIT`. Faqat shu yerda ko'rinadi, bazada xeshi turadi.
fn key(c: app.Ctx, f: Login) -> Result[str] { return auth.token(c.db, c.attempt("users", "email", f.email, f.password)?, "telefon", 90) }

fn promote(c: app.Ctx) -> Result[void] {
    c.need("admin")?
    return auth.grant(c.db, c.req.int("id")?, "muharrir")
}
```

| Chaqiruv | Vazifasi |
|---|---|
| `c.user()?` | kirgan odam raqami, kirmagan bo'lsa 401 |
| `c.can("rol")?`, `c.need("rol")?` | rolni so'rash yoki talab qilish (403) |
| `c.attempt(jadval, ustun, login, parol)?` | parolni tekshirish, urinishlar cheklangan |
| `c.login(id, &rep)?`, `c.logout(&rep)?` | sessiya ochish va yopish |
| `c.next("/")` | kirishdan keyin qaytiladigan xavfsiz manzil |
| `c.allow("aloqa", 5, 3600)?` | bitta tarmoqdan soatiga 5 marta, oshsa 429 |
| `c.allow_to("kod", email, 5, 3600)?` | qayerdan kelsa ham bitta email yoki telefonga soatiga 5 marta |
| `auth.register(jadval, qiymatlar, parol)?` | foydalanuvchi va parolini birga yozish |
| `auth.set_password`, `check_password`, `logout_all` | parol va hamma qurilmadan chiqarish |
| `auth.ticket(db, id, "reset", 3600)?`, `auth.reset(db, kalit, parol)?` | xatdagi bir martalik havola |
| `auth.token`, `tokens`, `revoke`, `revoke_all` | API kalitlari |
| `auth.grant`, `ungrant`, `roles` | rollar |
| `auth.forget(db, id)?` | foydalanuvchini o'chirganda sessiya, token va rollarini ham o'chirish |

## Bilib qo'ying

- `attempt` bitta tarmoqdan daqiqada 30 ta, bitta loginga 5 ta, hamma joydan bitta loginga soatiga 100 ta urinishga ruxsat beradi. Oxirgisi parol terishni to'xtatadi, lekin kimdir ataylab birovning loginini bir soatgacha yopib qo'yishi ham mumkin. Ochiq sessiyalarga bu ta'sir qilmaydi.
- Cheklov hisoblari har jarayonning xotirasida: ikki server bo'lsa, chegara ham ikki baravar.
- Server proksi orqasida bo'lsa va u boshqa kompyuterda tursa, manzilini `a.proxies` ga yozing, aks holda hamma bitta odam bo'lib ko'rinadi.
- Parol almashganda sessiyalar yopiladi, API kalitlar qoladi: kerak bo'lsa `auth.revoke_all`.
