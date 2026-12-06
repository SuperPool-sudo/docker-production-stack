#!/usr/bin/env bash
# Restores a backup into the running `db` container.
# Usage: ./scripts/restore.sh backups/appdb_20260101_030000.sql.gz
set -euo pipefail

file="${1:?usage: $0 <backup.sql.gz>}"
[ -f "$file" ] || { echo "no such file: $file" >&2; exit 1; }

# shellcheck disable=SC1091
source .env

read -r -p "This will REPLACE database '${POSTGRES_DB}'. Type the db name to continue: " answer
[ "$answer" = "$POSTGRES_DB" ] || { echo "aborted"; exit 1; }

echo "Stopping app..."
docker compose stop app

echo "Recreating database..."
docker compose exec -T db psql -U "$POSTGRES_USER" -d postgres -v ON_ERROR_STOP=1 \
  -c "DROP DATABASE IF EXISTS \"${POSTGRES_DB}\" WITH (FORCE);" \
  -c "CREATE DATABASE \"${POSTGRES_DB}\";"

echo "Restoring ${file}..."
gunzip -c "$file" | docker compose exec -T db psql -U "$POSTGRES_USER" -d "$POSTGRES_DB" -v ON_ERROR_STOP=1 -q

echo "Starting app..."
docker compose start app
echo "Done."
