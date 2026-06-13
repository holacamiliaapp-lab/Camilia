-- Check-in de voz nocturno: 30 segundos contando el día.
-- Claude extrae mood/cravings/wins y alimenta el pronóstico del día siguiente.

CREATE TABLE IF NOT EXISTS public.night_checkins (
  id UUID PRIMARY KEY DEFAULT gen_random_uuid(),
  user_id UUID NOT NULL REFERENCES auth.users(id) ON DELETE CASCADE,
  transcript TEXT NOT NULL,
  mood_score INT,
  cravings_mentioned BOOLEAN DEFAULT FALSE,
  wins TEXT[],
  summary TEXT,
  checkin_date DATE NOT NULL DEFAULT CURRENT_DATE,
  created_at TIMESTAMPTZ NOT NULL DEFAULT NOW(),
  UNIQUE (user_id, checkin_date)
);

ALTER TABLE public.night_checkins ENABLE ROW LEVEL SECURITY;

DROP POLICY IF EXISTS "Users manage own night checkins" ON public.night_checkins;
CREATE POLICY "Users manage own night checkins" ON public.night_checkins
  FOR ALL USING (auth.uid() = user_id) WITH CHECK (auth.uid() = user_id);

CREATE INDEX IF NOT EXISTS idx_night_checkins_user_date
  ON public.night_checkins (user_id, checkin_date DESC);
