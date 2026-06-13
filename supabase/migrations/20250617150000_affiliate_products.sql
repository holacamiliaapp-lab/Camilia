-- Productos de afiliación: alternativas sin azúcar con enlace gestionable
-- desde Supabase (cambiar enlaces sin release). URLs placeholder hasta
-- activar Amazon Afiliados.

CREATE TABLE IF NOT EXISTS public.affiliate_products (
  id UUID PRIMARY KEY DEFAULT gen_random_uuid(),
  name TEXT NOT NULL,
  category TEXT NOT NULL,
  keywords TEXT[] NOT NULL DEFAULT '{}',
  affiliate_url TEXT NOT NULL,
  is_active BOOLEAN NOT NULL DEFAULT TRUE,
  created_at TIMESTAMPTZ NOT NULL DEFAULT NOW()
);

ALTER TABLE public.affiliate_products ENABLE ROW LEVEL SECURITY;

DROP POLICY IF EXISTS "Affiliate products readable" ON public.affiliate_products;
CREATE POLICY "Affiliate products readable" ON public.affiliate_products
  FOR SELECT TO authenticated USING (is_active);

-- Seeds con URLs placeholder (sustituir por enlaces de afiliado reales)
INSERT INTO public.affiliate_products (name, category, keywords, affiliate_url, is_active)
SELECT * FROM (VALUES
  ('Chocolate negro 85% sin azúcar', 'snacks', ARRAY['chocolate', 'cacao', 'dulce'], 'https://example.com/affiliate/chocolate-85', FALSE),
  ('Crema de cacahuete 100% natural', 'untables', ARRAY['crema', 'cacahuete', 'nocilla', 'nutella', 'untable'], 'https://example.com/affiliate/crema-cacahuete', FALSE),
  ('Granola sin azúcar añadido', 'desayuno', ARRAY['granola', 'cereales', 'muesli', 'desayuno'], 'https://example.com/affiliate/granola', FALSE),
  ('Bebida con gas sabor cola zero', 'bebidas', ARRAY['refresco', 'cola', 'bebida', 'gaseosa'], 'https://example.com/affiliate/refresco-zero', FALSE),
  ('Yogur griego natural sin azúcar', 'lácteos', ARRAY['yogur', 'griego', 'postre', 'lácteo'], 'https://example.com/affiliate/yogur-griego', FALSE),
  ('Edulcorante eritritol', 'endulzantes', ARRAY['azúcar', 'edulcorante', 'endulzante', 'eritritol', 'stevia'], 'https://example.com/affiliate/eritritol', FALSE)
) AS seed(name, category, keywords, affiliate_url, is_active)
WHERE NOT EXISTS (SELECT 1 FROM public.affiliate_products);
