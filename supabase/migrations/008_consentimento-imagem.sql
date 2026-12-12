-- ============================================================================
-- 008 — Consentimento de uso de imagem
--
-- PROBLEMA:
--   O site enviava a coluna image_consent, mas ela não existia no banco.
--   O código detectava o erro e removia o campo antes de salvar, então a
--   marcação "Uso de imagem autorizado" era descartada sem aviso.
--
-- SOLUÇÃO:
--   Cria as colunas image_consent e image_consent_at (data do aceite).
--
-- Seguro executar mais de uma vez.
-- ============================================================================

BEGIN;

ALTER TABLE public.students
  ADD COLUMN IF NOT EXISTS image_consent BOOLEAN NOT NULL DEFAULT false;

ALTER TABLE public.students
  ADD COLUMN IF NOT EXISTS image_consent_at TIMESTAMPTZ;

COMMIT;

-- Conferência
SELECT column_name, data_type
FROM information_schema.columns
WHERE table_schema = 'public'
  AND table_name = 'students'
  AND column_name IN ('image_consent', 'image_consent_at')
ORDER BY column_name;
