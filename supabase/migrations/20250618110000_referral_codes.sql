-- Programa de referidos con incentivo doble:
-- el invitado recibe 14 días premium al canjear; el referidor recibe
-- 30 días cuando el invitado se convierte en cliente de pago.

CREATE TABLE IF NOT EXISTS public.referral_codes (
  id UUID PRIMARY KEY DEFAULT gen_random_uuid(),
  user_id UUID NOT NULL UNIQUE REFERENCES auth.users(id) ON DELETE CASCADE,
  code TEXT NOT NULL UNIQUE,
  created_at TIMESTAMPTZ NOT NULL DEFAULT NOW()
);

CREATE TABLE IF NOT EXISTS public.referral_redemptions (
  id UUID PRIMARY KEY DEFAULT gen_random_uuid(),
  referrer_id UUID NOT NULL REFERENCES auth.users(id) ON DELETE CASCADE,
  invited_user_id UUID NOT NULL UNIQUE REFERENCES auth.users(id) ON DELETE CASCADE,
  code TEXT NOT NULL,
  redeemed_at TIMESTAMPTZ NOT NULL DEFAULT NOW(),
  -- Se rellena cuando el invitado paga y el referidor recibe su mes
  reward_granted_at TIMESTAMPTZ
);

ALTER TABLE public.referral_codes ENABLE ROW LEVEL SECURITY;
ALTER TABLE public.referral_redemptions ENABLE ROW LEVEL SECURITY;

DROP POLICY IF EXISTS "Users read own referral code" ON public.referral_codes;
CREATE POLICY "Users read own referral code" ON public.referral_codes
  FOR SELECT USING (auth.uid() = user_id);

DROP POLICY IF EXISTS "Users read own referrals" ON public.referral_redemptions;
CREATE POLICY "Users read own referrals" ON public.referral_redemptions
  FOR SELECT USING (auth.uid() = referrer_id OR auth.uid() = invited_user_id);

CREATE INDEX IF NOT EXISTS idx_referral_redemptions_referrer
  ON public.referral_redemptions (referrer_id);

-- Incentivo del referidor: cuando el invitado se convierte en cliente de pago
-- (suscripción activa vía App Store o Stripe), el referidor gana 30 días.
-- Un trigger en subscriptions cubre ambos caminos de conversión.
CREATE OR REPLACE FUNCTION public.grant_referral_reward()
RETURNS TRIGGER
LANGUAGE plpgsql
SECURITY DEFINER
SET search_path = public
AS $$
DECLARE
  redemption RECORD;
  referrer_expiry TIMESTAMPTZ;
BEGIN
  -- Solo suscripciones premium reales (no compras puntuales ni B2B)
  IF NOT NEW.is_active THEN
    RETURN NEW;
  END IF;
  IF NEW.product_id NOT LIKE '%premium%' AND NEW.product_id NOT LIKE 'web:stripe:%' THEN
    RETURN NEW;
  END IF;

  SELECT * INTO redemption
  FROM public.referral_redemptions
  WHERE invited_user_id = NEW.user_id AND reward_granted_at IS NULL
  FOR UPDATE;

  IF NOT FOUND THEN
    RETURN NEW;
  END IF;

  SELECT GREATEST(COALESCE(premium_expires_at, NOW()), NOW()) INTO referrer_expiry
  FROM public.profiles WHERE id = redemption.referrer_id;

  UPDATE public.profiles
  SET is_premium = TRUE,
      premium_expires_at = referrer_expiry + INTERVAL '30 days'
  WHERE id = redemption.referrer_id;

  UPDATE public.referral_redemptions
  SET reward_granted_at = NOW()
  WHERE id = redemption.id;

  RETURN NEW;
END;
$$;

DROP TRIGGER IF EXISTS trg_grant_referral_reward ON public.subscriptions;
CREATE TRIGGER trg_grant_referral_reward
  AFTER INSERT OR UPDATE OF is_active ON public.subscriptions
  FOR EACH ROW
  EXECUTE FUNCTION public.grant_referral_reward();
