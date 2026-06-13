-- Camilia: módulos de bienestar, métricas beta y áreas de foco

ALTER TABLE public.profiles
  ADD COLUMN IF NOT EXISTS focus_areas JSONB NOT NULL DEFAULT '["sugar"]',
  ADD COLUMN IF NOT EXISTS active_module TEXT NOT NULL DEFAULT 'sugar';

CREATE TABLE IF NOT EXISTS public.user_modules (
  user_id UUID NOT NULL REFERENCES public.profiles(id) ON DELETE CASCADE,
  module TEXT NOT NULL CHECK (module IN ('sugar', 'anxiety', 'sleep', 'mental', 'habits', 'nutrition')),
  is_active BOOLEAN NOT NULL DEFAULT true,
  current_streak INTEGER NOT NULL DEFAULT 0,
  longest_streak INTEGER NOT NULL DEFAULT 0,
  last_check_in TIMESTAMPTZ,
  metadata JSONB NOT NULL DEFAULT '{}',
  created_at TIMESTAMPTZ NOT NULL DEFAULT now(),
  updated_at TIMESTAMPTZ NOT NULL DEFAULT now(),
  PRIMARY KEY (user_id, module)
);

CREATE TABLE IF NOT EXISTS public.usage_events (
  id UUID PRIMARY KEY DEFAULT gen_random_uuid(),
  user_id UUID NOT NULL REFERENCES public.profiles(id) ON DELETE CASCADE,
  event_type TEXT NOT NULL,
  module TEXT,
  metadata JSONB NOT NULL DEFAULT '{}',
  created_at TIMESTAMPTZ NOT NULL DEFAULT now()
);

CREATE INDEX IF NOT EXISTS idx_usage_events_user_created ON public.usage_events(user_id, created_at DESC);
CREATE INDEX IF NOT EXISTS idx_user_modules_user ON public.user_modules(user_id);

CREATE TRIGGER user_modules_updated_at BEFORE UPDATE ON public.user_modules
  FOR EACH ROW EXECUTE FUNCTION public.update_updated_at();

ALTER TABLE public.user_modules ENABLE ROW LEVEL SECURITY;
ALTER TABLE public.usage_events ENABLE ROW LEVEL SECURITY;

CREATE POLICY "Users can view own modules" ON public.user_modules FOR SELECT USING (auth.uid() = user_id);
CREATE POLICY "Users can insert own modules" ON public.user_modules FOR INSERT WITH CHECK (auth.uid() = user_id);
CREATE POLICY "Users can update own modules" ON public.user_modules FOR UPDATE USING (auth.uid() = user_id);

CREATE POLICY "Users can view own usage events" ON public.usage_events FOR SELECT USING (auth.uid() = user_id);
CREATE POLICY "Users can insert own usage events" ON public.usage_events FOR INSERT WITH CHECK (auth.uid() = user_id);
