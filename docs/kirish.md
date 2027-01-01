# Foydalanuvchi, token va rollar

Yangi loyihada ro'yxatdan o'tish, kirish, chiqish va parolni tiklash tayyor: `handlers/account.rv`. Email tasdig'i, ikki bosqichli kirish va qurilmalar ro'yxati `/account` sahifasida: `handlers/profile.rv`.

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
| `auth.token_for(db, id, nom, kun, ["posts.read"])?` | faqat shu ishlarga yaraydigan kalit |
| `auth.sessions(db, c.req, id)?`, `close_session(db, id, sessiya)?` | qurilmalar ro'yxati va bittasini chiqarish |
| `auth.verify(db, id, email)?`, `is_verified(db, id, email)?` | email tasdig'i. Email almashsa, tasdiq o'tmaydi |
| `auth.grant`, `ungrant`, `roles` | rollar |
| `auth.forget(db, id)?` | foydalanuvchini o'chirganda sessiya, token va rollarini ham o'chirish |

## Ruxsat qoidalari

Rol odamga, qoida esa aniq yozuvga qaraydi: shu maqolani shu odam o'zgartira oladimi.

```raven
import astra/app
import models/post

fn edit(c: app.Ctx) -> Result[post.Post] {
    let p = post.table(c.db).find(c.req.int("id")?)?
    c.may("post.edit", p)?
    return ok(p)
}

fn add(a: app.App) -> Result[app.App] {
    var x = a
    x.policy("post.edit", fn(c: app.Ctx, p: post.Post) -> Result[bool] { return ok(p.user_id == c.user()? or c.can("admin")?) })
    x.get("/api/posts/:id/edit", edit)
    return ok(x)
}
```

`c.may` ruxsat bo'lmasa 403 beradi, `c.can_do` esa `bool` qaytaradi (tugmani ko'rsatish uchun). `a.policy` bilan yozilmagan nom hech qachon ruxsat bermaydi: 500 va logda sababi.

## API kalitining doirasi

`auth.token` hamma ishga yaraydi. `auth.token_for` bergan kalit esa faqat `scope` so'ralgan joyda va faqat ro'yxatidagi ishga o'tadi, `scope` so'ramagan handler uni tanimaydi (401). Cookie bilan kirgan odamga doira ta'sir qilmaydi.

```raven
import astra/app
import models/user

fn list(c: app.Ctx) -> Result[user.User] { return user.table(c.db).find(c.user()?) }

fn api(g: app.App) -> Result[app.App] {
    var x = g
    // Bitta handler ichida: c.scope("posts.read")?
    x.need_scope("posts.read")
    x.get("/me", list)
    return ok(x)
}

fn add(a: app.App) -> Result[app.App] {
    var x = a
    x.group("/api/v1", api)?
    return ok(x)
}
```

## Ikki bosqichli kirish

`astra/totp` telefondagi kod dasturlari (Google Authenticator, Aegis) bilan ishlaydi.

| Chaqiruv | Vazifasi |
|---|---|
| `totp.begin(c.db, c.settings(), id, email)?` | yangi kalit: `secret` va `url` (`otpauth://`) |
| `totp.enable(c.db, c.settings(), id, kod)?` | birinchi kod to'g'ri bo'lsa yoqadi, 10 ta zaxira kod qaytaradi |
| `c.second(id, kod)?` | kirishdagi kod yoki zaxira kod, urinishlar cheklangan |
| `totp.enabled`, `left`, `codes`, `disable` | holati, qolgan zaxira kodlar, yangilari, o'chirish |

- Har kod bir marta ishlaydi. Kalit bazada `APP_KEY` bilan shifrlangan, zaxira kodlar xeshlangan.
- `c.login` ikkinchi bosqichni o'zi so'ramaydi: uni `handlers/account.rv` dagi `enter` qiladi. Yangi kirish yo'li qo'shsangiz, u ham `enter` orqali o'tsin.
- API kalitlar kodsiz ishlaydi.
- QR rasm chizilmaydi: telefonda `url` havolasi ochiladi, kompyuterda kalit qo'lda yoziladi.

## Google va GitHub bilan kirish

`.env` ga kalitlar yozilsa, kirish sahifasida tugmasi chiqadi: `handlers/social.rv`.

| Provayder | `.env` | Ro'yxatdan o'tkazish joyi va qaytish manzili |
|---|---|---|
| Google | `GOOGLE_ID`, `GOOGLE_SECRET` | Google Cloud Console, `APP_URL/auth/google/callback` |
| GitHub | `GITHUB_ID`, `GITHUB_SECRET` | Settings, Developer settings, OAuth Apps, `APP_URL/auth/github/callback` |

- Birinchi kirishda parolsiz hisob ochiladi. Parolni keyin "parolni tiklash" orqali qo'yadi.
- Email boshqa hisobda bo'lsa, unga o'zi ulanmaydi (409): odam avval parol bilan kiradi, keyin `/account` sahifasida ulaydi. Provayder tasdiqlamagan email bilan hisob ochilmaydi va ulanmaydi.
- Parolsiz odamning oxirgi hisobi uzilmaydi. Ikki bosqichli kirish yoqilgan bo'lsa, bu yo'lda ham kod so'raladi.
- Provayder tokeni saqlanmaydi: faqat raqami xeshlanib, email bilan birga yoziladi.

OpenID Connect biladigan boshqa provayder `oauth.provider` bilan qo'shiladi, kaliti `.env` da `NOM_ID` va `NOM_SECRET`:

```raven
import astra/app
import astra/oauth
import web

fn _keycloak(c: app.Ctx) -> Result[oauth.Provider] {
    let at = "https://id.sayt.uz/realms/asosiy/protocol/openid-connect"
    var p = oauth.provider(c.settings(), "keycloak", "{at}/auth", "{at}/token", "{at}/userinfo")?
    p.issuer = "https://id.sayt.uz/realms/asosiy"
    return ok(p)
}

fn start(c: app.Ctx) -> Result[web.Reply] { return oauth.start(c, _keycloak(c)?, c.next("/")) }
```

Qaytish yo'li `handlers/social.rv` dagi `back` kabi yoziladi: `oauth.finish`, yangi odam uchun `oauth.register`, keyin `account.enter`.

## Imzolangan havola

Kirmasdan ochiladigan vaqtinchalik havola: `c.sign("/hisobot/7", 3600)?` oxiriga muddat va imzo qo'shadi, handler boshidagi `c.signed()?` esa o'zgartirilgan yoki eskirganini 403 bilan qaytaradi. Havola muddati tugaguncha qayta-qayta ochiladi, bir martaligi kerak bo'lsa `auth.ticket`.

## Bilib qo'ying

- `APP_KEY` almashsa, imzolangan havolalar va yoqilgan ikki bosqichli kirish o'tmay qoladi. Kalit yo'qolsa, odamlarga `totp.disable` qilib, qaytadan yoqtirish kerak. Zaxira kodlarga ta'sir qilmaydi.

- `attempt` bitta tarmoqdan daqiqada 30 ta, bitta loginga 5 ta, hamma joydan bitta loginga soatiga 100 ta urinishga ruxsat beradi. Oxirgisi parol terishni to'xtatadi, lekin kimdir ataylab birovning loginini bir soatgacha yopib qo'yishi ham mumkin. Ochiq sessiyalarga bu ta'sir qilmaydi.
- Cheklov hisoblari har jarayonning xotirasida: ikki server bo'lsa, chegara ham ikki baravar.
- Server proksi orqasida bo'lsa va u boshqa kompyuterda tursa, manzilini `a.proxies` ga yozing, aks holda hamma bitta odam bo'lib ko'rinadi.
- Parol almashganda sessiyalar yopiladi, API kalitlar qoladi: kerak bo'lsa `auth.revoke_all`.
