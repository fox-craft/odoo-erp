#!/usr/bin/env bash
# Restores a backup made by backup.sh into a (new or dropped) database.
# Usage: scripts/restore.sh <backup_dir> <target_db_name>
set -euo pipefail
cd "$(dirname "$0")/.."

DIR="${1:?usage: restore.sh <backup_dir> <target_db>}"
DB="${2:?usage: restore.sh <backup_dir> <target_db>}"
DUMP="$(ls "$DIR"/*.dump | head -n1)"

docker compose stop web
docker compose exec -T db createdb -U odoo "$DB"
docker compose exec -T db pg_restore -U odoo -d "$DB" --no-owner < "$DUMP"

docker compose run --rm --no-deps -T --entrypoint bash web -c \
  "mkdir -p /var/lib/odoo/filestore/$DB && tar -xzf - -C /var/lib/odoo/filestore/$DB --strip-components=1" \
  < "$DIR/filestore.tar.gz"

docker compose start web
echo "Restored $DIR into database $DB"
