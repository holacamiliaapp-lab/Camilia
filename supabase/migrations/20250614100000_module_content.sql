-- Planes de contenido estructurado por módulo (generados por IA)

CREATE TABLE IF NOT EXISTS public.module_plans (
  id UUID PRIMARY KEY DEFAULT gen_random_uuid(),
  user_id UUID NOT NULL REFERENCES public.profiles(id) ON DELETE CASCADE,
  module TEXT NOT NULL CHECK (module IN ('sugar', 'anxiety', 'sleep', 'mental', 'habits', 'nutrition', 'fitness')),
  title TEXT NOT NULL,
  goal TEXT,
  payload JSONB NOT NULL DEFAULT '{}',
  generated_at TIMESTAMPTZ NOT NULL DEFAULT now(),
  UNIQUE (user_id, module)
);

CREATE TABLE IF NOT EXISTS public.module_sessions (
  id UUID PRIMARY KEY DEFAULT gen_random_uuid(),
  plan_id UUID NOT NULL REFERENCES public.module_plans(id) ON DELETE CASCADE,
  session_key TEXT NOT NULL,
  title TEXT NOT NULL,
  day_number INTEGER,
  duration_minutes INTEGER,
  payload JSONB NOT NULL DEFAULT '{}',
  sort_order INTEGER NOT NULL DEFAULT 0,
  UNIQUE (plan_id, session_key)
);

CREATE TABLE IF NOT EXISTS public.session_logs (
  id UUID PRIMARY KEY DEFAULT gen_random_uuid(),
  user_id UUID NOT NULL REFERENCES public.profiles(id) ON DELETE CASCADE,
  session_id UUID NOT NULL REFERENCES public.module_sessions(id) ON DELETE CASCADE,
  progress JSONB NOT NULL DEFAULT '{}',
  completed_at TIMESTAMPTZ,
  created_at TIMESTAMPTZ NOT NULL DEFAULT now()
);

CREATE INDEX IF NOT EXISTS idx_module_plans_user ON public.module_plans(user_id);
CREATE INDEX IF NOT EXISTS idx_module_sessions_plan ON public.module_sessions(plan_id, sort_order);
CREATE INDEX IF NOT EXISTS idx_session_logs_user ON public.session_logs(user_id, created_at DESC);

ALTER TABLE public.module_plans ENABLE ROW LEVEL SECURITY;
ALTER TABLE public.module_sessions ENABLE ROW LEVEL SECURITY;
ALTER TABLE public.session_logs ENABLE ROW LEVEL SECURITY;

CREATE POLICY "Users view own module plans" ON public.module_plans FOR SELECT USING (auth.uid() = user_id);
CREATE POLICY "Users insert own module plans" ON public.module_plans FOR INSERT WITH CHECK (auth.uid() = user_id);
CREATE POLICY "Users update own module plans" ON public.module_plans FOR UPDATE USING (auth.uid() = user_id);
CREATE POLICY "Users delete own module plans" ON public.module_plans FOR DELETE USING (auth.uid() = user_id);

CREATE POLICY "Users view own module sessions" ON public.module_sessions FOR SELECT
  USING (EXISTS (SELECT 1 FROM public.module_plans p WHERE p.id = plan_id AND p.user_id = auth.uid()));
CREATE POLICY "Users insert own module sessions" ON public.module_sessions FOR INSERT
  WITH CHECK (EXISTS (SELECT 1 FROM public.module_plans p WHERE p.id = plan_id AND p.user_id = auth.uid()));
CREATE POLICY "Users delete own module sessions" ON public.module_sessions FOR DELETE
  USING (EXISTS (SELECT 1 FROM public.module_plans p WHERE p.id = plan_id AND p.user_id = auth.uid()));

CREATE POLICY "Users view own session logs" ON public.session_logs FOR SELECT USING (auth.uid() = user_id);
CREATE POLICY "Users insert own session logs" ON public.session_logs FOR INSERT WITH CHECK (auth.uid() = user_id);
CREATE POLICY "Users update own session logs" ON public.session_logs FOR UPDATE USING (auth.uid() = user_id);
