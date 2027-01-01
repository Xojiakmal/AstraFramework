# O'lchov

Bir xil ilova har serverda, bitta PostgreSQL 18 bilan: `python3 bench/run.py [server ...]`. Docker kerak, natija `results.json` ga yoziladi.

Yadrolar ajratilgan: server 0-7, PostgreSQL 8-11, yuk beruvchi (`wrk`) 12-15. Har test 64 va 256 ulanish bilan 3 soniyadan, jadvalda yaxshirog'i.

## Boshlang'ich nuqta

2027-01-01, AMD Ryzen 7 PRO 5850U, CachyOS. Laravel 13.50.0, Octane 2.28.0 (FrankenPHP, 8 yoki 32 ishchi), Django 6.1.4. So'rov/s:

| Server | JSON | 1 so'rov | 20 so'rov | Fortunes | 20 yangilash |
|---|---:|---:|---:|---:|---:|
| Laravel Octane, 8 | 8160 | 5314 | 895 | **4690** | 452 |
| Laravel Octane, 32 | 7045 | 4841 | **992** | 4024 | **474** |
| Laravel FPM | 2631 | 1748 | 738 (2 xato) | 1722 | 401 |
| Django gunicorn | **16701** | **5672** | 722 | 4513 | 369 |
| Django uvicorn | 6704 | 2988 | 382 | 2641 | 205 |
| Raven `web` + `sql` | 71191 | 50695 | 4252 | 47885 | 1770 |

Qalin sonlar: Astra har testda o'tishi kerak bo'lgan natija. Raven qatori framework'siz, sof SQL bilan; qolganlari ORM bilan. Shuning uchun u Astra natijasi emas, faqat yuqori chegara.

Noutbukda bir martalik o'lchov, server mashinasida sonlar boshqacha bo'ladi.

Raven ilovasini yig'ish: `cd bench/raven && raven build main.rv -o main && docker build -t astra-raven .`
