-- Temporadas de contenido: tema editorial mensual que colorea
-- los planes generados por IA y da razón de retorno cada mes.

CREATE TABLE IF NOT EXISTS public.content_seasons (
  id UUID PRIMARY KEY DEFAULT gen_random_uuid(),
  month INT NOT NULL CHECK (month BETWEEN 1 AND 12),
  year INT,
  theme TEXT NOT NULL,
  tagline TEXT NOT NULL,
  featured_module TEXT,
  prompt_hint TEXT,
  is_active BOOLEAN NOT NULL DEFAULT TRUE,
  created_at TIMESTAMPTZ NOT NULL DEFAULT NOW()
);

ALTER TABLE public.content_seasons ENABLE ROW LEVEL SECURITY;

DROP POLICY IF EXISTS "Seasons readable by authenticated" ON public.content_seasons;
CREATE POLICY "Seasons readable by authenticated" ON public.content_seasons
  FOR SELECT TO authenticated USING (TRUE);

-- Seeds editoriales (año NULL = se repite cada año)
INSERT INTO public.content_seasons (month, theme, tagline, featured_module, prompt_hint)
SELECT * FROM (VALUES
  (1, 'Reinicio sin azúcar', 'Enero: deja atrás el azúcar navideño, sin culpa', 'sugar', 'Tema del mes: reinicio post-fiestas, volver a básicos.'),
  (2, 'Energía estable', 'Febrero: comidas que sostienen tu energía todo el día', 'glucose', 'Tema del mes: glucosa estable, combinar proteína y fibra.'),
  (3, 'Primavera en calma', 'Marzo: menos ansiedad, más presencia', 'anxiety', 'Tema del mes: gestionar ansiedad con técnicas breves diarias.'),
  (4, 'Dormir mejor', 'Abril: tu rutina de sueño, noche a noche', 'sleep', 'Tema del mes: higiene del sueño y rutina nocturna.'),
  (5, 'Hábitos que se quedan', 'Mayo: micro-hábitos imposibles de fallar', 'habits', 'Tema del mes: hábitos mínimos y apilamiento.'),
  (6, 'Verano ligero', 'Junio: hidratación y opciones frescas sin azúcar', 'nutrition', 'Tema del mes: hidratación, fruta entera, helados caseros sin azúcar.'),
  (7, 'Fuerte por dentro', 'Julio: movimiento que te cuida', 'fitness', 'Tema del mes: constancia en el movimiento, no perfección.'),
  (8, 'Vacaciones sin recaída', 'Agosto: disfruta sin perder tu progreso', 'sugar', 'Tema del mes: viajes, terrazas y social sin azúcar, plan flexible.'),
  (9, 'Vuelta a la rutina', 'Septiembre: tu reset de otoño', 'habits', 'Tema del mes: reconstruir rutina tras el verano.'),
  (10, 'Mente clara', 'Octubre: cuida tu diálogo interno', 'mental', 'Tema del mes: journaling y reestructuración de pensamientos.'),
  (11, 'Calma antes de fiestas', 'Noviembre: prepárate para diciembre sin estrés', 'anxiety', 'Tema del mes: anticipar gatillos sociales y de comida.'),
  (12, 'Diciembre consciente', 'Diciembre: celebra sin que el azúcar decida por ti', 'sugar', 'Tema del mes: fiestas, dulces navideños y plan de excepciones consciente.')
) AS seed(month, theme, tagline, featured_module, prompt_hint)
WHERE NOT EXISTS (SELECT 1 FROM public.content_seasons);
