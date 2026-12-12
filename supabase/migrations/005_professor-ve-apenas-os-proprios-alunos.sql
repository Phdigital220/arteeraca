-- ============================================================================
-- 005 — Professor logado vê apenas os próprios alunos e o próprio cadastro
--
-- Antes: o filtro era só por "students.teacher = nome do professor".
-- Isso deixava brechas para registros de outros professores aparecerem.
--
-- Agora, quando o administrador tem um professor vinculado:
--   - vê os alunos em que teacher = nome dele
--   - vê apenas o PRÓPRIO cadastro de professor (nunca o de outros)
--   - não consegue criar/editar o cadastro de outro professor
--
-- Seguro executar mais de uma vez.
-- ============================================================================

BEGIN;

-- ID do professor vinculado ao usuário logado ('' quando não há vínculo)
CREATE OR REPLACE FUNCTION public.admin_teacher_id()
RETURNS text
LANGUAGE sql
STABLE
SECURITY DEFINER
SET search_path = public
AS $$
  SELECT COALESCE(
    (
      SELECT a.teacher_id
      FROM public.admins a
      WHERE lower(a.email) = public.current_user_email()
        AND (a.is_primary = true OR a.active = true)
        AND a.is_primary = false
      LIMIT 1
    ),
    ''
  );
$$;

-- Pode gerenciar este aluno?
CREATE OR REPLACE FUNCTION public.admin_pode_gerenciar_aluno(
  p_teacher text,
  p_nucleo text,
  p_is_teacher boolean,
  p_id text
)
RETURNS boolean
LANGUAGE sql
STABLE
SECURITY DEFINER
SET search_path = public
AS $$
  SELECT EXISTS (
    SELECT 1
    FROM public.admins a
    WHERE lower(a.email) = public.current_user_email()
      AND (a.is_primary = true OR a.active = true)
      AND (
        -- Administrador principal: acesso total
        a.is_primary = true

        -- Professor vinculado: só os alunos dele e o próprio cadastro
        OR (
          COALESCE(a.teacher_id, '') <> ''
          AND (
            -- o próprio registro de professor
            (p_is_teacher = true AND p_id = a.teacher_id)
            -- alunos vinculados a ele (nunca outros professores)
            OR (
              COALESCE(p_is_teacher, false) = false
              AND EXISTS (
                SELECT 1
                FROM public.teachers t
                WHERE t.id = a.teacher_id
                  AND t.name = regexp_replace(p_teacher, '\s*\(.*\)\s*$', '')
              )
            )
          )
        )

        -- Sem professor vinculado: escopo por núcleo
        OR (
          COALESCE(a.teacher_id, '') = ''
          AND (
            COALESCE(cardinality(a.nucleos), 0) = 0
            OR p_nucleo = ANY (a.nucleos)
          )
        )
      )
  );
$$;

DROP POLICY IF EXISTS "students_admin_all" ON public.students;
DROP POLICY IF EXISTS "students_admin_escopo" ON public.students;

CREATE POLICY "students_admin_escopo"
  ON public.students
  FOR ALL
  TO authenticated
  USING (
    public.is_admin_with_perm('alunos')
    AND public.admin_pode_gerenciar_aluno(teacher, nucleo, is_teacher, id)
  )
  WITH CHECK (
    public.is_admin_with_perm('alunos')
    AND public.admin_pode_gerenciar_aluno(teacher, nucleo, is_teacher, id)
  );

-- ----------------------------------------------------------------------------
-- TEACHERS: professor vinculado só edita o próprio cadastro
-- (a leitura continua pública pela política teachers_public_read)
-- ----------------------------------------------------------------------------
DROP POLICY IF EXISTS "teachers_admin_write" ON public.teachers;

CREATE POLICY "teachers_admin_write"
  ON public.teachers
  FOR ALL
  TO authenticated
  USING (
    -- Quem cuida dos núcleos administra todos
    public.is_admin_with_perm('nucleos')
    -- Quem só cuida de alunos edita apenas o próprio cadastro de professor
    OR (
      public.is_admin_with_perm('alunos')
      AND (
        public.admin_teacher_id() = ''
        OR id = public.admin_teacher_id()
      )
    )
  )
  WITH CHECK (
    public.is_admin_with_perm('nucleos')
    OR (
      public.is_admin_with_perm('alunos')
      AND (
        public.admin_teacher_id() = ''
        OR id = public.admin_teacher_id()
      )
    )
  );

COMMIT;

-- Conferência
SELECT policyname, cmd
FROM pg_policies
WHERE schemaname = 'public' AND tablename IN ('students', 'teachers')
ORDER BY tablename, policyname;
