# Migrations do Supabase — Arte e Raça

Esta pasta guarda **todo SQL de alteração do banco** (criar tabela, adicionar coluna, mudar política de segurança etc.).
O `supabase_schema.sql` da raiz é a **base** do projeto (executado uma única vez). Daqui pra frente, cada mudança vira um arquivo numerado aqui.

---

## Como funciona o fluxo

1. Você descreve o que precisa (ex.: "quero uma tabela de avisos com título, texto e data").
2. Eu escrevo o SQL neste formato:
   `supabase/migrations/001_descricao-curta.sql`
3. **Você** abre o Supabase → **SQL Editor** → **New query**, cola o conteúdo inteiro do arquivo e clica em **Run**.
4. Me avisa que rodou. Eu confiro pela API se a tabela/coluna existe e se o acesso público está correto.
5. Eu faço o commit do arquivo junto com as mudanças do `index.html` (quando houver).

> Enquanto o código novo não estiver publicado, o site continua no ar com a versão anterior — não tem risco de quebrar.

---

## Regras que eu sigo ao escrever o SQL

- **Idempotente:** pode rodar duas vezes sem erro
  (`CREATE TABLE IF NOT EXISTS`, `ADD COLUMN IF NOT EXISTS`, `DROP POLICY IF EXISTS` antes de `CREATE POLICY`).
- **Sempre com RLS:** toda tabela nova nasce com `ENABLE ROW LEVEL SECURITY` e políticas explícitas.
  - Leitura pública só quando o conteúdo é da vitrine/site.
  - Escrita sempre restrita a admin (`public.is_any_admin()`) ou permissão específica (`public.is_admin_with_perm('...')`).
- **Padrão de colunas:** `id TEXT PRIMARY KEY` quando o id vem do frontend; `created_at TIMESTAMPTZ NOT NULL DEFAULT now()`; `updated_at` + trigger quando houver edição.
- **Comentários em português**, igual ao `supabase_schema.sql`.
- **Nada de credencial** no SQL (sem chaves, senhas ou tokens).

---

## Ordem dos arquivos

Os arquivos são executados **um por vez, em ordem numérica**. Se dois já existirem, o próximo é sempre o maior + 1.

| Arquivo | O que faz |
|---|---|
| `_template.sql` | Modelo em branco para copiar (não executar) |

---

## Se algo der errado

O SQL Editor roda em transação por padrão quando o script tem `BEGIN; ... COMMIT;`.
Se aparecer erro, nada é aplicado — é só me mandar a mensagem de erro que eu corrijo o arquivo.
