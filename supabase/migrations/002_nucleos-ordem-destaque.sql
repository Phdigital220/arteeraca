-- ============================================================================
-- 002 — Ordenação manual e destaque dos núcleos
--
-- Adiciona três colunas em public.nucleos:
--   sort_order : posição na listagem (menor aparece primeiro)
--   highlight  : destaca o card no site (borda vermelha + selo)
--   badge      : texto livre do selo sobre a foto ("Sede", "Vagas abertas"...)
--
-- Seguro executar mais de uma vez. Núcleos existentes continuam na ordem atual.
-- ============================================================================

BEGIN;

ALTER TABLE public.nucleos
  ADD COLUMN IF NOT EXISTS sort_order INTEGER NOT NULL DEFAULT 0,
  ADD COLUMN IF NOT EXISTS highlight BOOLEAN NOT NULL DEFAULT false,
  ADD COLUMN IF NOT EXISTS badge TEXT NOT NULL DEFAULT '';

-- Preenche a ordem dos núcleos já cadastrados seguindo a data de criação,
-- para que nada mude de lugar depois da migração.
WITH numerados AS (
  SELECT id, ROW_NUMBER() OVER (ORDER BY created_at ASC) * 10 AS nova_ordem
  FROM public.nucleos
)
UPDATE public.nucleos n
SET sort_order = numerados.nova_ordem
FROM numerados
WHERE n.id = numerados.id
  AND n.sort_order = 0;

COMMIT;

-- Conferência
SELECT id, name, sort_order, highlight, badge
FROM public.nucleos
ORDER BY sort_order ASC, created_at ASC;
