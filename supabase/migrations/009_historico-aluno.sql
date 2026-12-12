-- ============================================================================
-- 009 — Histórico do aluno (início no grupo e na capoeira)
--
-- Adiciona:
--   capoeira_start_date  : quando começou a treinar capoeira
--   had_previous_group   : já treinou em outro grupo antes?
--   previous_group       : nome do grupo / mestre anterior
--
-- O início no grupo Arte e Raça usa a coluna já existente start_date.
--
-- Seguro executar mais de uma vez.
-- ============================================================================

BEGIN;

ALTER TABLE public.students
  ADD COLUMN IF NOT EXISTS capoeira_start_date TEXT DEFAULT '';

ALTER TABLE public.students
  ADD COLUMN IF NOT EXISTS had_previous_group BOOLEAN NOT NULL DEFAULT false;

ALTER TABLE public.students
  ADD COLUMN IF NOT EXISTS previous_group TEXT DEFAULT '';

COMMIT;

-- Conferência
SELECT column_name, data_type
FROM information_schema.columns
WHERE table_schema = 'public'
  AND table_name = 'students'
  AND column_name IN ('start_date', 'capoeira_start_date', 'had_previous_group', 'previous_group')
ORDER BY column_name;
