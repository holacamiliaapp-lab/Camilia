# Guía TestFlight — Camilia

## Resumen rápido

```bash
chmod +x scripts/prepare-testflight.sh
./scripts/prepare-testflight.sh
```

Luego en Xcode: **Product → Archive → Distribute App → App Store Connect**.

---

## Pre-requisitos

| Requisito | Estado |
|-----------|--------|
| Cuenta Apple Developer ($99/año) | Necesario |
| Xcode 15+ | Instalado |
| Team ID `DR4A486VN4` | Configurado en `project.yml` |
| Bundle ID `com.camilia.app` | Configurado |
| `ios/Secrets.xcconfig` con Supabase producción | Verificar |
| Icono 1024×1024 | Incluido en Assets |
| Edge Functions desplegadas | Recomendado |

---

## Paso 1 — Apple Developer Portal

En [developer.apple.com](https://developer.apple.com/account):

### App ID principal
1. **Identifiers → + → App IDs**
2. Bundle ID: `com.camilia.app`
3. Capabilities a habilitar:
   - **App Groups** → `group.com.camilia.app`
   - **In-App Purchase**
   - **HealthKit** (opcional, para correlación de datos)
   - **Siri** (App Intents ya incluidos en el código)

### App ID del widget
1. Bundle ID: `com.camilia.app.widget`
2. Misma App Group: `group.com.camilia.app`

### App Group
1. **Identifiers → App Groups → +**
2. ID: `group.com.camilia.app`

### Productos IAP (App Store Connect)
Crear en **Subscriptions** antes de probar compras:

| Product ID | Precio | Periodo |
|------------|--------|---------|
| `com.camilia.app.premium.monthly` | 12,99 € | Mensual — todos los módulos |
| `com.camilia.app.premium.yearly` | 109,99 € | Anual — todo incluido |

### Oferta introductoria (7 días gratis)

En App Store Connect → **Subscriptions** → grupo Premium → **Premium Mensual**:

1. Pestaña **Introductory Offers** → **+**
2. Tipo: **Free Trial**
3. Duración: **1 week** (7 días)
4. Disponibilidad: todos los territorios donde vendes la app
5. Guardar y enviar a revisión junto con la suscripción

Recomendación: trial solo en el plan **mensual**; el anual puede venderse sin trial.

### Probar el trial en Xcode (StoreKit)

1. El archivo [`ios/Configuration.storekit`](../ios/Configuration.storekit) incluye `introductoryOffer` de 7 días en el plan mensual.
2. **Product → Scheme → Edit Scheme → Run → Options → StoreKit Configuration** → `Configuration.storekit`
3. En la app: Ajustes → Ver planes Premium → botón **Prueba 7 días gratis**
4. Para simular expiración: **Debug → StoreKit → Time Rate** o avanzar tiempo en StoreKit Transaction Manager

---

## Paso 2 — App Store Connect

1. [appstoreconnect.apple.com](https://appstoreconnect.apple.com) → **Apps → +**
2. Nombre: **Camilia**
3. Bundle ID: `com.camilia.app`
4. SKU: `camilia-ios`
5. Idioma principal: **Español**

### Información obligatoria para TestFlight

| Campo | Valor sugerido |
|-------|----------------|
| **Privacy Policy URL** | Publica `docs/legal/privacy-policy.md` y pon la URL en `AppLinks.swift` |
| **Categoría** | Health & Fitness |
| **Copyright** | © 2026 Tu nombre o empresa |
| **Contacto** | soporte@camilia.app |

### Export compliance (cifrado)
La app ya declara `ITSAppUsesNonExemptEncryption = false` en Info.plist.
En App Store Connect, responde **No** a "¿Usa cifrado?" (solo HTTPS estándar).

---

## Paso 3 — Backend Supabase (producción)

```bash
cd camilia
supabase link --project-ref tqonknjsepafdrsptlfu
supabase db push
supabase secrets set ANTHROPIC_API_KEY=sk-ant-TU-KEY
supabase functions deploy claude-chat
supabase functions deploy generate-fingerprint
supabase functions deploy analyze-food
```

Verifica en Supabase Dashboard → Authentication → Providers:
- Email habilitado
- "Confirm email" según tu preferencia (desactivado para beta interna)

---

## Paso 4 — Configurar Xcode

1. Abre `ios/Camilia.xcodeproj`
2. Target **Camilia** → **Signing & Capabilities**
   - Team: **Kevin Santiago Correa Villa** (DR4A486VN4)
   - Automatically manage signing: ✅
3. Repite para target **CamiliaWidget**
4. Verifica que `Secrets.xcconfig` tenga la URL y anon key de **producción**

> **Importante:** En `.xcconfig`, la URL debe usar `SLASH = /` y `https:$(SLASH)$(SLASH)...` porque `//` es comentario.

---

## Paso 5 — Archivar y subir

### Desde Xcode (recomendado)

1. Selecciona destino: **Any iOS Device (arm64)**
2. Scheme: **Camilia** (no CamiliaWidget)
3. **Product → Archive**
4. En Organizer: **Distribute App**
5. **App Store Connect → Upload**
6. Espera 5–15 min en App Store Connect → **TestFlight**

### Desde terminal

```bash
cd ios
xcodebuild -project Camilia.xcodeproj \
  -scheme Camilia \
  -configuration Release \
  -destination 'generic/platform=iOS' \
  -archivePath ../build/Camilia.xcarchive \
  archive

xcodebuild -exportArchive \
  -archivePath ../build/Camilia.xcarchive \
  -exportOptionsPlist ExportOptions.plist \
  -exportPath ../build/export
```

---

## Paso 6 — TestFlight beta

### Testers internos (hasta 100)
App Store Connect → TestFlight → **Internal Testing** → añade tu Apple ID.

### Testers externos (hasta 10 000)
Requiere **Beta App Review** (1–2 días). Añade notas:

> Camilia es un coach de IA para reducir antojos de azúcar. Cuenta de prueba: [email] / [password]. El modo SOS se activa desde Inicio o diciendo "Tengo antojo de azúcar" a Siri.

### Qué probar

- [ ] Registro e inicio de sesión
- [ ] Onboarding Sugar Fingerprint completo
- [ ] Chat con Camilia (3 mensajes/día en free)
- [ ] Modo SOS
- [ ] Widget en pantalla de inicio
- [ ] Compras IAP en sandbox (Settings → App Store → Sandbox Account)
- [ ] Apple Health (dispositivo físico)

---

## Paso 7 — App Store Listing (cuando salgas de beta)

**Título:** Camilia — Deja el Azúcar con IA

**Subtítulo:** Coach personal para tus antojos

**Keywords:** camilia, azúcar, antojos, coach, salud, bienestar, sin azúcar

**Screenshots necesarios:**
- iPhone 6.7" (iPhone 15 Pro Max)
- iPhone 6.5" (iPhone 11 Pro Max)
- iPhone 5.5" (opcional)

**Disclaimer médico** (ya en la app):
> Camilia no sustituye consejo médico o nutricional profesional.

---

## Checklist onboarding salud y módulos

Probar manualmente antes de enviar a beta:

### Persona T2 diabético
- [ ] Onboarding: seleccionar diabetes T2 + follow-up CGM/tiras
- [ ] `details.monitoreo_glucosa` visible en Ajustes → Mi perfil de salud
- [ ] Módulo Glucosa aparece en áreas de foco
- [ ] Home: hábitos y tip glucémico (no genérico de agua)
- [ ] Modos contextuales: supermercado/fiesta con overlays de salud
- [ ] SOS: paso extra de revisar glucosa si hay condición

### Persona celiaquía
- [ ] Follow-up «evitas gluten estrictamente»
- [ ] Food log / analyze-food menciona gluten
- [ ] Playbook supermercado incluye sello sin gluten

### Persona foco gimnasio (sin condiciones)
- [ ] FitnessHubCard con modos pre/post gym
- [ ] Hábitos de fitness (no genéricos)
- [ ] `module_profiles` con micro_habits de gimnasio tras onboarding

### Persona foco ansiedad
- [ ] Modos: Ansiedad social / Momento de pánico
- [ ] Playbook con grounding 5-4-3-2-1
- [ ] Protocolo diario con sesión del seed de ansiedad

### Checklist contenidos por módulo (8/8, sin red)

Probar en modo avión o sin plan IA remoto — debe cargar plan estático:

| Módulo | Hub header | Sesión de hoy | Completar | Progreso |
|--------|------------|---------------|-----------|----------|
| Azúcar | Gatillos + swap + recaída | Anti-antojo + checklist | ✓ | Día avanza |
| Glucosa | Tip + Food log | Plato + caminata | ✓ | Día avanza |
| Ansiedad | Técnica 60s + modos | Respiración/grounding | ✓ | Día avanza |
| Sueño | Hora objetivo + wind-down | Pasos guiados | ✓ | Día avanza |
| Mental | Escala ánimo + journal | CBT + diario | ✓ | mood en log |
| Hábitos | Racha + ancla | Checklist + stack | ✓ | % semana |
| Nutrición | Comida del día | Meals + Food log | ✓ | Día avanza |
| Gimnasio | HealthKit resumen | WorkoutSessionView | ✓ | Día avanza |

Pasos por módulo:
1. Home → protocolo «Empezar sesión» abre sesión real (no hub vacío)
2. Hub del módulo muestra header propio + lista de sesiones
3. Completar sesión → protocolo marca paso 1 hecho
4. Build Release: `xcodebuild -scheme Camilia -configuration Release -destination 'generic/platform=iOS' build`

### Deploy Supabase (requerido para perfiles)

**Edge Functions** (todas las del plan de salud):
```bash
supabase functions deploy generate-health-profile generate-module-profile generate-fingerprint
supabase functions deploy analyze-food generate-wellness-brief generate-module-content claude-chat
supabase functions deploy replan-after-relapse generate-clinical-report evolve-profiles
```

**Migraciones** — si `supabase db push` falla con timeout al pooler (`aws-*-pooler.supabase.com`):

1. **Opción A (recomendada):** conexión directa
   ```bash
   export SUPABASE_DB_PASSWORD='...'   # Dashboard → Settings → Database
   chmod +x scripts/db-push-direct.sh
   ./scripts/db-push-direct.sh
   ```

2. **Opción B:** SQL Editor en el dashboard  
   Copia y ejecuta el contenido de [`supabase/migrations/20250615100000_health_profiles.sql`](../supabase/migrations/20250615100000_health_profiles.sql) si aún no existe `health_profiles` / `module_profiles`.

3. **Opción C:** revisar red del proyecto  
   Dashboard → **Database → Settings → Network restrictions** — tu IP debe poder conectar al puerto 5432.

El aviso `Docker is not running` en deploy de functions es normal; el deploy a la nube sigue funcionando.

---

## KPIs beta

| Métrica | Objetivo |
|---------|----------|
| Retención D7 | > 40% |
| Antojos superados/semana | > 3 |
| Conversaciones/semana | > 5 |
| Retorno post-recaída 24h | > 80% |

---

## Problemas frecuentes

| Error | Solución |
|-------|----------|
| Signing / App Groups en rojo | Crea App Group en Developer Portal y regenera perfiles |
| "No se ha encontrado ningún servidor" | Revisa `Secrets.xcconfig` — URL truncada por `//` |
| Archive falla en widget | Asegura Team en ambos targets |
| IAP no aparecen | Crea productos en App Store Connect y espera ~1 h |
| TestFlight "Missing Compliance" | Responde export compliance en App Store Connect |
