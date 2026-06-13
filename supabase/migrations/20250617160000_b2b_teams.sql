-- Camilia for Teams (B2B): organizaciones, códigos de activación y miembros.
-- El admin se identifica por email (admin_email) con Supabase Auth en el panel web.

CREATE TABLE IF NOT EXISTS public.organizations (
  id UUID PRIMARY KEY DEFAULT gen_random_uuid(),
  name TEXT NOT NULL,
  admin_email TEXT NOT NULL,
  seats INT NOT NULL DEFAULT 10,
  premium_days INT NOT NULL DEFAULT 365,
  created_at TIMESTAMPTZ NOT NULL DEFAULT NOW()
);

CREATE TABLE IF NOT EXISTS public.org_codes (
  id UUID PRIMARY KEY DEFAULT gen_random_uuid(),
  org_id UUID NOT NULL REFERENCES public.organizations(id) ON DELETE CASCADE,
  code TEXT NOT NULL UNIQUE,
  redeemed_by UUID REFERENCES auth.users(id),
  redeemed_at TIMESTAMPTZ,
  expires_at TIMESTAMPTZ NOT NULL DEFAULT (NOW() + INTERVAL '180 days'),
  created_at TIMESTAMPTZ NOT NULL DEFAULT NOW()
);

CREATE TABLE IF NOT EXISTS public.org_members (
  id UUID PRIMARY KEY DEFAULT gen_random_uuid(),
  org_id UUID NOT NULL REFERENCES public.organizations(id) ON DELETE CASCADE,
  user_id UUID NOT NULL REFERENCES auth.users(id) ON DELETE CASCADE,
  joined_at TIMESTAMPTZ NOT NULL DEFAULT NOW(),
  UNIQUE (org_id, user_id)
);

ALTER TABLE public.organizations ENABLE ROW LEVEL SECURITY;
ALTER TABLE public.org_codes ENABLE ROW LEVEL SECURITY;
ALTER TABLE public.org_members ENABLE ROW LEVEL SECURITY;

-- El admin (autenticado en el panel con su email) ve su organización
DROP POLICY IF EXISTS "Admin sees own org" ON public.organizations;
CREATE POLICY "Admin sees own org" ON public.organizations
  FOR SELECT TO authenticated
  USING (admin_email = (auth.jwt() ->> 'email'));

-- El admin ve los códigos de su organización (la creación pasa por edge function)
DROP POLICY IF EXISTS "Admin sees org codes" ON public.org_codes;
CREATE POLICY "Admin sees org codes" ON public.org_codes
  FOR SELECT TO authenticated
  USING (org_id IN (
    SELECT id FROM public.organizations WHERE admin_email = (auth.jwt() ->> 'email')
  ));

-- Los miembros ven su propia membresía; los datos individuales NUNCA
-- se exponen al admin (solo agregados k-anónimos vía org-metrics).
DROP POLICY IF EXISTS "Members see own membership" ON public.org_members;
CREATE POLICY "Members see own membership" ON public.org_members
  FOR SELECT USING (auth.uid() = user_id);

CREATE INDEX IF NOT EXISTS idx_org_codes_code ON public.org_codes (code);
CREATE INDEX IF NOT EXISTS idx_org_members_org ON public.org_members (org_id);
