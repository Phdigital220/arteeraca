-- ============================================================================
-- 004 — Permitir que quem gerencia alunos também cadastre professores
--
-- PROBLEMA:
--   Ao salvar um membro marcado como "Professor / Estagiário", o site
--   sincroniza um registro em public.teachers. A política de teachers exigia
--   apenas a permissão 'nucleos', então um responsável com acesso somente a
--   'alunos' recebia:
--     new row violates row-level security policy for table "teachers"
--
-- SOLUÇÃO:
--   Aceitar tanto a permissão 'nucleos' quanto 'alunos'.
--
-- Seguro executar mais de uma vez.
-- ============================================================================

BEGIN;

DROP POLICY IF EXISTS "teachers_admin_write" ON public.teachers;

CREATE POLICY "teachers_admin_write"
  ON public.teachers
  FOR ALL
  TO authenticated
  USING (
    public.is_admin_with_perm('nucleos')
    OR public.is_admin_with_perm('alunos')
  )
  WITH CHECK (
    public.is_admin_with_perm('nucleos')
    OR public.is_admin_with_perm('alunos')
  );

COMMIT;

-- Conferência
SELECT policyname, cmd, roles, qual, with_check
FROM pg_policies
WHERE schemaname = 'public' AND tablename = 'teachers';
