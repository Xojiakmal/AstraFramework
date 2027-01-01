# Navbat, jadval, email va kesh

Navbat, jadval va xatlarni `astra work` bajaradi: server bilan yonma-yon doim ishlab turishi kerak.

## Navbat

```raven
import astra/app
import astra/queue
import models/post
import sql

struct Data { id: int }

fn push(db: sql.Db, data: Data) -> Result[int] { return queue.push(db, "count_words", data) }

// Bir soatdan keyin, alohida navbatda, ko'pi bilan 3 urinish.
fn later(db: sql.Db, data: Data) -> Result[int] { return queue.job("count_words", data).on("sekin").delay(3600).tries(3).push(db) }

fn run(j: queue.Job, data: Data) -> Result[void] {
    let p = post.table(j.db).find(data.id)?
    if p.body == "" { return queue.give_up("matn bo'sh, qayta urinish foydasiz") }
    print("{p.body.split(" ").len} ta so'z")
    return ok()
}

fn add(a: app.App) -> Result[app.App] {
    var x = a
    x.job("count_words", run)
    return ok(x)
}
```

- Ish bazada turadi. Tranzaksiya ichida qo'yilsa, u bekor bo'lganda ish ham yo'qoladi.
- Xato bo'lsa, oraliqni uzaytirib qayta uriniladi (odatda 5 marta), keyin `astra failed` ro'yxatiga o'tadi. `astra retry ID` qaytaradi.
- **Ish kamida bir marta bajariladi.** Ishchi o'rtada o'chib qolsa, ish boshidan boshlanadi, shuning uchun ikki marta bajarilishi zarar qilmaydigan qilib yozing.
- Ish kamida bir marta bajariladi: ishchi o'lib qolsa yoki natija bazaga yozilmasa, ish bir daqiqadan keyin qaytadan boshlanadi. Shuning uchun u ikki marta bajarilsa ham zarar qilmasin.
- Bitta ishga bir soat beriladi, `--limit SONIYA` yoki `a.job_limit` bilan o'zgaradi (0: chegarasiz). Vaqti o'tgan ish to'xtatilmaydi (oqimni majburan uzib bo'lmaydi), lekin uni boshqa ishchi ham boshlashi mumkin va jurnalga yoziladi.
- Boshqa navbatlar: `astra work --queue muhim,default,sekin`. Chapdagisi bo'shamaguncha o'ngdagisiga o'tilmaydi.

## Jadval

```raven
import astra/app
import astra/queue

fn clean(j: queue.Job) -> Result[void] {
    j.db.exec("delete from posts where body = ?", [""])?
    return ok()
}

fn add(a: app.App) -> Result[app.App] {
    var x = a
    // daqiqa soat kun oy hafta-kuni, `ZONE` vaqti bilan
    x.schedule("clean", "0 3 * * *", clean)
    return ok(x)
}
```

Ishchi bir nechta bo'lsa ham, har vaqtda bir marta navbatga qo'yiladi. Ishchi o'chiq paytda o'tib ketgani yoqilganda bir marta bajariladi.

## Email

```raven
import astra/app
import astra/mail
import web

struct Form { email: str }

fn send(c: app.Ctx, f: Form) -> Result[void] {
    c.allow("taklif", 5, 3600)?
    var m = mail.letter(f.email, "Taklif")
    m.text = "Saytimizga keling: {c.env("APP_URL")?}"
    m.html = web.render("mail/reset.html", {"name": "do'stim", "link": c.env("APP_URL")?})?
    return c.mail(m)
}
```

Yana `cc`, `bcc`, `reply_to`, `from` va `files` (`mail.file("hisob.pdf", "application/pdf")?`) bor.

`.env` da `MAIL_URL=log` bo'lsa, xat yuborilmay terminalga yoziladi. Haqiqiysi: `smtp://host:587` yoki `smtps://host:465`, `MAIL_USER`, `MAIL_PASSWORD`, `MAIL_FROM`.

Xatning to'liq matni yuborilguncha navbat jadvalida, yuborilmasa muvaffaqiyatsizlar ro'yxatida turadi, parolni tiklash havolasi ham. Bazaga kirish huquqini shunga qarab bering, eskirganini `astra forget` bilan o'chiring.

## Kesh

```raven
import astra/app
import models/post

fn top(c: app.Ctx) -> Result[List[post.Post]] { return c.cache.remember("top", 60, fn() -> Result[List[post.Post]] { return post.table(c.db).order("-id").limit(10).all() }) }

fn changed(c: app.Ctx) -> Result[bool] { return c.cache.forget("top") }
```

`remember` ni bir vaqtda yuz kishi so'rasa ham, bittasi hisoblaydi. Boshqalari: `get`, `put(kalit, qiymat, soniya)`, `add` (sanagich), `claim` (qulf), `clear`.

`CACHE=memory` tez, lekin har jarayonda alohida. `CACHE=database` hamma serverga umumiy, ochiq tranzaksiya bekor bo'lsa, unda yozilgani ham yo'qoladi.
