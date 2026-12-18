#!/usr/bin/env bash
# One-time setup: creates .env, the PostgreSQL password secret and odoo.conf
# with a random master password. Safe to re-run: existing files are kept.
set -euo pipefail
cd "$(dirname "$0")/.."

gen() { openssl rand -base64 48 | tr -dc 'A-Za-z0-9' | head -c "${1:-32}"; }

[ -f .env ] || { cp .env.example .env; echo "Created .env"; }

mkdir -p secrets
if [ ! -s secrets/postgresql_password.txt ]; then
  printf '%s' "$(gen 32)" > secrets/postgresql_password.txt
  echo "Created secrets/postgresql_password.txt"
fi

if [ ! -f config/odoo.conf ]; then
  ADMIN_PASSWD="$(gen 24)"
  sed "s/__ADMIN_PASSWD__/${ADMIN_PASSWD}/" config/odoo.conf.template > config/odoo.conf
  printf '%s\n' "$ADMIN_PASSWD" > secrets/odoo_master_password.txt
  echo "Created config/odoo.conf"
  echo
  echo "  Odoo MASTER PASSWORD (database manager): ${ADMIN_PASSWD}"
  echo "  (also saved in secrets/odoo_master_password.txt - store it in your password manager)"
  echo
fi

# Containers run as their own users (odoo uid 101, postgres uid 999) and must
# be able to read these bind-mounted files. Protect them on the host by
# locking down the project directory itself instead (chmod 700, see README).
chmod 755 config addons secrets
chmod 644 config/odoo.conf secrets/postgresql_password.txt
chmod 600 secrets/odoo_master_password.txt 2>/dev/null || true
chmod 700 . 2>/dev/null || true

echo "Setup done. Next:"
echo "  Local test : docker compose -f compose.yaml -f compose.local.yaml up -d  -> http://localhost:8069"
echo "  Production : docker compose up -d   (then configure Nginx, see README)"
