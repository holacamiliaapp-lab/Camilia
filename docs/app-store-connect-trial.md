# Configurar trial de 7 días en App Store Connect

Pasos manuales para activar la prueba gratuita de Camilia Premium.

## Requisitos

- Suscripciones `com.camilia.app.premium.monthly` y `.yearly` creadas en App Store Connect
- Estado de suscripción: **Ready to Submit** o **Approved**

## Pasos

1. Entra en [App Store Connect](https://appstoreconnect.apple.com)
2. **Apps** → **Camilia** → **Subscriptions**
3. Abre el grupo **Premium**
4. Selecciona **Camilia Premium Mensual** (`com.camilia.app.premium.monthly`)
5. **Introductory Offers** → **+** (Create Introductory Offer)
6. Configura:
   - **Countries or Regions:** todos los que uses
   - **Offer Type:** Free
   - **Duration:** 1 Week
   - **Offer Name:** Trial 7 días (interno)
7. Guarda y asocia a la versión de la app en revisión si Apple lo solicita

## Notas

- El usuario debe confirmar con su Apple ID; Apple cobrará al finalizar el trial si no cancela.
- Un usuario solo puede usar la oferta introductoria **una vez** por grupo de suscripción.
- En TestFlight, el trial solo aparece cuando la oferta está aprobada en App Store Connect. Para desarrollo local usa `Configuration.storekit`.

## Verificación

Tras publicar la oferta, en un dispositivo de prueba:

1. Abre Camilia → Ajustes → Ver planes Premium
2. Debe aparecer **7 DÍAS GRATIS** y el botón de prueba
3. Tras suscribirte, `profiles.is_premium` = true y `premium_expires_at` ≈ +7 días en Supabase
