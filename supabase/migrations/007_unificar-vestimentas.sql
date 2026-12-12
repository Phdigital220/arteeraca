-- ============================================================================
-- 007 — Unificar categorias: "Uniformes" e "Camisetas" agora são "Vestimentas"
--
-- No site o rótulo passa a ser "Vestimentas". No banco mantemos o valor
-- 'uniformes' (para não quebrar filtros e pedidos antigos) e migramos os
-- produtos que estavam em 'camisetas'.
--
-- Seguro executar mais de uma vez.
-- ============================================================================

BEGIN;

-- 1) Remove qualquer CHECK que envolva a coluna category
DO $$
DECLARE
  c record;
BEGIN
  FOR c IN
    SELECT conname
    FROM pg_constraint
    WHERE conrelid = 'public.products'::regclass
      AND contype = 'c'
      AND pg_get_constraintdef(oid) ILIKE '%category%'
  LOOP
    EXECUTE format('ALTER TABLE public.products DROP CONSTRAINT %I', c.conname);
  END LOOP;
END $$;

-- 2) Migra os produtos de camisetas para uniformes
UPDATE public.products
SET category = 'uniformes'
WHERE category = 'camisetas';

-- 3) Recria o CHECK apenas com as categorias em uso
ALTER TABLE public.products
  ADD CONSTRAINT products_category_check
  CHECK (category IN ('uniformes', 'acessorios'));

COMMIT;

-- Conferência
SELECT category, COUNT(*) AS produtos
FROM public.products
GROUP BY category
ORDER BY category;
