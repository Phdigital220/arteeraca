# Configuração do Banco de Dados Supabase (Grátis, sem cartão)

Este guia conecta o site **Associação de Capoeira Arte e Raça** (`index.html`) ao **Supabase** (PostgreSQL + Login Google real + Storage para fotos e comprovantes Pix).

> Enquanto `SUPABASE_URL` e `SUPABASE_ANON_KEY` estiverem vazios no `index.html`, o site continua funcionando normalmente em **Modo Local** para testes.

---

## Passo 1 — Criar o projeto gratuito no Supabase
1. Acesse https://supabase.com e crie uma conta gratuita (não exige cartão de crédito).
2. Clique em **New Project**.
3. Escolha um nome (ex.: `arte-e-raca`), defina uma senha forte para o banco e selecione a região **South America (São Paulo)**.
4. Aguarde ~1 minuto até o projeto ficar pronto.

---

## Passo 2 — Criar as tabelas, buckets e regras de segurança (RLS)
1. No menu lateral do Supabase, abra **SQL Editor** → **New query**.
2. Copie **todo** o conteúdo do arquivo `supabase_schema.sql` desta pasta e cole no editor.
3. Clique em **Run** (Ctrl+Enter).

O script cria automaticamente:
- **Tabelas:** `site_config`, `admins`, `teachers`, `nucleos`, `events`, `products` e `orders`.
- **Segurança (RLS):**
  - Qualquer visitante pode ler vitrine, núcleos, eventos, professores e enviar novos pedidos.
  - **Somente e-mails Google cadastrados na tabela `admins`** conseguem editar o site, ver a lista de pedidos ou abrir comprovantes Pix.
  - O administrador principal (`phdigital250@gmail.com`) já vem pré-cadastrado.
- **Storage:**
  - `site-media` (público): fotos de núcleos, eventos, produtos e quadro de graduação.
  - `comprovantes-pix` (**privado**): comprovantes Pix dos alunos, abertos apenas pelo ADM via link temporário seguro.

---

## Passo 3 — Login por E-mail e Senha (sem confirmação por e-mail!)
1. No **Supabase**, vá em **Authentication → Providers → Email**:
   - Mantenha **Enable Email provider** ativado.
   - **Desative** a opção **Confirm email** e clique em **Save** *(assim novos responsáveis criados pelo ADM entram na hora com a senha inicial, sem precisar confirmar e-mail)*.
2. Crie o seu primeiro acesso (Administrador Principal) direto no Supabase:
   - Vá em **Authentication → Users → Add user → Create new user**.
   - Preencha **Email:** `phdigital250@gmail.com`, defina sua **Password**, deixe **Auto Confirm User** marcado e clique em **Create user**.
3. Pronto! Entre no site em **Área do Responsável** com esse e-mail e senha:
   - Para cadastrar novos responsáveis, vá em **Configurações → Administradores**, digite o e-mail, o nome, a **senha inicial** (ou clique em **Gerar**) e as permissões — o site já mostra um botão **Copiar Acesso para WhatsApp**.
   - Depois de entrar, cada responsável pode mudar sua própria senha clicando em **Minha Senha** na barra superior do painel.

---

## Passo 4 — Colar as chaves no `index.html`
1. No Supabase, abra **Project Settings → API** (ou **Connect → App Frameworks**).
2. Copie:
   - **Project URL** (`https://xxxxxxxxxxxx.supabase.co`)
   - **anon / public key** (chave pública segura para frontend; a segurança é garantida pelo RLS no servidor)
3. Abra `index.html`, localize as linhas no início do `<script>` e preencha:
   ```js
   const SUPABASE_URL = 'https://SEU-PROJETO.supabase.co';
   const SUPABASE_ANON_KEY = 'SUA-CHAVE-ANON-PUBLIC-AQUI';
   ```
4. Salve e recarregue o site. Ao entrar na **Área do Responsável**, o topo mostrará o selo verde **Supabase (Nuvem)**.

---

## Observação sobre o plano gratuito
- No plano gratuito do Supabase, projetos sem nenhuma requisição por **7 dias seguidos** entram em pausa automática e podem ser religados com 1 clique no painel.
- Ao publicar o site (ex.: GitHub Pages, Netlify ou Cloudflare Pages), lembre-se de subir `index.html` junto com a pasta `images/`.
