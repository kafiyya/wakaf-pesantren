#!/bin/sh
set -eu

rm -f /etc/apache2/mods-enabled/mpm_*
a2enmod mpm_prefork >/dev/null 2>&1 || true

PORT="${PORT:-80}"
sed -ri "s/Listen [0-9]+/Listen ${PORT}/" /etc/apache2/ports.conf
sed -ri "s/<VirtualHost \*:[0-9]+>/<VirtualHost *:${PORT}>/" /etc/apache2/sites-available/000-default.conf

mkdir -p \
  /var/www/html/uploads/bukti \
  /var/www/html/uploads/program \
  /var/www/html/uploads/kabar \
  /var/www/html/uploads/aset
chown -R www-data:www-data /var/www/html/uploads
chmod -R 775 /var/www/html/uploads

if [ "${AUTO_MIGRATE:-true}" = "true" ]; then
  php /var/www/docker/init_db.php || echo "Peringatan: inisialisasi database dilewati/gagal." >&2
fi

exec apache2-foreground