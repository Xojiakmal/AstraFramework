# O'lchov

Bir xil ilova har serverda, bitta PostgreSQL 18 bilan: `python3 bench/run.py [server ...]`. Docker kerak, natija `results.json` ga yoziladi.

Yadrolar ajratilgan: server 0-7, PostgreSQL 8-11, yuk beruvchi (`wrk`) 12-15. Har test 64 va 256 ulanish bilan 3 soniyadan, jadvalda yaxshirog'i.

## Natija

2027-01-01, AMD Ryzen 7 PRO 5850U, CachyOS. Laravel 13.50.0, Octane 2.28.0 (FrankenPHP, 8 yoki 32 ishchi), Django 6.1.4. So'rov/s:

| Server | JSON | 1 so'rov | 20 so'rov | Fortunes | 20 yangilash |
|---|---:|---:|---:|---:|---:|
| Laravel Octane, 8 | 8304 | 5419 | 880 | **4675** | 436 |
| Laravel Octane, 32 | 6880 | 4712 | **955** | 3950 | **457** |
| Laravel FPM | 2479 | 1686 | 707 | 1680 | 383 |
| Django gunicorn | **15408** | **5445** | 672 | 4220 | 352 |
| Django uvicorn | 6565 | 2943 | 377 | 2479 | 199 |
| **Astra** | **207335** | **71772** | **4030** | **75557** | **1648** |
| Eng yaxshi raqibdan necha baravar | 13.5 | 13.2 | 4.2 | 16.2 | 3.6 |
| Raven `web` + `sql` | 211633 | 74606 | 4218 | 76522 | 1769 |

Astra, Laravel va Django ORM orqali ishlaydi. Oxirgi qator framework'siz, sof SQL: farq Astra qatlamining narxi (1–7%).

Sonlarni o'qishda:

- Astra'da bazali to'rt testning hammasida PostgreSQL'ning 4 yadrosi 100% band, ilova esa bo'sh turadi. Bu yerda chegara Astra emas, baza: 20 talik testlarda farq shuning uchun kichikroq.
- So'rovlar jurnali hamma serverda o'chirilgan.
- Bu framework qatlamining o'lchovi. Haqiqiy saytda vaqtning ko'pi sekin SQL so'rovlariga ketsa, farq kichrayadi.

Noutbukda bir martalik o'lchov, server mashinasida sonlar boshqacha bo'ladi.

Ilovalarni yig'ish: `cd bench/astra && raven build main.rv -o main && docker build -t astra-bench .` (`bench/raven` uchun ham shunday, nomi `astra-raven`).
