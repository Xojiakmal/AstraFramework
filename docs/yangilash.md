# 0.1 dan 0.2 ga o'tish

0.1 da yozilgan kod odatda o'zgarishsiz ishlaydi, yangi imkoniyatlar esa o'zi yoqilmaydi. 0.1 dagi [blog](../examples/blog) SQLite, PostgreSQL va MySQL'da shu yo'l bilan yangilab ko'rilgan: yozuvlar, parollar, ochiq sessiyalar va API kalitlari saqlanadi.

1. Bazadan nusxa oling va loyihani git'ga yozib qo'ying.
2. Raven'ni yangilang, keyin Astra repozitoriysida `git pull && sh install.sh`.
3. Loyihada `astra update --force`. 0.1 fayllar xeshini saqlamagan, shuning uchun `--force` siz to'xtaydi. `vendor/astra` ichida o'zingiz o'zgartirgan joy bo'lsa, u almashadi.
4. `astra test`, keyin har serverda yangi dastur bilan `migrate`. U Astra'ning yangi jadvallarini qo'shadi, sizning jadvallaringizga tegmaydi. Ekranda «Yangi migratsiya yo'q» chiqishi mumkin: u faqat sizning migratsiyalaringizni sanaydi.

Buziladigan bitta joy bor: `web.Reply` ni `==` bilan solishtirib va JSON'ga aylantirib bo'lmaydi, chunki javob endi oqim bo'lishi mumkin. Testda `r.status` va `r.body` ni solishtiring.

## Qo'lda ko'chiriladigan o'zgarishlar

`handlers/`, `templates/` va `site.rv` sizniki, `astra update` ularni o'zgartirmaydi. Yangi loyihadagi ko'rinishi [template](../template) da.

| Nima | Qayerda | Nega |
|---|---|---|
| `forgot` va `send_reset` | `handlers/account.rv` | **Xavfsizlik:** eski javobning vaqtidan email bazada bor-yo'qligini bilish mumkin edi. Xatni navbat yuboradi |
| `if a.dev { a.docs("/docs") }` | `site.rv` | API hujjati serverda ochiq qolmaydi |
| `a.csp`, `a.hsts` | `site.rv` | [Brauzer himoyasi](serverga.md#brauzer-himoyasi). Avval sahifalardagi `onclick=` va `style=` ni olib tashlang |
| `a.watch()` | `site.rv` | `/health`, `/ready`, `/metrics` |
| `handlers/profile.rv`, `handlers/social.rv` | `handlers/`, `templates/account/` | emailni tasdiqlash, qurilmalar, ikki bosqichli kirish, Google va GitHub |
