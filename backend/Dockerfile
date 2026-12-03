FROM php:8.2-apache

RUN apt-get update \
    && apt-get install -y --no-install-recommends \
        libfreetype6-dev \
        libjpeg62-turbo-dev \
        libpng-dev \
        libwebp-dev \
    && docker-php-ext-configure gd --with-freetype --with-jpeg --with-webp \
    && docker-php-ext-install -j"$(nproc)" pdo_mysql gd \
    && a2dismod mpm_event mpm_worker >/dev/null 2>&1 || true \
    && a2enmod mpm_prefork rewrite headers \
    && rm -rf /var/lib/apt/lists/*

# Pastikan .htaccess di /var/www/html aktif untuk Authorization header & proteksi config.php
RUN sed -ri 's/AllowOverride None/AllowOverride All/g' /etc/apache2/apache2.conf

RUN printf "upload_max_filesize = 8M\npost_max_size = 10M\nmemory_limit = 128M\ndate.timezone = Asia/Jakarta\n" \
    > /usr/local/etc/php/conf.d/wakaf.ini

COPY backend/api/ /var/www/html/
COPY backend/database/wakaf_pesantren.sql /var/www/database/wakaf_pesantren.sql
COPY backend/docker/init_db.php /var/www/docker/init_db.php
COPY backend/docker/entrypoint.sh /usr/local/bin/wakaf-entrypoint.sh

RUN sed -i 's/\r$//' /usr/local/bin/wakaf-entrypoint.sh \
    && chmod +x /usr/local/bin/wakaf-entrypoint.sh

EXPOSE 80

ENTRYPOINT ["/usr/local/bin/wakaf-entrypoint.sh"]