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

## Passo 3 — Configurar Login Híbrido (Google + E-mail/Senha e Link Mágico)

### A) Acesso por E-mail (Senha, 1º Acesso e Link Mágico — já vem ativo!)
1. No **Supabase**, confira em **Authentication → Providers → Email** se:
   - **Enable Email provider** está ativado.
   - **Confirm email** está ativado (garante que o responsável valide o e-mail no 1º acesso).
2. Como funciona para responsáveis sem Gmail (ex.: `@live.com`, `@hotmail.com`, `@icloud.com`):
   - Você primeiro cadastra o e-mail na aba **Configurações → Administradores**.
   - Depois o responsável abre **Área do Responsável → 1º Acesso / Link**, digita o e-mail e escolhe **Enviar Link de Acesso (sem senha)** ou **Criar Senha e Validar E-mail**.
   - Qualquer e-mail não cadastrado em `admins` é bloqueado automaticamente no servidor (`is_email_authorized_admin` + RLS).

### B) Login com Google (1 toque para quem usa Gmail)
1. No **Google Cloud Console** (https://console.cloud.google.com/apis/credentials):
   - Crie um projeto (ou use um existente) → **Credenciais** → **Criar credenciais** → **ID do cliente OAuth** (tipo **Aplicativo da Web**).
   - Em **URIs de redirecionamento autorizados**, adicione:
     ```text
     https://SEU-PROJETO.supabase.co/auth/v1/callback
     ```
     *(você encontra a URL exata no Supabase em **Authentication → Providers → Google**)*.
   - Copie o **Client ID** e o **Client Secret**.
2. No **Supabase**:
   - Vá em **Authentication → Providers → Google**, ative a chave e cole o **Client ID** e o **Client Secret**.
   - Vá em **Authentication → URL Configuration**:
     - Em **Site URL**, coloque o endereço onde o site será publicado (ou `http://127.0.0.1:8080` para testar localmente).
     - Em **Redirect URLs**, adicione tanto `http://127.0.0.1:8080/**` (testes locais) quanto a URL oficial do site publicado (ex.: `https://seudominio.com/**`).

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
