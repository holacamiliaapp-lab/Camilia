-- Lecturas de glucosa sincronizadas desde HealthKit (CGM/tiras vía Apple Salud)

CREATE TABLE IF NOT EXISTS public.glucose_readings (
  id UUID PRIMARY KEY DEFAULT gen_random_uuid(),
  user_id UUID NOT NULL REFERENCES public.profiles(id) ON DELETE CASCADE,
  value_mg_dl NUMERIC NOT NULL,
  source TEXT,
  recorded_at TIMESTAMPTZ NOT NULL,
  created_at TIMESTAMPTZ NOT NULL DEFAULT now(),
  UNIQUE(user_id, recorded_at)
);

CREATE INDEX IF NOT EXISTS idx_glucose_readings_user_recorded
  ON public.glucose_readings(user_id, recorded_at DESC);

ALTER TABLE public.glucose_readings ENABLE ROW LEVEL SECURITY;

DROP POLICY IF EXISTS "Users read own glucose readings" ON public.glucose_readings;
DROP POLICY IF EXISTS "Users insert own glucose readings" ON public.glucose_readings;
DROP POLICY IF EXISTS "Users update own glucose readings" ON public.glucose_readings;

CREATE POLICY "Users read own glucose readings"
  ON public.glucose_readings FOR SELECT
  USING (auth.uid() = user_id);

CREATE POLICY "Users insert own glucose readings"
  ON public.glucose_readings FOR INSERT
  WITH CHECK (auth.uid() = user_id);

CREATE POLICY "Users update own glucose readings"
  ON public.glucose_readings FOR UPDATE
  USING (auth.uid() = user_id);
