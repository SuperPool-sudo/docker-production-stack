#!/usr/bin/env bash
# First-time SSL setup.
#  - DOMAIN=localhost  -> self-signed certificate (local testing)
#  - real domain       -> temporary self-signed cert so nginx can start,
#                         then a real Let's Encrypt certificate via HTTP-01
set -euo pipefail

# shellcheck disable=SC1091
source .env
: "${DOMAIN:?DOMAIN is not set in .env}"

live="certbot/conf/live/${DOMAIN}"
mkdir -p "$live" certbot/www

self_signed() {
  openssl req -x509 -nodes -newkey rsa:2048 -days "$1" \
    -keyout "${live}/privkey.pem" -out "${live}/fullchain.pem" \
    -subj "/CN=${DOMAIN}" >/dev/null 2>&1
}

if [ "$DOMAIN" = "localhost" ]; then
  self_signed 365
  echo "Self-signed certificate created for localhost."
  exit 0
fi

: "${LETSENCRYPT_EMAIL:?LETSENCRYPT_EMAIL is not set in .env}"

echo "Creating temporary certificate so nginx can start..."
self_signed 1
docker compose up -d nginx

echo "Removing temporary certificate..."
rm -rf "certbot/conf/live/${DOMAIN}" "certbot/conf/archive/${DOMAIN}" "certbot/conf/renewal/${DOMAIN}.conf"

echo "Requesting Let's Encrypt certificate for ${DOMAIN}..."
docker compose run --rm --entrypoint certbot certbot certonly \
  --webroot -w /var/www/certbot \
  -d "$DOMAIN" --email "$LETSENCRYPT_EMAIL" \
  --agree-tos --no-eff-email --non-interactive

docker compose exec nginx nginx -s reload
echo "Done: https://${DOMAIN}"
