# O'lchov

Bir xil ilova har serverda, bitta PostgreSQL 18 bilan: `python3 bench/run.py [server ...]`. Docker kerak, natija `results.json` ga yoziladi.

Yadrolar ajratilgan: server 0-7, PostgreSQL 8-11, yuk beruvchi (`wrk`) 12-15. Har test 64 va 256 ulanish bilan 3 soniyadan, jadvalda yaxshirog'i.

## Natija

2027-01-02, Astra 0.2.0, AMD Ryzen 7 PRO 5850U, CachyOS. Laravel 13.50.0, Octane 2.28.0 (FrankenPHP, 8 yoki 32 ishchi), Django 6.1.4. So'rov/s:

| Server | JSON | 1 so'rov | 20 so'rov | Fortunes | 20 yangilash | 20 ommaviy |
|---|---:|---:|---:|---:|---:|---:|
| Laravel Octane, 8 | 8257 | **5389** | 888 | **4640** | 430 | 779 |
| Laravel Octane, 32 | 6801 | 4659 | **964** | 3905 | **463** | **854** |
| Laravel FPM | 2705 | 1694 | 698 | 1685 | 386 | 656 |
| Django gunicorn | **15617** | 5060 | 635 | 4112 | 333 | 395 |
| Django uvicorn | 6590 | 2919 | 373 | 2537 | 194 | 266 |
| **Astra** | **249026** | **71780** | **4012** | **74953** | **1611** | **3210** |
| Eng yaxshi raqibdan necha baravar | 15.9 | 13.3 | 4.2 | 16.2 | 3.5 | 3.8 |
| Raven `web` + `sql` | 243510 | 76502 | 4124 | 75356 | 1730 | 3310 |

Astra, Laravel va Django ORM orqali ishlaydi. Oxirgi qator framework'siz, sof SQL: farq Astra qatlamining narxi (bazali testlarda 1–7%; JSON'da farq o'lchov xatosi ichida).

Sonlarni o'qishda:

- «20 yangilash» da har qator alohida o'qilib, alohida yoziladi. «20 ommaviy» da 20 ta o'qishdan keyin hammasi bitta so'rovda yoziladi, har framework o'z usuli bilan: Laravel `upsert`, Django `bulk_update`, Astra `update_all`.
- Astra'da bazali testlarda (yangi «20 ommaviy» da alohida tekshirilmagan) PostgreSQL'ning 4 yadrosi 100% band, ilova esa bo'sh turadi. Bu yerda chegara Astra emas, baza: 20 talik testlarda farq shuning uchun kichikroq.
- So'rovlar jurnali hamma serverda o'chirilgan.
- Bu framework qatlamining o'lchovi. Haqiqiy saytda vaqtning ko'pi sekin SQL so'rovlariga ketsa, farq kichrayadi.

Noutbukda bir martalik o'lchov, server mashinasida sonlar boshqacha bo'ladi.

Ilovalarni yig'ish: `cd bench/astra && raven build main.rv -o main && docker build -t astra-bench .` (`bench/raven` uchun ham shunday, nomi `astra-raven`).
