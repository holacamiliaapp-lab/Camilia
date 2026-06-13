# Camilia — Tu coach de bienestar todo en uno

Una suscripción. Todo tu bienestar: azúcar, glucosa, ansiedad, sueño, salud mental, hábitos y nutrición.

## Características

- **Módulos de bienestar** — Azúcar (ancla), glucosa, ansiedad, sueño, salud mental, hábitos y nutrición
- **Perfil de salud** — Diabetes, prediabetes, hipertensión, celiaquía y SOP adaptan nutrición, SOS y playbooks
- **Sugar Fingerprint** — Perfil personalizado generado por IA
- **Camilia con memoria** — Coach que recuerda tu historial en cada módulo
- **Modo SOS** — Intervención en tiempo real con voz (Premium)
- **Apple Health** — Sueño, actividad y glucosa (CGM/tiras vía Salud)
- **Camilia te sugiere** — Nudges proactivos según horas críticas y estado del día
- **Pronóstico de antojos** — Predicción conductual diaria tipo «parte del tiempo» con ventana de riesgo
- **Camilia Wrapped** — Card semanal compartible con tus victorias (estilo Spotify Wrapped)
- **Bóveda de voz** — Graba 20s tras vencer un antojo; tu propia voz suena en el siguiente SOS (solo en tu dispositivo)
- **Tu yo del futuro** — Chatea con tu versión a 90 días, construida desde tu propio fingerprint
- **Live Activity en hora crítica** — Countdown de tu ventana vulnerable en la pantalla de bloqueo con «Surfear ahora»
- **Escaneo de estantería** — Foto a la estantería del súper y ranking de la mejor opción para tu perfil
- **Correlación comida-glucosa** — Picos tras comidas registradas
- **Informe para tu médico** — PDF 30 días exportable
- **Nutrición** — Escáner de azúcar oculta, OCR y registro de comidas
- **Widget + Siri** — Acceso rápido desde la pantalla de inicio
- **Paywall personalizado** — La propuesta Premium abre con tu hora crítica y tus gatillos
- **Seguro de racha** — 1 protector al mes (Premium): si fallas un día, la racha se mantiene
- **Check-in de voz nocturno** — 30 segundos contando tu día que alimentan el pronóstico de mañana
- **Temporadas de contenido** — Tema editorial mensual que colorea los planes IA
- **Programa 90 días** — Compra única con recompensa de 1 mes Premium al completar el 80%
- **Certificado de 8 semanas** — Compartible + código regalo de 1 mes Premium para un amigo
- **Modo dúo** — Compañero/a de detox con rachas mutuas y ánimos cruzados
- **Camilia for Teams (B2B)** — Códigos de empresa canjeables y panel web con métricas anónimas (`web/`)

### Crecimiento (200K€/mes)

- **RevenueCat (observer)** — Cohortes, LTV y conversión sin tocar StoreKit (`AnalyticsService`)
- **Funnel web** — Quiz de 8 preguntas en `web/app/quiz` con UTM, paywall web y Stripe Checkout
- **Stripe webhook** — Activa premium por email tras pago web; B2B self-serve en `web/app/teams`
- **Dashboard admin** — MRR, DAU/WAU, funnel por fuente en `web/app/admin` (vía `growth-metrics`)
- **Referidos** — Código permanente: 14 días para el invitado, 1 mes para ti cuando paga
- **Inglés** — `Localizable.xcstrings` + prompts Claude en idioma del perfil + quiz ES/EN
- **Camilia+** — Lista de espera para tier con nutricionista humana (validación de demanda)

## Stack

| Capa | Tecnología |
|------|-----------|
| iOS | SwiftUI, SwiftData, HealthKit, WidgetKit, StoreKit 2 |
| Backend | Supabase (Auth, Postgres, Edge Functions) |
| IA | Claude API (Sonnet) vía proxy seguro |

## Estructura del proyecto

```
camilia/
├── ios/                    # App iOS SwiftUI + Widget
│   ├── Camilia/            # Código fuente principal
│   ├── CamiliaWidget/      # Widget de pantalla de inicio
│   └── project.yml         # XcodeGen config
├── supabase/
│   ├── migrations/         # Esquema de base de datos
│   └── functions/          # Edge Functions (Claude proxy)
├── docs/                   # TestFlight y lanzamiento
└── scripts/setup.sh        # Script de configuración
```

## Inicio rápido

### 1. Clonar y configurar

```bash
cd camilia
cp .env.example .env
# Editar .env con tus credenciales de Supabase
```

### 2. Supabase

```bash
supabase start                    # Desarrollo local
supabase db push                  # Aplicar migraciones
supabase secrets set ANTHROPIC_API_KEY=sk-ant-...
supabase functions deploy claude-chat
supabase functions deploy generate-fingerprint
supabase functions deploy analyze-food
supabase functions deploy generate-module-content
supabase functions deploy generate-wellness-brief
supabase functions deploy generate-health-profile
supabase functions deploy replan-after-relapse generate-clinical-report evolve-profiles
supabase functions deploy generate-module-profile
```

### 3. iOS

```bash
brew install xcodegen             # Si no lo tienes
cd ios && xcodegen generate
open Camilia.xcodeproj
```

Configura en Xcode Build Settings:
- `SUPABASE_URL`
- `SUPABASE_ANON_KEY`

### 4. Ejecutar

Selecciona un simulador o dispositivo y pulsa Run (⌘R).

## Modelo freemium

| Gratis | Premium (12,99 €/mes · 109,99 €/año) |
|--------|--------------------------------------|
| Sugar Fingerprint | Todos los módulos |
| 1 módulo activo | Cambio ilimitado entre áreas |
| 3 mensajes/día (total) | Coach ilimitado |
| 1 SOS/día | SOS con voz en cualquier módulo |
| | Health, OCR, widget y Live Activity |

## Seguridad

- La API key de Claude **nunca** va en la app iOS
- Todas las llamadas a Claude pasan por Edge Functions con auth JWT
- RLS habilitado en todas las tablas de Supabase
- Datos de salud con consentimiento granular de HealthKit

## TestFlight

```bash
./scripts/prepare-testflight.sh   # Valida config y build Release
```

Luego en Xcode: **Product → Archive → App Store Connect**.

- [Guía completa TestFlight](docs/TESTFLIGHT.md)
- [Política de privacidad](docs/legal/privacy-policy.md)
- [Términos de uso](docs/legal/terms-of-use.md)

## Disclaimer

Camilia no sustituye consejo médico o nutricional profesional.
