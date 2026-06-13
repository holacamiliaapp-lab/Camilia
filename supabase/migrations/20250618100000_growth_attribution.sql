-- Crecimiento: atribución de adquisición, idioma, leads del funnel web
-- y lista de espera del tier alto.

ALTER TABLE public.profiles
  ADD COLUMN IF NOT EXISTS acquisition_source TEXT,
  ADD COLUMN IF NOT EXISTS acquisition_campaign TEXT,
  ADD COLUMN IF NOT EXISTS language TEXT NOT NULL DEFAULT 'es';

-- Leads del quiz web (pre-registro): se vinculan al usuario al activarse premium
CREATE TABLE IF NOT EXISTS public.web_leads (
  id UUID PRIMARY KEY DEFAULT gen_random_uuid(),
  email TEXT,
  quiz_answers JSONB NOT NULL DEFAULT '{}',
  profile_type TEXT,
  utm_source TEXT,
  utm_campaign TEXT,
  utm_medium TEXT,
  language TEXT NOT NULL DEFAULT 'es',
  converted_at TIMESTAMPTZ,
  created_at TIMESTAMPTZ NOT NULL DEFAULT NOW()
);

ALTER TABLE public.web_leads ENABLE ROW LEVEL SECURITY;

-- El quiz web (anónimo) puede crear leads; la lectura queda solo para service role
DROP POLICY IF EXISTS "Anyone can create web leads" ON public.web_leads;
CREATE POLICY "Anyone can create web leads" ON public.web_leads
  FOR INSERT TO anon WITH CHECK (TRUE);

-- Lista de espera Camilia+ (coaching humano) para validar demanda
CREATE TABLE IF NOT EXISTS public.waitlist (
  id UUID PRIMARY KEY DEFAULT gen_random_uuid(),
  user_id UUID NOT NULL REFERENCES auth.users(id) ON DELETE CASCADE,
  product TEXT NOT NULL DEFAULT 'coach_plus',
  note TEXT,
  created_at TIMESTAMPTZ NOT NULL DEFAULT NOW(),
  UNIQUE (user_id, product)
);

ALTER TABLE public.waitlist ENABLE ROW LEVEL SECURITY;

DROP POLICY IF EXISTS "Users manage own waitlist" ON public.waitlist;
CREATE POLICY "Users manage own waitlist" ON public.waitlist
  FOR ALL USING (auth.uid() = user_id) WITH CHECK (auth.uid() = user_id);

CREATE INDEX IF NOT EXISTS idx_web_leads_created ON public.web_leads (created_at DESC);
CREATE INDEX IF NOT EXISTS idx_web_leads_email ON public.web_leads (email);
