-- Modo dúo: compañero/a de detox con código de invitación y ánimos cruzados.
-- El acceso cross-user (racha del compañero) pasa por la edge function duo-pair,
-- nunca por lectura directa de datos del otro usuario.

CREATE TABLE IF NOT EXISTS public.duo_pairs (
  id UUID PRIMARY KEY DEFAULT gen_random_uuid(),
  user_a UUID NOT NULL REFERENCES auth.users(id) ON DELETE CASCADE,
  user_b UUID REFERENCES auth.users(id) ON DELETE SET NULL,
  invite_code TEXT NOT NULL UNIQUE,
  status TEXT NOT NULL DEFAULT 'pending' CHECK (status IN ('pending', 'active', 'ended')),
  created_at TIMESTAMPTZ NOT NULL DEFAULT NOW()
);

ALTER TABLE public.duo_pairs ENABLE ROW LEVEL SECURITY;

DROP POLICY IF EXISTS "Members see own pair" ON public.duo_pairs;
CREATE POLICY "Members see own pair" ON public.duo_pairs
  FOR SELECT USING (auth.uid() = user_a OR auth.uid() = user_b);

CREATE TABLE IF NOT EXISTS public.duo_nudges (
  id UUID PRIMARY KEY DEFAULT gen_random_uuid(),
  pair_id UUID NOT NULL REFERENCES public.duo_pairs(id) ON DELETE CASCADE,
  from_user UUID NOT NULL REFERENCES auth.users(id) ON DELETE CASCADE,
  to_user UUID NOT NULL REFERENCES auth.users(id) ON DELETE CASCADE,
  message TEXT NOT NULL,
  seen_at TIMESTAMPTZ,
  created_at TIMESTAMPTZ NOT NULL DEFAULT NOW()
);

ALTER TABLE public.duo_nudges ENABLE ROW LEVEL SECURITY;

DROP POLICY IF EXISTS "Recipient reads own nudges" ON public.duo_nudges;
CREATE POLICY "Recipient reads own nudges" ON public.duo_nudges
  FOR SELECT USING (auth.uid() = to_user OR auth.uid() = from_user);

DROP POLICY IF EXISTS "Recipient marks nudges seen" ON public.duo_nudges;
CREATE POLICY "Recipient marks nudges seen" ON public.duo_nudges
  FOR UPDATE USING (auth.uid() = to_user);

CREATE INDEX IF NOT EXISTS idx_duo_nudges_to_user ON public.duo_nudges (to_user, created_at DESC);
CREATE INDEX IF NOT EXISTS idx_duo_pairs_invite ON public.duo_pairs (invite_code);
