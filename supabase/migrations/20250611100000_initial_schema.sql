-- Camilia: esquema inicial
-- Perfiles, memoria del coach, antojos, salud y suscripciones

-- Perfil de usuario (extiende auth.users)
CREATE TABLE public.profiles (
  id UUID PRIMARY KEY REFERENCES auth.users(id) ON DELETE CASCADE,
  display_name TEXT,
  onboarding_completed BOOLEAN NOT NULL DEFAULT false,
  is_premium BOOLEAN NOT NULL DEFAULT false,
  premium_expires_at TIMESTAMPTZ,
  sugar_free_since TIMESTAMPTZ,
  current_streak INTEGER NOT NULL DEFAULT 0,
  longest_streak INTEGER NOT NULL DEFAULT 0,
  clarity_level REAL NOT NULL DEFAULT 0.0,
  preferred_tone TEXT NOT NULL DEFAULT 'compassionate',
  daily_claude_messages INTEGER NOT NULL DEFAULT 0,
  daily_sos_count INTEGER NOT NULL DEFAULT 0,
  usage_reset_date DATE NOT NULL DEFAULT CURRENT_DATE,
  created_at TIMESTAMPTZ NOT NULL DEFAULT now(),
  updated_at TIMESTAMPTZ NOT NULL DEFAULT now()
);

-- Sugar Fingerprint generado por Claude
CREATE TABLE public.sugar_profiles (
  id UUID PRIMARY KEY DEFAULT gen_random_uuid(),
  user_id UUID NOT NULL REFERENCES public.profiles(id) ON DELETE CASCADE,
  addiction_type TEXT NOT NULL,
  primary_triggers JSONB NOT NULL DEFAULT '[]',
  hidden_sugar_sources JSONB NOT NULL DEFAULT '[]',
  personalized_protocol JSONB NOT NULL DEFAULT '{}',
  questionnaire_answers JSONB NOT NULL DEFAULT '{}',
  coach_dossier TEXT,
  created_at TIMESTAMPTZ NOT NULL DEFAULT now(),
  updated_at TIMESTAMPTZ NOT NULL DEFAULT now(),
  UNIQUE(user_id)
);

-- Conversaciones con el coach
CREATE TABLE public.conversations (
  id UUID PRIMARY KEY DEFAULT gen_random_uuid(),
  user_id UUID NOT NULL REFERENCES public.profiles(id) ON DELETE CASCADE,
  session_type TEXT NOT NULL DEFAULT 'coach',
  title TEXT,
  created_at TIMESTAMPTZ NOT NULL DEFAULT now(),
  updated_at TIMESTAMPTZ NOT NULL DEFAULT now()
);

CREATE TABLE public.messages (
  id UUID PRIMARY KEY DEFAULT gen_random_uuid(),
  conversation_id UUID NOT NULL REFERENCES public.conversations(id) ON DELETE CASCADE,
  user_id UUID NOT NULL REFERENCES public.profiles(id) ON DELETE CASCADE,
  role TEXT NOT NULL CHECK (role IN ('user', 'assistant', 'system')),
  content TEXT NOT NULL,
  metadata JSONB DEFAULT '{}',
  created_at TIMESTAMPTZ NOT NULL DEFAULT now()
);

-- Registro de antojos (SOS)
CREATE TABLE public.craving_logs (
  id UUID PRIMARY KEY DEFAULT gen_random_uuid(),
  user_id UUID NOT NULL REFERENCES public.profiles(id) ON DELETE CASCADE,
  conversation_id UUID REFERENCES public.conversations(id) ON DELETE SET NULL,
  trigger_type TEXT,
  trigger_description TEXT,
  location TEXT,
  intensity INTEGER CHECK (intensity BETWEEN 1 AND 10),
  outcome TEXT CHECK (outcome IN ('overcome', 'relapsed', 'in_progress')),
  intervention_used TEXT,
  duration_seconds INTEGER,
  notes TEXT,
  logged_at TIMESTAMPTZ NOT NULL DEFAULT now()
);

-- Recaídas (flujo sin culpa)
CREATE TABLE public.relapse_events (
  id UUID PRIMARY KEY DEFAULT gen_random_uuid(),
  user_id UUID NOT NULL REFERENCES public.profiles(id) ON DELETE CASCADE,
  what_happened TEXT,
  emotional_state TEXT,
  lessons_learned TEXT,
  plan_adjustment TEXT,
  logged_at TIMESTAMPTZ NOT NULL DEFAULT now()
);

-- Registro de comidas
CREATE TABLE public.food_logs (
  id UUID PRIMARY KEY DEFAULT gen_random_uuid(),
  user_id UUID NOT NULL REFERENCES public.profiles(id) ON DELETE CASCADE,
  name TEXT NOT NULL,
  sugar_grams REAL,
  calories_from_sugar REAL,
  barcode TEXT,
  scan_type TEXT CHECK (scan_type IN ('manual', 'barcode', 'label_ocr', 'plate_photo')),
  hidden_sugars JSONB DEFAULT '[]',
  ai_analysis TEXT,
  logged_at TIMESTAMPTZ NOT NULL DEFAULT now()
);

-- Snapshots de Apple Health
CREATE TABLE public.health_snapshots (
  id UUID PRIMARY KEY DEFAULT gen_random_uuid(),
  user_id UUID NOT NULL REFERENCES public.profiles(id) ON DELETE CASCADE,
  snapshot_date DATE NOT NULL,
  sleep_hours REAL,
  steps INTEGER,
  hrv_avg REAL,
  active_energy REAL,
  menstrual_phase TEXT,
  raw_data JSONB DEFAULT '{}',
  created_at TIMESTAMPTZ NOT NULL DEFAULT now(),
  UNIQUE(user_id, snapshot_date)
);

-- Insights generados por Claude
CREATE TABLE public.health_insights (
  id UUID PRIMARY KEY DEFAULT gen_random_uuid(),
  user_id UUID NOT NULL REFERENCES public.profiles(id) ON DELETE CASCADE,
  insight_type TEXT NOT NULL,
  title TEXT NOT NULL,
  body TEXT NOT NULL,
  correlation_data JSONB DEFAULT '{}',
  created_at TIMESTAMPTZ NOT NULL DEFAULT now()
);

-- Timeline de detox personalizado
CREATE TABLE public.detox_milestones (
  id UUID PRIMARY KEY DEFAULT gen_random_uuid(),
  user_id UUID NOT NULL REFERENCES public.profiles(id) ON DELETE CASCADE,
  day_number INTEGER NOT NULL,
  title TEXT NOT NULL,
  description TEXT NOT NULL,
  symptoms JSONB DEFAULT '[]',
  tips JSONB DEFAULT '[]',
  is_completed BOOLEAN NOT NULL DEFAULT false,
  completed_at TIMESTAMPTZ,
  UNIQUE(user_id, day_number)
);

-- Suscripciones StoreKit
CREATE TABLE public.subscriptions (
  id UUID PRIMARY KEY DEFAULT gen_random_uuid(),
  user_id UUID NOT NULL REFERENCES public.profiles(id) ON DELETE CASCADE,
  product_id TEXT NOT NULL,
  transaction_id TEXT UNIQUE,
  original_transaction_id TEXT,
  expires_at TIMESTAMPTZ,
  is_active BOOLEAN NOT NULL DEFAULT false,
  created_at TIMESTAMPTZ NOT NULL DEFAULT now(),
  updated_at TIMESTAMPTZ NOT NULL DEFAULT now()
);

-- Índices
CREATE INDEX idx_messages_conversation ON public.messages(conversation_id, created_at);
CREATE INDEX idx_craving_logs_user ON public.craving_logs(user_id, logged_at DESC);
CREATE INDEX idx_food_logs_user ON public.food_logs(user_id, logged_at DESC);
CREATE INDEX idx_health_snapshots_user ON public.health_snapshots(user_id, snapshot_date DESC);

-- Trigger: crear perfil al registrarse
CREATE OR REPLACE FUNCTION public.handle_new_user()
RETURNS TRIGGER AS $$
BEGIN
  INSERT INTO public.profiles (id, display_name)
  VALUES (NEW.id, COALESCE(NEW.raw_user_meta_data->>'display_name', split_part(NEW.email, '@', 1)));
  RETURN NEW;
END;
$$ LANGUAGE plpgsql SECURITY DEFINER SET search_path = public;

CREATE TRIGGER on_auth_user_created
  AFTER INSERT ON auth.users
  FOR EACH ROW EXECUTE FUNCTION public.handle_new_user();

-- Trigger: actualizar updated_at
CREATE OR REPLACE FUNCTION public.update_updated_at()
RETURNS TRIGGER AS $$
BEGIN
  NEW.updated_at = now();
  RETURN NEW;
END;
$$ LANGUAGE plpgsql;

CREATE TRIGGER profiles_updated_at BEFORE UPDATE ON public.profiles
  FOR EACH ROW EXECUTE FUNCTION public.update_updated_at();
CREATE TRIGGER sugar_profiles_updated_at BEFORE UPDATE ON public.sugar_profiles
  FOR EACH ROW EXECUTE FUNCTION public.update_updated_at();
CREATE TRIGGER conversations_updated_at BEFORE UPDATE ON public.conversations
  FOR EACH ROW EXECUTE FUNCTION public.update_updated_at();

-- RLS
ALTER TABLE public.profiles ENABLE ROW LEVEL SECURITY;
ALTER TABLE public.sugar_profiles ENABLE ROW LEVEL SECURITY;
ALTER TABLE public.conversations ENABLE ROW LEVEL SECURITY;
ALTER TABLE public.messages ENABLE ROW LEVEL SECURITY;
ALTER TABLE public.craving_logs ENABLE ROW LEVEL SECURITY;
ALTER TABLE public.relapse_events ENABLE ROW LEVEL SECURITY;
ALTER TABLE public.food_logs ENABLE ROW LEVEL SECURITY;
ALTER TABLE public.health_snapshots ENABLE ROW LEVEL SECURITY;
ALTER TABLE public.health_insights ENABLE ROW LEVEL SECURITY;
ALTER TABLE public.detox_milestones ENABLE ROW LEVEL SECURITY;
ALTER TABLE public.subscriptions ENABLE ROW LEVEL SECURITY;

-- Políticas profiles
CREATE POLICY "Users can view own profile" ON public.profiles FOR SELECT USING (auth.uid() = id);
CREATE POLICY "Users can update own profile" ON public.profiles FOR UPDATE USING (auth.uid() = id);

-- Políticas sugar_profiles
CREATE POLICY "Users can view own sugar profile" ON public.sugar_profiles FOR SELECT USING (auth.uid() = user_id);
CREATE POLICY "Users can insert own sugar profile" ON public.sugar_profiles FOR INSERT WITH CHECK (auth.uid() = user_id);
CREATE POLICY "Users can update own sugar profile" ON public.sugar_profiles FOR UPDATE USING (auth.uid() = user_id);

-- Políticas conversations
CREATE POLICY "Users can view own conversations" ON public.conversations FOR SELECT USING (auth.uid() = user_id);
CREATE POLICY "Users can insert own conversations" ON public.conversations FOR INSERT WITH CHECK (auth.uid() = user_id);
CREATE POLICY "Users can update own conversations" ON public.conversations FOR UPDATE USING (auth.uid() = user_id);

-- Políticas messages
CREATE POLICY "Users can view own messages" ON public.messages FOR SELECT USING (auth.uid() = user_id);
CREATE POLICY "Users can insert own messages" ON public.messages FOR INSERT WITH CHECK (auth.uid() = user_id);

-- Políticas craving_logs
CREATE POLICY "Users can view own cravings" ON public.craving_logs FOR SELECT USING (auth.uid() = user_id);
CREATE POLICY "Users can insert own cravings" ON public.craving_logs FOR INSERT WITH CHECK (auth.uid() = user_id);
CREATE POLICY "Users can update own cravings" ON public.craving_logs FOR UPDATE USING (auth.uid() = user_id);

-- Políticas relapse_events
CREATE POLICY "Users can view own relapses" ON public.relapse_events FOR SELECT USING (auth.uid() = user_id);
CREATE POLICY "Users can insert own relapses" ON public.relapse_events FOR INSERT WITH CHECK (auth.uid() = user_id);

-- Políticas food_logs
CREATE POLICY "Users can view own food logs" ON public.food_logs FOR SELECT USING (auth.uid() = user_id);
CREATE POLICY "Users can insert own food logs" ON public.food_logs FOR INSERT WITH CHECK (auth.uid() = user_id);
CREATE POLICY "Users can delete own food logs" ON public.food_logs FOR DELETE USING (auth.uid() = user_id);

-- Políticas health
CREATE POLICY "Users can view own health snapshots" ON public.health_snapshots FOR SELECT USING (auth.uid() = user_id);
CREATE POLICY "Users can insert own health snapshots" ON public.health_snapshots FOR INSERT WITH CHECK (auth.uid() = user_id);
CREATE POLICY "Users can update own health snapshots" ON public.health_snapshots FOR UPDATE USING (auth.uid() = user_id);
CREATE POLICY "Users can view own health insights" ON public.health_insights FOR SELECT USING (auth.uid() = user_id);
CREATE POLICY "Users can insert own health insights" ON public.health_insights FOR INSERT WITH CHECK (auth.uid() = user_id);

-- Políticas detox
CREATE POLICY "Users can view own detox milestones" ON public.detox_milestones FOR SELECT USING (auth.uid() = user_id);
CREATE POLICY "Users can insert own detox milestones" ON public.detox_milestones FOR INSERT WITH CHECK (auth.uid() = user_id);
CREATE POLICY "Users can update own detox milestones" ON public.detox_milestones FOR UPDATE USING (auth.uid() = user_id);

-- Políticas subscriptions
CREATE POLICY "Users can view own subscriptions" ON public.subscriptions FOR SELECT USING (auth.uid() = user_id);
CREATE POLICY "Users can insert own subscriptions" ON public.subscriptions FOR INSERT WITH CHECK (auth.uid() = user_id);
CREATE POLICY "Users can update own subscriptions" ON public.subscriptions FOR UPDATE USING (auth.uid() = user_id);

-- Función para resetear límites diarios
CREATE OR REPLACE FUNCTION public.reset_daily_usage_if_needed(p_user_id UUID)
RETURNS void AS $$
BEGIN
  UPDATE public.profiles
  SET daily_claude_messages = 0,
      daily_sos_count = 0,
      usage_reset_date = CURRENT_DATE
  WHERE id = p_user_id AND usage_reset_date < CURRENT_DATE;
END;
$$ LANGUAGE plpgsql SECURITY DEFINER SET search_path = public;
