-- Programa 90 días (compra única) + códigos regalo de la certificación.

CREATE TABLE IF NOT EXISTS public.program_enrollments (
  id UUID PRIMARY KEY DEFAULT gen_random_uuid(),
  user_id UUID NOT NULL REFERENCES auth.users(id) ON DELETE CASCADE,
  started_at TIMESTAMPTZ NOT NULL DEFAULT NOW(),
  sessions_completed INT NOT NULL DEFAULT 0,
  reward_claimed_at TIMESTAMPTZ,
  created_at TIMESTAMPTZ NOT NULL DEFAULT NOW(),
  UNIQUE (user_id)
);

ALTER TABLE public.program_enrollments ENABLE ROW LEVEL SECURITY;

DROP POLICY IF EXISTS "Users manage own enrollment" ON public.program_enrollments;
CREATE POLICY "Users manage own enrollment" ON public.program_enrollments
  FOR ALL USING (auth.uid() = user_id) WITH CHECK (auth.uid() = user_id);

-- Códigos regalo: 1 mes premium para un amigo (generados al certificarse)
CREATE TABLE IF NOT EXISTS public.gift_codes (
  id UUID PRIMARY KEY DEFAULT gen_random_uuid(),
  code TEXT NOT NULL UNIQUE,
  created_by UUID NOT NULL REFERENCES auth.users(id) ON DELETE CASCADE,
  redeemed_by UUID REFERENCES auth.users(id),
  redeemed_at TIMESTAMPTZ,
  reward_days INT NOT NULL DEFAULT 30,
  expires_at TIMESTAMPTZ NOT NULL DEFAULT (NOW() + INTERVAL '90 days'),
  created_at TIMESTAMPTZ NOT NULL DEFAULT NOW()
);

ALTER TABLE public.gift_codes ENABLE ROW LEVEL SECURITY;

DROP POLICY IF EXISTS "Users see own gift codes" ON public.gift_codes;
CREATE POLICY "Users see own gift codes" ON public.gift_codes
  FOR SELECT USING (auth.uid() = created_by OR auth.uid() = redeemed_by);

CREATE INDEX IF NOT EXISTS idx_gift_codes_code ON public.gift_codes (code);
