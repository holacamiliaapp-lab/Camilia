# Camilia for Teams — Panel B2B

Panel web mínimo para administradores de organizaciones (Next.js App Router + Supabase).

## Qué hace

- **Login de admin**: con email y contraseña de Supabase Auth. El email debe coincidir con `organizations.admin_email`.
- **Códigos de activación**: generar y listar códigos que los empleados canjean en la app iOS (Ajustes → «Tengo un código de empresa»).
- **Métricas agregadas y anónimas**: usuarios activos, sesiones completadas y antojos superados en 30 días. Con k-anonimato: solo se muestran a partir de 5 usuarios, nunca datos individuales (GDPR-safe).

## Puesta en marcha

```bash
cd web
npm install
cp .env.local.example .env.local   # rellena URL y anon key de Supabase
npm run dev
```

## Alta de una organización (manual, desde Supabase)

1. Crea el usuario admin en Supabase Auth (email + contraseña).
2. Inserta la organización:

```sql
INSERT INTO organizations (name, admin_email, seats, premium_days)
VALUES ('Mi Empresa SL', 'admin@miempresa.com', 25, 365);
```

3. El admin ya puede entrar al panel y generar códigos.

## Rutas adicionales (crecimiento)

| Ruta | Descripción |
|------|-------------|
| `/quiz` | Funnel de adquisición: 8 preguntas → perfil → Stripe Checkout (`?lang=en` para inglés) |
| `/quiz/success` | Confirmación post-pago + magic link Supabase |
| `/admin` | Dashboard interno (MRR, DAU, funnel). Requiere email en `ADMIN_EMAILS` |
| `/teams` | B2B self-serve: compra de plazas con Stripe |

## Secrets de Supabase (edge functions)

- `ADMIN_EMAILS` — emails con acceso a `/admin` y `growth-metrics`
- `STRIPE_SECRET_KEY`, `STRIPE_WEBHOOK_SECRET`
- `STRIPE_PRICE_MONTHLY`, `STRIPE_PRICE_YEARLY`, `STRIPE_PRICE_TEAMS_SEAT`

Despliega `stripe-webhook` con `--no-verify-jwt` (Stripe no envía JWT).

## Despliegue

Recomendado: Vercel. Configura las variables de entorno y despliega la carpeta `web/`.
