-- Añadir módulo fitness / gimnasio

ALTER TABLE public.user_modules DROP CONSTRAINT IF EXISTS user_modules_module_check;

ALTER TABLE public.user_modules
  ADD CONSTRAINT user_modules_module_check
  CHECK (module IN ('sugar', 'anxiety', 'sleep', 'mental', 'habits', 'nutrition', 'fitness'));
