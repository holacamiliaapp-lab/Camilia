-- Seguro de racha: 1 protector al mes para usuarios premium.
-- Si el usuario falla exactamente 1 día, la racha se mantiene y se gasta el protector.

ALTER TABLE public.profiles
  ADD COLUMN IF NOT EXISTS streak_protector_used_month TEXT;

ALTER TABLE public.user_modules
  ADD COLUMN IF NOT EXISTS protected_at TIMESTAMPTZ;

COMMENT ON COLUMN public.profiles.streak_protector_used_month IS
  'Mes (YYYY-MM) en el que se usó el protector de racha. NULL = disponible.';
COMMENT ON COLUMN public.user_modules.protected_at IS
  'Última vez que el seguro de racha protegió la racha de este módulo.';
