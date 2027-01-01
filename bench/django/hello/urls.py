from django.urls import path

from . import views

urlpatterns = [path(n, getattr(views, n)) for n in ("json", "db", "queries", "fortunes", "updates", "bulk")]
