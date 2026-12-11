-- ============================================================================
-- TEMPLATE DE MIGRATION — copie para "NNN_descricao-curta.sql" e edite
-- Não execute este arquivo diretamente: ele é só um modelo.
-- ============================================================================

BEGIN;

-- ----------------------------------------------------------------------------
-- 1. CRIAR TABELA (sempre idempotente)
-- ----------------------------------------------------------------------------
CREATE TABLE IF NOT EXISTS public.exemplo (
  id TEXT PRIMARY KEY,
  title TEXT NOT NULL,
  body TEXT NOT NULL DEFAULT '',
  active BOOLEAN NOT NULL DEFAULT true,
  created_at TIMESTAMPTZ NOT NULL DEFAULT now(),
  updated_at TIMESTAMPTZ NOT NULL DEFAULT now()
);

-- ----------------------------------------------------------------------------
-- 2. ADICIONAR COLUNAS EM TABELA EXISTENTE
-- ----------------------------------------------------------------------------
ALTER TABLE public.exemplo ADD COLUMN IF NOT EXISTS position INTEGER NOT NULL DEFAULT 0;

-- ----------------------------------------------------------------------------
-- 3. TRIGGER DE updated_at (só se a tabela tiver a coluna updated_at)
-- ----------------------------------------------------------------------------
CREATE OR REPLACE FUNCTION public.set_updated_at_exemplo()
RETURNS TRIGGER LANGUAGE plpgsql AS $$
BEGIN
  NEW.updated_at = now();
  RETURN NEW;
END;
$$;

DROP TRIGGER IF EXISTS trg_exemplo_updated_at ON public.exemplo;
CREATE TRIGGER trg_exemplo_updated_at
  BEFORE UPDATE ON public.exemplo
  FOR EACH ROW EXECUTE FUNCTION public.set_updated_at_exemplo();

-- ----------------------------------------------------------------------------
-- 4. SEGURANÇA (RLS) — obrigatório em toda tabela nova
-- ----------------------------------------------------------------------------
ALTER TABLE public.exemplo ENABLE ROW LEVEL SECURITY;

-- Leitura pública (remova este bloco se o conteúdo for restrito)
DROP POLICY IF EXISTS "exemplo_public_read" ON public.exemplo;
CREATE POLICY "exemplo_public_read" ON public.exemplo
  FOR SELECT TO anon, authenticated
  USING (active = true);

-- Escrita somente para administradores
DROP POLICY IF EXISTS "exemplo_admin_write" ON public.exemplo;
CREATE POLICY "exemplo_admin_write" ON public.exemplo
  FOR ALL TO authenticated
  USING (public.is_any_admin())
  WITH CHECK (public.is_any_admin());

COMMIT;
