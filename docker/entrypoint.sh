#!/bin/bash
set -e

echo "=== phpipam Docker Entrypoint ==="

# Ensure config symlink is correct
if [ ! -L /var/www/html/config.php ]; then
    echo "[INFO] Creating config.php symlink..."
    ln -sf /var/www/html/config.docker.php /var/www/html/config.php
fi

# Fix permissions on writable directories
echo "[INFO] Setting permissions..."
chown -R www-data:www-data /var/www/html/app/admin/import-export/upload \
    /var/www/html/app/subnets/import-subnet/uploads 2>/dev/null || true

# Wait for MySQL to be ready
if [ -n "$IPAM_DATABASE_HOST" ]; then
    echo "[INFO] Waiting for database at $IPAM_DATABASE_HOST:${IPAM_DATABASE_PORT:-3306}..."
    MAX_TRIES=30
    TRIES=0
    until php -r "
        \$conn = @new mysqli(
            '${IPAM_DATABASE_HOST}',
            '${IPAM_DATABASE_USER}',
            '${IPAM_DATABASE_PASS}',
            '',
            ${IPAM_DATABASE_PORT:-3306}
        );
        if (\$conn->connect_error) { exit(1); }
        exit(0);
    " 2>/dev/null; do
        TRIES=$((TRIES + 1))
        if [ $TRIES -ge $MAX_TRIES ]; then
            echo "[ERROR] Database not reachable after $MAX_TRIES attempts. Continuing anyway..."
            break
        fi
        echo "[INFO] Database not ready yet... (attempt $TRIES/$MAX_TRIES)"
        sleep 2
    done
    echo "[INFO] Database is ready!"
fi

echo "[INFO] Starting Apache..."
exec "$@"
