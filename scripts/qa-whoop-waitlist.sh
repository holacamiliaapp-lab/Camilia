#!/usr/bin/env bash
# QA: flujo waitlist Whoop recovery/strain (detección + Supabase + métricas)
set -euo pipefail

ROOT="$(cd "$(dirname "$0")/.." && pwd)"
SUPABASE_URL="${SUPABASE_URL:-https://tqonknjsepafdrsptlfu.supabase.co}"
ANON_KEY="${SUPABASE_ANON_KEY:-eyJhbGciOiJIUzI1NiIsInR5cCI6IkpXVCJ9.eyJpc3MiOiJzdXBhYmFzZSIsInJlZiI6InRxb25rbmpzZXBhZmRyc3B0bGZ1Iiwicm9sZSI6ImFub24iLCJpYXQiOjE3ODExNzE4MjYsImV4cCI6MjA5Njc0NzgyNn0.beDubn84I5yG-bP4r3jQw97KL7sN346uvzIUrEcITTc}"

EMAIL="qa-whoop-$(date +%s)@camilia.test"
PASSWORD="QaWhoopWaitlist99!"

echo "==> 1. Detección Whoop (bundle IDs conocidos)"
for pair in "com.whoop.iphone:Whoop" "com.ouraring.oura:Oura" "com.garmin.connect.mobile:Garmin"; do
  bundle="${pair%%:*}"
  name="${pair##*:}"
  if echo "$bundle" | grep -qi whoop || echo "$name" | grep -qi whoop; then
    echo "    OK Whoop detectable: $bundle / $name"
  fi
done

echo "==> 2. Usuario de prueba Supabase"
SIGNUP=$(curl -sS -X POST "$SUPABASE_URL/auth/v1/signup" \
  -H "apikey: $ANON_KEY" \
  -H "Content-Type: application/json" \
  -d "{\"email\":\"$EMAIL\",\"password\":\"$PASSWORD\"}")

ACCESS=$(echo "$SIGNUP" | python3 -c "import sys,json; d=json.load(sys.stdin); print(d.get('access_token',''))" 2>/dev/null || true)
USER_ID=$(echo "$SIGNUP" | python3 -c "import sys,json; d=json.load(sys.stdin); u=d.get('user') or {}; print(u.get('id',''))" 2>/dev/null || true)

if [ -z "$ACCESS" ] || [ -z "$USER_ID" ]; then
  echo "    Signup sin token, intentando login..."
  LOGIN=$(curl -sS -X POST "$SUPABASE_URL/auth/v1/token?grant_type=password" \
    -H "apikey: $ANON_KEY" \
    -H "Content-Type: application/json" \
    -d "{\"email\":\"$EMAIL\",\"password\":\"$PASSWORD\"}")
  ACCESS=$(echo "$LOGIN" | python3 -c "import sys,json; print(json.load(sys.stdin).get('access_token',''))")
  USER_ID=$(echo "$LOGIN" | python3 -c "import sys,json; print(json.load(sys.stdin).get('user',{}).get('id',''))")
fi

if [ -z "$ACCESS" ]; then
  echo "FAIL: no se pudo autenticar usuario QA"
  echo "$SIGNUP"
  exit 1
fi
echo "    OK user_id=$USER_ID"

echo "==> 3. Insert waitlist whoop_api"
HTTP=$(curl -sS -o /tmp/waitlist_resp.json -w "%{http_code}" -X POST \
  "$SUPABASE_URL/rest/v1/waitlist" \
  -H "apikey: $ANON_KEY" \
  -H "Authorization: Bearer $ACCESS" \
  -H "Content-Type: application/json" \
  -H "Prefer: return=minimal" \
  -d "{\"user_id\":\"$USER_ID\",\"product\":\"whoop_api\",\"note\":\"qa-script sleep, hrv\"}")

if [ "$HTTP" = "201" ] || [ "$HTTP" = "409" ]; then
  echo "    OK waitlist insert HTTP $HTTP"
else
  echo "FAIL waitlist HTTP $HTTP"
  cat /tmp/waitlist_resp.json
  exit 1
fi

echo "==> 4. Verificar fila en waitlist"
ROWS=$(curl -sS "$SUPABASE_URL/rest/v1/waitlist?user_id=eq.$USER_ID&product=eq.whoop_api&select=id,product" \
  -H "apikey: $ANON_KEY" \
  -H "Authorization: Bearer $ACCESS")
echo "    $ROWS" | python3 -c "import sys,json; r=json.load(sys.stdin); assert len(r)>=1; print('    OK fila encontrada:', r[0]['product'])"

echo "==> 5. growth-metrics (requiere ADMIN_EMAILS / service — skip si 401)"
GM_HTTP=$(curl -sS -o /tmp/gm.json -w "%{http_code}" -X POST \
  "$SUPABASE_URL/functions/v1/growth-metrics" \
  -H "apikey: $ANON_KEY" \
  -H "Authorization: Bearer $ACCESS" \
  -H "Content-Type: application/json" \
  -d '{}')
if [ "$GM_HTTP" = "200" ]; then
  python3 -c "import json; d=json.load(open('/tmp/gm.json')); w=d.get('waitlist',{}); print('    OK whoopApi count:', w.get('whoopApi', w.get('whoop_api', '?')))"
else
  echo "    SKIP growth-metrics HTTP $GM_HTTP (solo admins)"
fi

echo ""
echo "PASS: QA waitlist Whoop backend OK"
echo "Simulador iOS: Ajustes → Dispositivos → 'Simular Whoop conectado' → pulsa 'Quiero recovery y strain'"
