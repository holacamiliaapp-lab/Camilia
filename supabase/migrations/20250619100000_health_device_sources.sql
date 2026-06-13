-- Fuentes de dispositivos de salud detectadas vía Apple Health

CREATE TABLE IF NOT EXISTS public.health_device_sources (
  id UUID PRIMARY KEY DEFAULT gen_random_uuid(),
  user_id UUID NOT NULL REFERENCES public.profiles(id) ON DELETE CASCADE,
  source_key TEXT NOT NULL,
  display_name TEXT NOT NULL,
  bundle_id TEXT,
  last_seen_at TIMESTAMPTZ NOT NULL DEFAULT now(),
  metrics_available TEXT[] NOT NULL DEFAULT '{}',
  created_at TIMESTAMPTZ NOT NULL DEFAULT now(),
  updated_at TIMESTAMPTZ NOT NULL DEFAULT now(),
  UNIQUE(user_id, source_key)
);

CREATE INDEX IF NOT EXISTS idx_health_device_sources_user
  ON public.health_device_sources(user_id, last_seen_at DESC);

ALTER TABLE public.health_device_sources ENABLE ROW LEVEL SECURITY;

DROP POLICY IF EXISTS "Users read own device sources" ON public.health_device_sources;
DROP POLICY IF EXISTS "Users insert own device sources" ON public.health_device_sources;
DROP POLICY IF EXISTS "Users update own device sources" ON public.health_device_sources;

CREATE POLICY "Users read own device sources"
  ON public.health_device_sources FOR SELECT
  USING (auth.uid() = user_id);

CREATE POLICY "Users insert own device sources"
  ON public.health_device_sources FOR INSERT
  WITH CHECK (auth.uid() = user_id);

CREATE POLICY "Users update own device sources"
  ON public.health_device_sources FOR UPDATE
  USING (auth.uid() = user_id);
