FROM composer:2 AS composer

FROM dunglas/frankenphp:1-php8.5 AS octane
RUN install-php-extensions pdo_pgsql pcntl zip
COPY --from=composer /usr/bin/composer /usr/bin/composer
ENV COMPOSER_ALLOW_SUPERUSER=1
WORKDIR /
RUN rm -rf /app && composer create-project --no-interaction --no-dev laravel/laravel:^13 /app && cd /app && composer require --no-interaction --update-no-dev laravel/octane
WORKDIR /app
ENV APP_ENV=production APP_DEBUG=false LOG_CHANNEL=stderr LOG_LEVEL=error CACHE_STORE=array
COPY php.ini /usr/local/etc/php/conf.d/bench.ini
COPY app/ /app/
RUN composer dump-autoload -o --classmap-authoritative --no-dev \
 && php artisan octane:install --server=frankenphp --no-interaction \
 && php artisan config:cache && php artisan route:cache && php artisan view:cache

FROM php:8.5-fpm AS fpm
ENV APP_ENV=production APP_DEBUG=false LOG_CHANNEL=stderr LOG_LEVEL=error CACHE_STORE=array
RUN apt-get update && apt-get install -y --no-install-recommends nginx libpq-dev && docker-php-ext-install pdo_pgsql && rm -rf /var/lib/apt/lists/*
COPY --from=octane /app /app
COPY nginx.conf /etc/nginx/nginx.conf
COPY fpm.conf /usr/local/etc/php-fpm.d/zz-bench.conf
COPY php.ini /usr/local/etc/php/conf.d/bench.ini
RUN chown -R www-data /app/storage /app/bootstrap/cache
CMD ["sh", "-c", "php-fpm -D && exec nginx"]
