#!/bin/bash
set -euo pipefail

ROOT="$(cd "$(dirname "$0")/.." && pwd)"
cd "$ROOT"

echo "==> Camilia Setup"

# 1. Verificar dependencias
command -v supabase >/dev/null || { echo "Instala Supabase CLI: brew install supabase/tap/supabase"; exit 1; }
command -v xcodebuild >/dev/null || { echo "Instala Xcode desde el App Store"; exit 1; }

# 2. Generar proyecto Xcode con XcodeGen si está disponible
if command -v xcodegen >/dev/null; then
  echo "==> Generando proyecto Xcode..."
  cd ios && xcodegen generate && cd ..
else
  echo "⚠️  XcodeGen no instalado. Instálalo con: brew install xcodegen"
  echo "   Luego ejecuta: cd ios && xcodegen generate"
fi

# 3. Configurar variables de entorno
if [ ! -f .env ]; then
  cp .env.example .env
  echo "==> Creado .env — edítalo con tus credenciales"
fi

# 4. Iniciar Supabase local (opcional)
echo "==> Para iniciar Supabase local: supabase start"
echo "==> Para aplicar migraciones: supabase db push"
echo "==> Para desplegar Edge Functions:"
echo "    supabase secrets set ANTHROPIC_API_KEY=sk-ant-..."
echo "    supabase functions deploy claude-chat"
echo "    supabase functions deploy generate-fingerprint"
echo "    supabase functions deploy analyze-food"
echo "    supabase functions deploy generate-module-content"
echo "    supabase functions deploy generate-wellness-brief"

echo ""
echo "✅ Setup completado. Abre ios/Camilia.xcodeproj en Xcode."
