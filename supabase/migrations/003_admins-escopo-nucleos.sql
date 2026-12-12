-- ============================================================================
-- 003 — Professor logado vê apenas os alunos vinculados a ele
--
-- Cada administrador pode ser vinculado a um professor cadastrado:
--   admins.teacher_id = ''      -> sem vínculo (vê conforme núcleos ou tudo)
--   admins.teacher_id = 'prof-x' -> vê só os alunos cujo professor seja ele
--
-- A regra vale no banco (RLS): nem o site nem uma chamada direta à API
-- conseguem ver alunos fora do escopo.
--
-- Seguro executar mais de uma vez.
-- ============================================================================

BEGIN;

-- 1) Colunas de escopo
ALTER TABLE public.admins
  ADD COLUMN IF NOT EXISTS teacher_id TEXT NOT NULL DEFAULT '';

ALTER TABLE public.admins
  ADD COLUMN IF NOT EXISTS nucleos TEXT[] NOT NULL DEFAULT ARRAY[]::text[];

-- 2) Se a coluna nucleos já existia com outro tipo (ex.: TEXT), converte
DO $$
DECLARE
  tipo text;
BEGIN
  SELECT c.data_type INTO tipo
  FROM information_schema.columns c
  WHERE c.table_schema = 'public'
    AND c.table_name = 'admins'
    AND c.column_name = 'nucleos';

  IF tipo IS NOT NULL AND tipo <> 'ARRAY' THEN
    EXECUTE '
      ALTER TABLE public.admins
      ALTER COLUMN nucleos TYPE text[]
      USING (
        CASE
          WHEN nucleos IS NULL OR btrim(nucleos::text) = '''' THEN ARRAY[]::text[]
          WHEN btrim(nucleos::text) LIKE ''%{%}%'' THEN
            string_to_array(btrim(btrim(nucleos::text), ''{}''), '','')
          ELSE ARRAY[nucleos::text]
        END
      )';
  END IF;
END $$;

-- ----------------------------------------------------------------------------
-- ALUNOS: o usuário logado pode gerenciar este aluno?
--
-- Ordem de precedência:
--   1. Administrador principal  -> sempre pode
--   2. Vinculado a um professor -> só alunos daquele professor
--   3. Sem vínculo + núcleos    -> só alunos daqueles núcleos
--   4. Sem vínculo e sem núcleo -> pode todos
-- ----------------------------------------------------------------------------
CREATE OR REPLACE FUNCTION public.admin_pode_gerenciar_aluno(p_teacher text, p_nucleo text)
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
        a.is_primary = true

        -- Vínculo direto com um professor cadastrado
        OR (
          COALESCE(a.teacher_id, '') <> ''
          AND EXISTS (
            SELECT 1
            FROM public.teachers t
            WHERE t.id = a.teacher_id
              AND t.name = p_teacher
          )
        )

        -- Sem professor vinculado: usa o escopo por núcleo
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

-- Escopo de escrita em núcleos (quem gerencia o quê)
CREATE OR REPLACE FUNCTION public.admin_pode_gerenciar_nucleo(p_nome text)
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
        a.is_primary = true
        -- Professor vinculado pode editar o núcleo onde dá aula
        OR (
          COALESCE(a.teacher_id, '') <> ''
          AND EXISTS (
            SELECT 1
            FROM public.teachers t
            JOIN public.nucleos n ON n.professor = t.name
            WHERE t.id = a.teacher_id
              AND n.name = p_nome
          )
        )
        -- Sem professor vinculado: escopo por núcleo; vazio = todos
        OR (
          COALESCE(a.teacher_id, '') = ''
          AND (
            COALESCE(cardinality(a.nucleos), 0) = 0
            OR p_nome = ANY (a.nucleos)
          )
        )
      )
  );
$$;

-- ----------------------------------------------------------------------------
-- POLÍTICAS
-- ----------------------------------------------------------------------------
DROP POLICY IF EXISTS "students_admin_all" ON public.students;
DROP POLICY IF EXISTS "students_admin_escopo" ON public.students;

CREATE POLICY "students_admin_escopo"
  ON public.students
  FOR ALL
  TO authenticated
  USING (
    public.is_admin_with_perm('alunos')
    AND public.admin_pode_gerenciar_aluno(teacher, nucleo)
  )
  WITH CHECK (
    public.is_admin_with_perm('alunos')
    AND public.admin_pode_gerenciar_aluno(teacher, nucleo)
  );

DROP POLICY IF EXISTS "nucleos_admin_write" ON public.nucleos;
DROP POLICY IF EXISTS "nucleos_admin_escopo" ON public.nucleos;

CREATE POLICY "nucleos_admin_escopo"
  ON public.nucleos
  FOR ALL
  TO authenticated
  USING (
    public.is_admin_with_perm('nucleos')
    AND public.admin_pode_gerenciar_nucleo(name)
  )
  WITH CHECK (
    public.is_admin_with_perm('nucleos')
    AND public.admin_pode_gerenciar_nucleo(name)
  );

COMMIT;

-- Conferência
SELECT a.email, a.name, a.is_primary, a.active, a.teacher_id, t.name AS professor_vinculado, a.nucleos
FROM public.admins a
LEFT JOIN public.teachers t ON t.id = a.teacher_id
ORDER BY a.is_primary DESC, a.name;
