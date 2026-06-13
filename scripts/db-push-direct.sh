#!/bin/bash
# Aplica migraciones usando conexión DIRECTA (sin pooler).
# Útil cuando `supabase db push` falla con timeout en aws-*-pooler.supabase.com
#
# Uso:
#   export SUPABASE_DB_PASSWORD='tu-password-de-postgres'
#   ./scripts/db-push-direct.sh
#
# La contraseña está en: Supabase Dashboard → Project Settings → Database → Database password

set -euo pipefail

ROOT="$(cd "$(dirname "$0")/.." && pwd)"
cd "$ROOT"

PROJECT_REF="${SUPABASE_PROJECT_REF:-tqonknjsepafdrsptlfu}"
PASSWORD="${SUPABASE_DB_PASSWORD:-}"

if [ -z "$PASSWORD" ]; then
  echo "Error: define SUPABASE_DB_PASSWORD con la contraseña de Postgres del proyecto."
  echo "Dashboard → Settings → Database → Database password"
  exit 1
fi

# Conexión directa (puerto 5432), no pooler (que suele dar timeout con el CLI)
ENCODED_PASS="$(python3 -c "import urllib.parse,sys; print(urllib.parse.quote(sys.argv[1], safe=''))" "$PASSWORD")"
DB_URL="postgresql://postgres:${ENCODED_PASS}@db.${PROJECT_REF}.supabase.co:5432/postgres"

echo "==> Aplicando migraciones a db.${PROJECT_REF}.supabase.co (directo)..."
supabase db push --db-url "$DB_URL" "$@"

echo "✅ Migraciones aplicadas."
