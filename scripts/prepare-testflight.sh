#!/bin/bash
set -euo pipefail

ROOT="$(cd "$(dirname "$0")/.." && pwd)"
IOS="$ROOT/ios"
SCHEME="Camilia"
TEAM_ID="DR4A486VN4"
BUNDLE_ID="com.camilia.app"

echo "==> Preparando Camilia para TestFlight"
echo ""

fail() {
  echo "❌ $1"
  exit 1
}

pass() {
  echo "✅ $1"
}

warn() {
  echo "⚠️  $1"
}

# 1. Dependencias
command -v xcodebuild >/dev/null || fail "Instala Xcode desde el App Store"
command -v xcodegen >/dev/null || warn "XcodeGen no instalado (brew install xcodegen)"

# 2. Secrets
if [ ! -f "$IOS/Secrets.xcconfig" ]; then
  cp "$IOS/Secrets.xcconfig.example" "$IOS/Secrets.xcconfig"
  fail "Crea ios/Secrets.xcconfig con SUPABASE_URL y SUPABASE_ANON_KEY de producción"
fi

if grep -q "TU-PROYECTO" "$IOS/Secrets.xcconfig"; then
  fail "Edita ios/Secrets.xcconfig con credenciales reales de Supabase"
fi
pass "Secrets.xcconfig configurado"

# 3. Icono
if [ ! -f "$IOS/Camilia/Assets.xcassets/AppIcon.appiconset/AppIcon-1024.png" ]; then
  fail "Falta el icono 1024x1024 en AppIcon.appiconset"
fi
pass "Icono de app presente"

# 4. Regenerar proyecto
if command -v xcodegen >/dev/null; then
  echo "==> Regenerando proyecto Xcode..."
  (cd "$IOS" && xcodegen generate)
  pass "Proyecto Xcode regenerado"
fi

# 5. Supabase (opcional)
if command -v supabase >/dev/null; then
  echo ""
  echo "==> Supabase (producción)"
  echo "    supabase link --project-ref tqonknjsepafdrsptlfu"
  echo "    supabase db push"
  echo "    supabase secrets set ANTHROPIC_API_KEY=sk-ant-..."
  echo "    supabase functions deploy claude-chat"
  echo "    supabase functions deploy generate-fingerprint"
  echo "    supabase functions deploy analyze-food"
else
  warn "Supabase CLI no instalado — despliega backend manualmente"
fi

# 6. Validación de build Release
echo ""
echo "==> Validando build Release..."
xcodebuild \
  -project "$IOS/Camilia.xcodeproj" \
  -scheme "$SCHEME" \
  -configuration Release \
  -destination "generic/platform=iOS" \
  -allowProvisioningUpdates \
  CODE_SIGN_IDENTITY="Apple Development" \
  DEVELOPMENT_TEAM="$TEAM_ID" \
  build | xcpretty 2>/dev/null || xcodebuild \
  -project "$IOS/Camilia.xcodeproj" \
  -scheme "$SCHEME" \
  -configuration Release \
  -destination "generic/platform=iOS" \
  -allowProvisioningUpdates \
  DEVELOPMENT_TEAM="$TEAM_ID" \
  build

pass "Build Release exitoso"

echo ""
echo "==> Siguiente paso: subir a TestFlight"
echo ""
echo "Opción A — Xcode (recomendado):"
echo "  1. Abre ios/Camilia.xcodeproj"
echo "  2. Selecciona 'Any iOS Device' como destino"
echo "  3. Product → Archive"
echo "  4. Distribute App → App Store Connect → Upload"
echo ""
echo "Opción B — Línea de comandos:"
echo "  xcodebuild -project ios/Camilia.xcodeproj -scheme Camilia -configuration Release -destination 'generic/platform=iOS' -archivePath build/Camilia.xcarchive archive"
echo "  xcodebuild -exportArchive -archivePath build/Camilia.xcarchive -exportOptionsPlist ios/ExportOptions.plist -exportPath build/export"
echo ""
echo "App Store Connect:"
echo "  - Bundle ID: $BUNDLE_ID"
echo "  - Team ID: $TEAM_ID"
echo "  - Publica política de privacidad en la URL de AppLinks.swift"
echo ""
echo "Guía completa: docs/TESTFLIGHT.md"
