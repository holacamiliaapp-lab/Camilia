# Métricas beta TestFlight — Camilia

## Eventos registrados (`usage_events`)

| Evento | Cuándo |
|--------|--------|
| `app_open` | Al abrir la app |
| `onboarding_complete` | Termina onboarding |
| `module_activated` | Usuario cambia módulo activo |
| `coach_message` | Envía mensaje al coach |
| `sos_started` | Inicia modo SOS |

## KPIs objetivo (Fase 0)

| Métrica | Objetivo | Cómo medir |
|---------|----------|------------|
| Retención D7 | > 40% | Usuarios con `app_open` día 7 / día 0 |
| Mensajes/semana | > 5 | `coach_message` por usuario activo |
| Módulos usados | ≥ 1.5 | Distintos `module` en eventos |

## Consulta SQL (Supabase SQL Editor)

```sql
-- Retención D7 aproximada
WITH first_open AS (
  SELECT user_id, MIN(created_at::date) AS d0
  FROM usage_events WHERE event_type = 'app_open'
  GROUP BY user_id
)
SELECT COUNT(*) FILTER (WHERE e.created_at::date = f.d0 + 7) * 100.0 / COUNT(*)
FROM first_open f
LEFT JOIN usage_events e ON e.user_id = f.user_id AND e.event_type = 'app_open';
```
