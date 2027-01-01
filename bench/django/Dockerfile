FROM python:3.14-slim
RUN pip install --no-cache-dir "django==6.1.*" gunicorn "uvicorn[standard]" "psycopg[c,pool]" 2>/dev/null \
 || (apt-get update && apt-get install -y --no-install-recommends gcc libpq-dev python3-dev \
 && pip install --no-cache-dir "django==6.1.*" gunicorn "uvicorn[standard]" "psycopg[c,pool]")
WORKDIR /app
COPY hello/ /app/hello/
ENV DJANGO_SETTINGS_MODULE=hello.settings PYTHONDONTWRITEBYTECODE=1
