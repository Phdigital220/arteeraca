-- ============================================================================
-- 006 — Corrigir o nome do professor gravado nos alunos
--
-- PROBLEMA:
--   O formulário de membro salvava em students.teacher o rótulo do seletor,
--   por exemplo "PH (Estagiário)", em vez do nome puro "PH". Com isso o
--   professor logado não encontrava os próprios alunos, porque a regra
--   compara students.teacher com teachers.name.
--
-- Este script remove o sufixo " (graduação)" APENAS quando o texto restante
-- corresponde a um professor realmente cadastrado.
--
-- Seguro executar mais de uma vez.
-- ============================================================================

BEGIN;

UPDATE public.students s
SET teacher = regexp_replace(s.teacher, '\s*\(.*\)\s*$', '')
WHERE s.teacher ~ '\s*\(.*\)\s*$'
  AND EXISTS (
    SELECT 1
    FROM public.teachers t
    WHERE t.name = regexp_replace(s.teacher, '\s*\(.*\)\s*$', '')
  );

COMMIT;

-- Conferência: deve mostrar apenas nomes puros
SELECT teacher, COUNT(*) AS alunos
FROM public.students
WHERE COALESCE(teacher, '') <> ''
GROUP BY teacher
ORDER BY teacher;
