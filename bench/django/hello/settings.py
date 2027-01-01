import os

SECRET_KEY = "faqat-o'lchov-uchun"
DEBUG = False
ALLOWED_HOSTS = ["*"]
INSTALLED_APPS = ["hello"]
# Sessiya va CSRF'siz: Django uchun eng tez yo'l.
MIDDLEWARE = []
ROOT_URLCONF = "hello.urls"
USE_TZ = False
TEMPLATES = [{"BACKEND": "django.template.backends.django.DjangoTemplates", "APP_DIRS": True}]
DATABASES = {
    "default": {
        "ENGINE": "django.db.backends.postgresql",
        "HOST": "127.0.0.1",
        "PORT": 5433,
        "NAME": "bench",
        "USER": "bench",
        "PASSWORD": "bench",
        "OPTIONS": {"pool": {"min_size": 2, "max_size": int(os.environ.get("POOL", "4"))}, "server_side_binding": True},
    }
}
LOGGING_CONFIG = None
