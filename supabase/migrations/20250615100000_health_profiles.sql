-- Perfiles de salud y módulo glucosa (idempotente)

CREATE TABLE IF NOT EXISTS public.health_profiles (
  user_id UUID PRIMARY KEY REFERENCES public.profiles(id) ON DELETE CASCADE,
  conditions TEXT[] NOT NULL DEFAULT '{}',
  details JSONB NOT NULL DEFAULT '{}',
  dietary_flags JSONB NOT NULL DEFAULT '{}',
  coach_dossier TEXT,
  created_at TIMESTAMPTZ NOT NULL DEFAULT now(),
  updated_at TIMESTAMPTZ NOT NULL DEFAULT now()
);

CREATE TABLE IF NOT EXISTS public.module_profiles (
  id UUID PRIMARY KEY DEFAULT gen_random_uuid(),
  user_id UUID NOT NULL REFERENCES public.profiles(id) ON DELETE CASCADE,
  module TEXT NOT NULL,
  payload JSONB NOT NULL DEFAULT '{}',
  questionnaire_answers JSONB NOT NULL DEFAULT '{}',
  coach_dossier TEXT,
  created_at TIMESTAMPTZ NOT NULL DEFAULT now(),
  updated_at TIMESTAMPTZ NOT NULL DEFAULT now(),
  UNIQUE (user_id, module)
);

ALTER TABLE public.food_logs
  ADD COLUMN IF NOT EXISTS carbs_grams REAL,
  ADD COLUMN IF NOT EXISTS fiber_grams REAL,
  ADD COLUMN IF NOT EXISTS sodium_mg REAL,
  ADD COLUMN IF NOT EXISTS glycemic_note TEXT,
  ADD COLUMN IF NOT EXISTS allergen_flags JSONB DEFAULT '[]';

ALTER TABLE public.module_plans DROP CONSTRAINT IF EXISTS module_plans_module_check;
ALTER TABLE public.module_plans ADD CONSTRAINT module_plans_module_check
  CHECK (module IN ('sugar', 'anxiety', 'sleep', 'mental', 'habits', 'nutrition', 'fitness', 'glucose'));

ALTER TABLE public.user_modules DROP CONSTRAINT IF EXISTS user_modules_module_check;
ALTER TABLE public.user_modules ADD CONSTRAINT user_modules_module_check
  CHECK (module IN ('sugar', 'anxiety', 'sleep', 'mental', 'habits', 'nutrition', 'fitness', 'glucose'));

CREATE INDEX IF NOT EXISTS idx_module_profiles_user ON public.module_profiles(user_id, module);
CREATE INDEX IF NOT EXISTS idx_health_profiles_conditions ON public.health_profiles USING GIN (conditions);

ALTER TABLE public.health_profiles ENABLE ROW LEVEL SECURITY;
ALTER TABLE public.module_profiles ENABLE ROW LEVEL SECURITY;

DROP POLICY IF EXISTS "Users view own health profile" ON public.health_profiles;
DROP POLICY IF EXISTS "Users insert own health profile" ON public.health_profiles;
DROP POLICY IF EXISTS "Users update own health profile" ON public.health_profiles;
CREATE POLICY "Users view own health profile" ON public.health_profiles FOR SELECT USING (auth.uid() = user_id);
CREATE POLICY "Users insert own health profile" ON public.health_profiles FOR INSERT WITH CHECK (auth.uid() = user_id);
CREATE POLICY "Users update own health profile" ON public.health_profiles FOR UPDATE USING (auth.uid() = user_id);

DROP POLICY IF EXISTS "Users view own module profiles" ON public.module_profiles;
DROP POLICY IF EXISTS "Users insert own module profiles" ON public.module_profiles;
DROP POLICY IF EXISTS "Users update own module profiles" ON public.module_profiles;
CREATE POLICY "Users view own module profiles" ON public.module_profiles FOR SELECT USING (auth.uid() = user_id);
CREATE POLICY "Users insert own module profiles" ON public.module_profiles FOR INSERT WITH CHECK (auth.uid() = user_id);
CREATE POLICY "Users update own module profiles" ON public.module_profiles FOR UPDATE USING (auth.uid() = user_id);

DROP TRIGGER IF EXISTS health_profiles_updated_at ON public.health_profiles;
CREATE TRIGGER health_profiles_updated_at BEFORE UPDATE ON public.health_profiles
  FOR EACH ROW EXECUTE FUNCTION public.update_updated_at();

DROP TRIGGER IF EXISTS module_profiles_updated_at ON public.module_profiles;
CREATE TRIGGER module_profiles_updated_at BEFORE UPDATE ON public.module_profiles
  FOR EACH ROW EXECUTE FUNCTION public.update_updated_at();
