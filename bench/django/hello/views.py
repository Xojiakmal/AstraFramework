import os
from random import randint, sample

from django.http import JsonResponse
from django.shortcuts import render

from .models import Fortune, World


def row(w):
    return {"id": w.id, "randomnumber": w.randomnumber}


def page(request, rows):
    rows.append(Fortune(id=0, message="Additional fortune added at request time."))
    rows.sort(key=lambda f: f.message)
    return render(request, "fortunes.html", {"fortunes": rows})


if os.environ.get("ASYNC"):

    async def json(request):
        return JsonResponse({"message": "Hello, World!"})

    async def db(request):
        return JsonResponse(row(await World.objects.aget(id=randint(1, 10000))))

    async def queries(request):
        n = int(request.GET.get("n", 1))
        return JsonResponse([row(await World.objects.aget(id=randint(1, 10000))) for _ in range(n)], safe=False)

    async def fortunes(request):
        return page(request, [f async for f in Fortune.objects.all()])

    async def updates(request):
        rows = []
        for _ in range(int(request.GET.get("n", 1))):
            w = await World.objects.aget(id=randint(1, 10000))
            w.randomnumber = randint(1, 10000)
            await w.asave(update_fields=["randomnumber"])
            rows.append(row(w))
        return JsonResponse(rows, safe=False)

    async def bulk(request):
        rows = [await World.objects.aget(id=i) for i in sorted(sample(range(1, 10001), int(request.GET.get("n", 1))))]
        for w in rows:
            w.randomnumber = randint(1, 10000)
        await World.objects.abulk_update(rows, ["randomnumber"])
        return JsonResponse([row(w) for w in rows], safe=False)

else:

    def json(request):
        return JsonResponse({"message": "Hello, World!"})

    def db(request):
        return JsonResponse(row(World.objects.get(id=randint(1, 10000))))

    def queries(request):
        n = int(request.GET.get("n", 1))
        return JsonResponse([row(World.objects.get(id=randint(1, 10000))) for _ in range(n)], safe=False)

    def fortunes(request):
        return page(request, list(Fortune.objects.all()))

    def updates(request):
        rows = []
        for _ in range(int(request.GET.get("n", 1))):
            w = World.objects.get(id=randint(1, 10000))
            w.randomnumber = randint(1, 10000)
            w.save(update_fields=["randomnumber"])
            rows.append(row(w))
        return JsonResponse(rows, safe=False)

    def bulk(request):
        rows = [World.objects.get(id=i) for i in sorted(sample(range(1, 10001), int(request.GET.get("n", 1))))]
        for w in rows:
            w.randomnumber = randint(1, 10000)
        World.objects.bulk_update(rows, ["randomnumber"])
        return JsonResponse([row(w) for w in rows], safe=False)
