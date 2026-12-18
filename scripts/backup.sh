#!/usr/bin/env bash
# Backs up one Odoo database (SQL dump) + its filestore into ./backups.
# Usage: scripts/backup.sh <db_name> [keep_days]
# Cron example (daily 02:30):
#   30 2 * * * /opt/odoo-erp/scripts/backup.sh erp 14 >> /var/log/odoo-backup.log 2>&1
set -euo pipefail
cd "$(dirname "$0")/.."

DB="${1:?usage: backup.sh <db_name> [keep_days]}"
KEEP_DAYS="${2:-14}"
TS="$(date +%Y%m%d-%H%M%S)"
OUT="backups/${DB}-${TS}"
mkdir -p "$OUT"

echo "[$(date)] Dumping database ${DB}..."
docker compose exec -T db pg_dump -U odoo -Fc "$DB" > "${OUT}/${DB}.dump"

echo "[$(date)] Archiving filestore..."
docker compose exec -T web tar -C /var/lib/odoo/filestore -czf - "$DB" > "${OUT}/filestore.tar.gz"

echo "[$(date)] Pruning backups older than ${KEEP_DAYS} days..."
find backups -mindepth 1 -maxdepth 1 -type d -name "${DB}-*" -mtime +"$KEEP_DAYS" -exec rm -rf {} +

echo "[$(date)] Done: ${OUT}"
