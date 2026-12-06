#!/bin/sh
# Dumps PostgreSQL to /backups, verifies the archive, removes old backups.
# Runs inside the `backup` container (see docker-compose.yml).
set -eu -o pipefail

ts=$(date +%Y%m%d_%H%M%S)
file="/backups/${POSTGRES_DB}_${ts}.sql.gz"

PGPASSWORD="$POSTGRES_PASSWORD" pg_dump -h db -U "$POSTGRES_USER" --no-owner "$POSTGRES_DB" \
  | gzip > "${file}.tmp"

# never keep a broken archive under a "good" name
gzip -t "${file}.tmp"
mv "${file}.tmp" "$file"

find /backups -name '*.sql.gz' -mtime +"${BACKUP_RETENTION_DAYS:-7}" -delete

echo "$(date -Iseconds) backup ok: $file ($(du -h "$file" | cut -f1))"
