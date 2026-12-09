-- ============================================================================
-- ASSOCIAÇÃO DE CAPOEIRA ARTE E RAÇA — SCHEMA SUPABASE (PostgreSQL + RLS)
-- Cole e execute este script inteiro no SQL Editor do seu projeto Supabase.
-- ============================================================================

-- 1. TABELAS PRINCIPAIS
-- ----------------------------------------------------------------------------

-- Configurações do site (chave Pix, imagem do quadro de graduação)
CREATE TABLE IF NOT EXISTS public.site_config (
  key TEXT PRIMARY KEY,
  value JSONB NOT NULL DEFAULT '{}'::jsonb,
  updated_at TIMESTAMPTZ NOT NULL DEFAULT now()
);

-- Administradores autorizados (e-mail e senha)
CREATE TABLE IF NOT EXISTS public.admins (
  email TEXT PRIMARY KEY,
  name TEXT NOT NULL DEFAULT 'Responsável Autorizado',
  is_primary BOOLEAN NOT NULL DEFAULT false,
  active BOOLEAN NOT NULL DEFAULT true,
  permissions TEXT[] NOT NULL DEFAULT ARRAY['nucleos','eventos','graduacao','vitrine','pedidos'],
  created_at TIMESTAMPTZ NOT NULL DEFAULT now()
);

ALTER TABLE public.admins ADD COLUMN IF NOT EXISTS active BOOLEAN NOT NULL DEFAULT true;

-- Professores dos núcleos (sincronizado automaticamente com Membros marcados como Professor)
CREATE TABLE IF NOT EXISTS public.teachers (
  id TEXT PRIMARY KEY,
  name TEXT NOT NULL,
  full_name TEXT DEFAULT '',
  graduation TEXT NOT NULL,
  phone TEXT NOT NULL,
  nucleo TEXT DEFAULT '',
  instagram TEXT DEFAULT '',
  photo TEXT DEFAULT '',
  bio TEXT DEFAULT '',
  show_public BOOLEAN NOT NULL DEFAULT false,
  created_at TIMESTAMPTZ NOT NULL DEFAULT now()
);

ALTER TABLE public.teachers ADD COLUMN IF NOT EXISTS full_name TEXT DEFAULT '';
ALTER TABLE public.teachers ADD COLUMN IF NOT EXISTS instagram TEXT DEFAULT '';
ALTER TABLE public.teachers ADD COLUMN IF NOT EXISTS photo TEXT DEFAULT '';
ALTER TABLE public.teachers ADD COLUMN IF NOT EXISTS bio TEXT DEFAULT '';
ALTER TABLE public.teachers ADD COLUMN IF NOT EXISTS show_public BOOLEAN NOT NULL DEFAULT false;

-- Núcleos e horários
CREATE TABLE IF NOT EXISTS public.nucleos (
  id TEXT PRIMARY KEY,
  name TEXT NOT NULL,
  professor TEXT NOT NULL,
  whatsapp TEXT NOT NULL,
  address TEXT NOT NULL,
  maps_url TEXT DEFAULT '',
  schedule TEXT NOT NULL,
  instagram TEXT DEFAULT '',
  photos TEXT[] NOT NULL DEFAULT ARRAY[]::TEXT[],
  created_at TIMESTAMPTZ NOT NULL DEFAULT now()
);

-- Próximos eventos
CREATE TABLE IF NOT EXISTS public.events (
  id TEXT PRIMARY KEY,
  title TEXT NOT NULL,
  date TEXT NOT NULL,
  time TEXT NOT NULL,
  location TEXT NOT NULL,
  maps_url TEXT DEFAULT '',
  image TEXT DEFAULT '',
  description TEXT NOT NULL,
  created_at TIMESTAMPTZ NOT NULL DEFAULT now()
);

-- Produtos da vitrine
CREATE TABLE IF NOT EXISTS public.products (
  id TEXT PRIMARY KEY,
  name TEXT NOT NULL,
  category TEXT NOT NULL CHECK (category IN ('uniformes', 'camisetas', 'acessorios')),
  price NUMERIC(10, 2) NOT NULL CHECK (price > 0),
  description TEXT NOT NULL,
  image TEXT DEFAULT '',
  sizes TEXT[] NOT NULL DEFAULT ARRAY[]::TEXT[],
  in_stock BOOLEAN NOT NULL DEFAULT true,
  created_at TIMESTAMPTZ NOT NULL DEFAULT now()
);

-- Pedidos de uniformes (dados pessoais protegidos por RLS)
CREATE TABLE IF NOT EXISTS public.orders (
  id TEXT PRIMARY KEY,
  code TEXT NOT NULL,
  timestamp_label TEXT NOT NULL,
  name TEXT NOT NULL,
  nickname TEXT DEFAULT '',
  whatsapp TEXT NOT NULL,
  category TEXT DEFAULT '',
  product_name TEXT NOT NULL,
  size TEXT NOT NULL DEFAULT 'Sem tamanho',
  has_sizes BOOLEAN NOT NULL DEFAULT false,
  qty INTEGER NOT NULL DEFAULT 1 CHECK (qty >= 1),
  total NUMERIC(10, 2) NOT NULL CHECK (total >= 0),
  nucleo TEXT NOT NULL,
  teacher TEXT DEFAULT '',
  obs TEXT DEFAULT '',
  pix_key TEXT DEFAULT '',
  receipt_path TEXT DEFAULT '',
  receipt_name TEXT DEFAULT '',
  paid BOOLEAN NOT NULL DEFAULT false,
  supplier_requested BOOLEAN NOT NULL DEFAULT false,
  supplier_requested_at TIMESTAMPTZ,
  delivered BOOLEAN NOT NULL DEFAULT false,
  delivered_at TIMESTAMPTZ,
  cancelled BOOLEAN NOT NULL DEFAULT false,
  created_at TIMESTAMPTZ NOT NULL DEFAULT now()
);

ALTER TABLE public.orders ADD COLUMN IF NOT EXISTS receipt_name TEXT DEFAULT '';
ALTER TABLE public.orders ADD COLUMN IF NOT EXISTS supplier_requested BOOLEAN NOT NULL DEFAULT false;
ALTER TABLE public.orders ADD COLUMN IF NOT EXISTS supplier_requested_at TIMESTAMPTZ;
ALTER TABLE public.orders ADD COLUMN IF NOT EXISTS delivered BOOLEAN NOT NULL DEFAULT false;
ALTER TABLE public.orders ADD COLUMN IF NOT EXISTS delivered_at TIMESTAMPTZ;

CREATE TABLE IF NOT EXISTS public.students (
  id TEXT PRIMARY KEY,
  name TEXT NOT NULL,
  nickname TEXT DEFAULT '',
  birth_date TEXT DEFAULT '',
  whatsapp TEXT NOT NULL,
  email TEXT DEFAULT '',
  instagram TEXT DEFAULT '',
  photo TEXT DEFAULT '',
  guardian_name TEXT DEFAULT '',
  guardian_phone TEXT DEFAULT '',
  nucleo TEXT NOT NULL,
  teacher TEXT DEFAULT '',
  category TEXT NOT NULL DEFAULT 'Adulto',
  graduation TEXT DEFAULT 'Sem corda (Iniciante)',
  start_date TEXT DEFAULT '',
  obs TEXT DEFAULT '',
  is_teacher BOOLEAN NOT NULL DEFAULT false,
  teacher_role TEXT DEFAULT '',
  bio TEXT DEFAULT '',
  show_public BOOLEAN NOT NULL DEFAULT false,
  lgpd_consent BOOLEAN NOT NULL DEFAULT false,
  lgpd_consent_at TIMESTAMPTZ,
  image_consent BOOLEAN NOT NULL DEFAULT false,
  status TEXT NOT NULL DEFAULT 'pendente',
  created_at TIMESTAMPTZ NOT NULL DEFAULT now()
);

ALTER TABLE public.students ADD COLUMN IF NOT EXISTS email TEXT DEFAULT '';
ALTER TABLE public.students ADD COLUMN IF NOT EXISTS instagram TEXT DEFAULT '';
ALTER TABLE public.students ADD COLUMN IF NOT EXISTS photo TEXT DEFAULT '';
ALTER TABLE public.students ADD COLUMN IF NOT EXISTS is_teacher BOOLEAN NOT NULL DEFAULT false;
ALTER TABLE public.students ADD COLUMN IF NOT EXISTS teacher_role TEXT DEFAULT '';
ALTER TABLE public.students ADD COLUMN IF NOT EXISTS bio TEXT DEFAULT '';
ALTER TABLE public.students ADD COLUMN IF NOT EXISTS show_public BOOLEAN NOT NULL DEFAULT false;
ALTER TABLE public.students ADD COLUMN IF NOT EXISTS lgpd_consent BOOLEAN NOT NULL DEFAULT false;
ALTER TABLE public.students ADD COLUMN IF NOT EXISTS lgpd_consent_at TIMESTAMPTZ;
ALTER TABLE public.students ADD COLUMN IF NOT EXISTS image_consent BOOLEAN NOT NULL DEFAULT false;

CREATE INDEX IF NOT EXISTS idx_orders_created_at ON public.orders (created_at DESC);
CREATE INDEX IF NOT EXISTS idx_events_date ON public.events (date ASC);
CREATE INDEX IF NOT EXISTS idx_students_created_at ON public.students (created_at DESC);

-- 2. FUNÇÕES DE AUTORIZAÇÃO (SECURITY DEFINER)
-- ----------------------------------------------------------------------------

CREATE OR REPLACE FUNCTION public.current_user_email()
RETURNS TEXT
LANGUAGE SQL
STABLE
AS $$
  SELECT lower(coalesce(auth.jwt() ->> 'email', ''));
$$;

CREATE OR REPLACE FUNCTION public.is_any_admin()
RETURNS BOOLEAN
LANGUAGE SQL
STABLE
SECURITY DEFINER
SET search_path = public
AS $$
  SELECT EXISTS (
    SELECT 1
    FROM public.admins a
    WHERE lower(a.email) = public.current_user_email()
      AND (a.is_primary = true OR a.active = true)
  );
$$;

CREATE OR REPLACE FUNCTION public.is_admin_with_perm(req_perm TEXT)
RETURNS BOOLEAN
LANGUAGE SQL
STABLE
SECURITY DEFINER
SET search_path = public
AS $$
  SELECT EXISTS (
    SELECT 1
    FROM public.admins a
    WHERE lower(a.email) = public.current_user_email()
      AND (a.is_primary = true OR a.active = true)
      AND (a.is_primary = true OR req_perm = ANY(a.permissions))
  );
$$;

-- Validação pública pré-cadastro (impede estranhos ou inativos)
CREATE OR REPLACE FUNCTION public.is_email_authorized_admin(p_email TEXT)
RETURNS BOOLEAN
LANGUAGE SQL
STABLE
SECURITY DEFINER
SET search_path = public
AS $$
  SELECT EXISTS (
    SELECT 1
    FROM public.admins a
    WHERE lower(a.email) = lower(trim(coalesce(p_email, '')))
      AND (a.is_primary = true OR a.active = true)
  );
$$;

GRANT EXECUTE ON FUNCTION public.is_email_authorized_admin(TEXT) TO anon, authenticated;

-- Exclui definitivamente um administrador não-principal da tabela admins e do auth.users
CREATE OR REPLACE FUNCTION public.admin_delete_user(target_email TEXT)
RETURNS BOOLEAN
LANGUAGE plpgsql
SECURITY DEFINER
SET search_path = public, auth
AS $$
DECLARE
  clean_email TEXT := lower(trim(coalesce(target_email, '')));
  target_primary BOOLEAN;
BEGIN
  IF NOT public.is_admin_with_perm('admins') THEN
    RAISE EXCEPTION 'Sem permissão para excluir administradores.';
  END IF;

  SELECT is_primary INTO target_primary
  FROM public.admins
  WHERE lower(email) = clean_email;

  IF target_primary IS TRUE THEN
    RAISE EXCEPTION 'Não é possível excluir o Administrador Principal.';
  END IF;

  DELETE FROM public.admins WHERE lower(email) = clean_email AND is_primary = false;
  DELETE FROM auth.users WHERE lower(email) = clean_email;
  RETURN true;
END;
$$;

GRANT EXECUTE ON FUNCTION public.admin_delete_user(TEXT) TO authenticated;

-- Permite ao Administrador com permissão 'admins' redefinir a senha de qualquer responsável cadastrado
CREATE OR REPLACE FUNCTION public.admin_reset_user_password(target_email TEXT, new_password TEXT)
RETURNS BOOLEAN
LANGUAGE plpgsql
SECURITY DEFINER
SET search_path = public, auth, extensions
AS $$
DECLARE
  clean_email TEXT := lower(trim(coalesce(target_email, '')));
  updated_rows INTEGER;
BEGIN
  IF NOT public.is_admin_with_perm('admins') THEN
    RAISE EXCEPTION 'Sem permissão para alterar senha de administradores.';
  END IF;

  IF length(coalesce(new_password, '')) < 6 THEN
    RAISE EXCEPTION 'A senha deve ter pelo menos 6 caracteres.';
  END IF;

  IF NOT EXISTS (SELECT 1 FROM public.admins WHERE lower(email) = clean_email) THEN
    RAISE EXCEPTION 'E-mail não encontrado na lista de administradores.';
  END IF;

  UPDATE auth.users
  SET encrypted_password = extensions.crypt(new_password, extensions.gen_salt('bf')),
      email_confirmed_at = coalesce(email_confirmed_at, now()),
      updated_at = now()
  WHERE lower(email) = clean_email;

  GET DIAGNOSTICS updated_rows = ROW_COUNT;
  RETURN updated_rows > 0;
END;
$$;

GRANT EXECUTE ON FUNCTION public.admin_reset_user_password(TEXT, TEXT) TO authenticated;

-- Garante permissões da API nas tabelas e funções públicas
GRANT USAGE ON SCHEMA public TO anon, authenticated;
GRANT SELECT, INSERT, UPDATE, DELETE ON ALL TABLES IN SCHEMA public TO anon, authenticated;

-- 3. ROW LEVEL SECURITY (RLS)
-- ----------------------------------------------------------------------------

ALTER TABLE public.site_config ENABLE ROW LEVEL SECURITY;
ALTER TABLE public.admins ENABLE ROW LEVEL SECURITY;
ALTER TABLE public.teachers ENABLE ROW LEVEL SECURITY;
ALTER TABLE public.nucleos ENABLE ROW LEVEL SECURITY;
ALTER TABLE public.events ENABLE ROW LEVEL SECURITY;
ALTER TABLE public.products ENABLE ROW LEVEL SECURITY;
ALTER TABLE public.orders ENABLE ROW LEVEL SECURITY;
ALTER TABLE public.students ENABLE ROW LEVEL SECURITY;

-- Limpa políticas anteriores para permitir reexecução segura
DO $$
DECLARE
  pol RECORD;
BEGIN
  FOR pol IN
    SELECT policyname, tablename
    FROM pg_policies
    WHERE schemaname = 'public'
      AND tablename IN ('site_config','admins','teachers','nucleos','events','products','orders','students')
  LOOP
    EXECUTE format('DROP POLICY IF EXISTS %I ON public.%I', pol.policyname, pol.tablename);
  END LOOP;
END $$;

-- site_config: leitura pública; escrita por ADM com permissão correspondente
CREATE POLICY "site_config_public_read"
  ON public.site_config FOR SELECT
  USING (true);

CREATE POLICY "site_config_admin_insert"
  ON public.site_config FOR INSERT
  WITH CHECK (
    (key = 'pix' AND public.is_admin_with_perm('pedidos'))
    OR (key = 'graduacao' AND public.is_admin_with_perm('graduacao'))
    OR (key = 'contact' AND public.is_admin_with_perm('admins'))
    OR (key = 'sponsors' AND public.is_admin_with_perm('eventos'))
  );

CREATE POLICY "site_config_admin_update"
  ON public.site_config FOR UPDATE
  USING (
    (key = 'pix' AND public.is_admin_with_perm('pedidos'))
    OR (key = 'graduacao' AND public.is_admin_with_perm('graduacao'))
    OR (key = 'contact' AND public.is_admin_with_perm('admins'))
    OR (key = 'sponsors' AND public.is_admin_with_perm('eventos'))
  )
  WITH CHECK (
    (key = 'pix' AND public.is_admin_with_perm('pedidos'))
    OR (key = 'graduacao' AND public.is_admin_with_perm('graduacao'))
    OR (key = 'contact' AND public.is_admin_with_perm('admins'))
    OR (key = 'sponsors' AND public.is_admin_with_perm('eventos'))
  );

-- admins: somente administradores veem a lista; somente ADM 'admins' edita (sem apagar o principal)
CREATE POLICY "admins_read_own_or_admin"
  ON public.admins FOR SELECT
  USING (public.is_any_admin());

CREATE POLICY "admins_insert"
  ON public.admins FOR INSERT
  WITH CHECK (public.is_admin_with_perm('admins') AND is_primary = false);

CREATE POLICY "admins_update"
  ON public.admins FOR UPDATE
  USING (public.is_admin_with_perm('admins') AND is_primary = false)
  WITH CHECK (public.is_admin_with_perm('admins') AND is_primary = false);

CREATE POLICY "admins_delete"
  ON public.admins FOR DELETE
  USING (public.is_admin_with_perm('admins') AND is_primary = false);

-- teachers: leitura pública; gestão por ADM 'nucleos'
CREATE POLICY "teachers_public_read"
  ON public.teachers FOR SELECT
  USING (true);

CREATE POLICY "teachers_admin_write"
  ON public.teachers FOR ALL
  USING (public.is_admin_with_perm('nucleos'))
  WITH CHECK (public.is_admin_with_perm('nucleos'));

-- nucleos: leitura pública; gestão por ADM 'nucleos'
CREATE POLICY "nucleos_public_read"
  ON public.nucleos FOR SELECT
  USING (true);

CREATE POLICY "nucleos_admin_write"
  ON public.nucleos FOR ALL
  USING (public.is_admin_with_perm('nucleos'))
  WITH CHECK (public.is_admin_with_perm('nucleos'));

-- events: leitura pública; gestão por ADM 'eventos'
CREATE POLICY "events_public_read"
  ON public.events FOR SELECT
  USING (true);

CREATE POLICY "events_admin_write"
  ON public.events FOR ALL
  USING (public.is_admin_with_perm('eventos'))
  WITH CHECK (public.is_admin_with_perm('eventos'));

-- products: leitura pública; gestão por ADM 'vitrine'
CREATE POLICY "products_public_read"
  ON public.products FOR SELECT
  USING (true);

CREATE POLICY "products_admin_write"
  ON public.products FOR ALL
  USING (public.is_admin_with_perm('vitrine'))
  WITH CHECK (public.is_admin_with_perm('vitrine'));

-- orders: visitante pode APENAS criar pedido novo COM comprovante anexado (não pago, não solicitado, não entregue, não cancelado);
-- ADM 'pedidos' pode lançar pedidos manualmente (inclusive já marcados como pagos / sem comprovante obrigatório) e gerir todos os pedidos
CREATE POLICY "orders_public_insert"
  ON public.orders FOR INSERT
  WITH CHECK (
    paid = false
    AND supplier_requested = false
    AND delivered = false
    AND cancelled = false
    AND coalesce(receipt_path, '') <> ''
  );

CREATE POLICY "orders_admin_insert"
  ON public.orders FOR INSERT
  WITH CHECK (public.is_admin_with_perm('pedidos'));

CREATE POLICY "orders_admin_select"
  ON public.orders FOR SELECT
  USING (public.is_admin_with_perm('pedidos'));

CREATE POLICY "orders_admin_update"
  ON public.orders FOR UPDATE
  USING (public.is_admin_with_perm('pedidos'))
  WITH CHECK (public.is_admin_with_perm('pedidos'));

CREATE POLICY "orders_admin_delete"
  ON public.orders FOR DELETE
  USING (public.is_admin_with_perm('pedidos'));

-- students: visitante com o link direto (#matricula) pode APENAS enviar ficha como 'pendente';
-- somente ADM com permissão 'alunos' lê, aprova, cadastra, edita ou exclui alunos
CREATE POLICY "students_public_insert"
  ON public.students FOR INSERT
  WITH CHECK (status = 'pendente');

CREATE POLICY "students_admin_all"
  ON public.students FOR ALL
  USING (public.is_admin_with_perm('alunos'))
  WITH CHECK (public.is_admin_with_perm('alunos'));

-- 4. STORAGE BUCKETS & POLÍTICAS DE ARQUIVOS
-- ----------------------------------------------------------------------------

-- Bucket público para fotos do site (núcleos, eventos, produtos, quadro de graduação)
INSERT INTO storage.buckets (id, name, public, file_size_limit, allowed_mime_types)
VALUES (
  'site-media',
  'site-media',
  true,
  5242880,
  ARRAY['image/jpeg', 'image/png', 'image/webp', 'image/gif']
)
ON CONFLICT (id) DO UPDATE SET
  public = true,
  file_size_limit = 5242880;

-- Bucket PRIVADO para comprovantes Pix dos alunos (acessível só por ADM via URL assinada)
INSERT INTO storage.buckets (id, name, public, file_size_limit, allowed_mime_types)
VALUES (
  'comprovantes-pix',
  'comprovantes-pix',
  false,
  5242880,
  ARRAY['image/jpeg', 'image/png', 'image/webp', 'application/pdf']
)
ON CONFLICT (id) DO UPDATE SET
  public = false,
  file_size_limit = 5242880;

-- Limpa políticas antigas de storage criadas por este script
DROP POLICY IF EXISTS "site_media_public_read" ON storage.objects;
DROP POLICY IF EXISTS "site_media_admin_insert" ON storage.objects;
DROP POLICY IF EXISTS "site_media_admin_update" ON storage.objects;
DROP POLICY IF EXISTS "site_media_admin_delete" ON storage.objects;
DROP POLICY IF EXISTS "comprovantes_public_upload" ON storage.objects;
DROP POLICY IF EXISTS "comprovantes_admin_read" ON storage.objects;
DROP POLICY IF EXISTS "comprovantes_admin_delete" ON storage.objects;

-- Políticas de site-media
CREATE POLICY "site_media_public_read"
  ON storage.objects FOR SELECT
  USING (bucket_id = 'site-media');

CREATE POLICY "site_media_admin_insert"
  ON storage.objects FOR INSERT
  WITH CHECK (bucket_id = 'site-media' AND public.is_any_admin());

CREATE POLICY "site_media_admin_update"
  ON storage.objects FOR UPDATE
  USING (bucket_id = 'site-media' AND public.is_any_admin());

CREATE POLICY "site_media_admin_delete"
  ON storage.objects FOR DELETE
  USING (bucket_id = 'site-media' AND public.is_any_admin());

-- Políticas de comprovantes-pix (qualquer aluno envia; somente ADM 'pedidos' lê/apaga)
CREATE POLICY "comprovantes_public_upload"
  ON storage.objects FOR INSERT
  WITH CHECK (bucket_id = 'comprovantes-pix');

CREATE POLICY "comprovantes_admin_read"
  ON storage.objects FOR SELECT
  USING (bucket_id = 'comprovantes-pix' AND public.is_admin_with_perm('pedidos'));

CREATE POLICY "comprovantes_admin_delete"
  ON storage.objects FOR DELETE
  USING (bucket_id = 'comprovantes-pix' AND public.is_admin_with_perm('pedidos'));

-- 5. DADOS INICIAIS (SEED — NÃO SOBRESCREVE SE JÁ EXISTIREM)
-- ----------------------------------------------------------------------------

INSERT INTO public.admins (email, name, is_primary, permissions)
VALUES (
  'phdigital250@gmail.com',
  'Phellipe Pereira (Admin Principal)',
  true,
  ARRAY['nucleos','eventos','graduacao','vitrine','pedidos','admins']
)
ON CONFLICT (email) DO NOTHING;

INSERT INTO public.site_config (key, value)
VALUES
  ('pix', '{"key": "maliciadabahia@live.com", "receiver": "Associação de Capoeira Arte e Raça"}'::jsonb),
  ('graduacao', '{"imageUrl": ""}'::jsonb)
ON CONFLICT (key) DO NOTHING;

INSERT INTO public.teachers (id, name, graduation, phone, nucleo)
VALUES
  ('prof-emilio', 'Mestre Emílio', 'Mestre', '(41) 99999-0000', 'Sede Sítio Cercado — Curitiba'),
  ('prof-gaivota', 'Mestra Gaivota', 'Mestra', '(41) 99999-0000', 'Núcleo Guaratuba — Litoral PR'),
  ('prof-chorao', 'Professor Chorão', 'Professor', '(41) 99999-0000', 'Núcleo Pinheirinho — Curitiba')
ON CONFLICT (id) DO NOTHING;

INSERT INTO public.nucleos (id, name, professor, whatsapp, address, maps_url, schedule, instagram, photos)
VALUES
  (
    'sitio-cercado',
    'Sede Sítio Cercado — Curitiba',
    'Mestre Emílio',
    '(41) 99999-0000',
    'Rua Francisco José Lobo — Sítio Cercado, Curitiba/PR',
    'https://www.google.com/maps/search/?api=1&query=Rua+Francisco+Jose+Lobo+Sitio+Cercado+Curitiba+PR',
    'Seg a Sex • 18h00 (editar horários)',
    'https://www.instagram.com/arteeracaoficial/',
    ARRAY['images/roda-hero.jpg']
  ),
  (
    'pinheirinho',
    'Núcleo Pinheirinho — Curitiba',
    'Equipe Arte e Raça (ONG Acepp)',
    '(41) 99999-0000',
    'Vila São Carlos do Pinheirinho — Curitiba/PR',
    'https://www.google.com/maps/search/?api=1&query=Vila+Sao+Carlos+Pinheirinho+Curitiba+PR',
    'Consultar turmas infantis e juvenis',
    'https://www.instagram.com/arteeracaoficial/',
    ARRAY[]::TEXT[]
  ),
  (
    'guaratuba',
    'Núcleo Guaratuba — Litoral PR',
    'Mestra Gaivota & Prof. Gaivotinha',
    '(41) 99999-0000',
    'Guaratuba — Paraná (ativo desde 2016)',
    'https://www.google.com/maps/search/?api=1&query=Guaratuba+Parana',
    'Consultar dias e horários locais',
    'https://www.instagram.com/arteeracaoficial/',
    ARRAY[]::TEXT[]
  )
ON CONFLICT (id) DO NOTHING;

INSERT INTO public.events (id, title, date, time, location, maps_url, image, description)
VALUES
  (
    'ev-roda-mensal',
    'Roda Mensal Arte e Raça (Exemplo)',
    '2026-12-19',
    '15h00 às 18h00',
    'Rua Francisco José Lobo — Sítio Cercado, Curitiba/PR',
    'https://www.google.com/maps/search/?api=1&query=Rua+Francisco+Jose+Lobo+Sitio+Cercado+Curitiba+PR',
    'images/roda-hero.jpg',
    'Roda aberta de integração entre alunos, graduados e convidados. Traga seu berimbau!'
  ),
  (
    'ev-batizado',
    'Batizado e Troca de Cordas (Exemplo)',
    '2027-03-20',
    '14h00 às 19h00',
    'Curitiba — PR (Local a confirmar)',
    '',
    '',
    'Cerimônia oficial de batizado e graduação infantil e adulta com Mestre Emílio.'
  )
ON CONFLICT (id) DO NOTHING;

INSERT INTO public.products (id, name, category, price, description, image, sizes, in_stock)
VALUES
  (
    'abada-completo',
    'Abadá Completo Oficial',
    'uniformes',
    150.00,
    'Calça de helanca resistente para treino e roda + camiseta branca do grupo.',
    'images/produto-abada.jpg',
    ARRAY['Infantil', 'P', 'M', 'G', 'GG'],
    true
  ),
  (
    'camiseta-treino',
    'Camiseta Oficial de Treino',
    'camisetas',
    65.00,
    'Malha leve e respirável com detalhes nas cores da Associação Arte e Raça.',
    'images/produto-camiseta.jpg',
    ARRAY['Infantil', 'P', 'M', 'G', 'GG'],
    true
  ),
  (
    'corda-graduacao',
    'Corda de Graduação Trançada',
    'acessorios',
    45.00,
    'Corda artesanal em algodão trançado nas cores oficiais de graduação.',
    'images/produto-corda.jpg',
    ARRAY[]::TEXT[],
    true
  ),
  (
    'pandeiro-oficial',
    'Pandeiro Oficial Arte e Raça',
    'acessorios',
    160.00,
    'Pandeiro de madeira com platinelas metálicas e pele personalizada com a logo da Associação Arte e Raça.',
    'images/produto-pandeiro.jpg',
    ARRAY[]::TEXT[],
    true
  ),
  (
    'berimbau-artesanal',
    'Berimbau Artesanal Completo',
    'acessorios',
    220.00,
    'Berimbau tradicional em biriba com cabaça selecionada, arame, baqueta, caxixi trançado e dobrão.',
    'images/produto-berimbau.jpg',
    ARRAY[]::TEXT[],
    true
  ),
  (
    'caneca-oficial',
    'Caneca Oficial Arte e Raça',
    'acessorios',
    40.00,
    'Caneca de porcelana branca com interior vermelho e estampa oficial do brasão Arte e Raça.',
    'images/produto-caneca.jpg',
    ARRAY[]::TEXT[],
    true
  ),
  (
    'chaveiro-arte-raca',
    'Chaveiro Oficial Arte e Raça',
    'acessorios',
    20.00,
    'Chaveiro metálico redondo com acabamento resinado e brasão oficial da Associação Arte e Raça.',
    'images/produto-chaveiro.jpg',
    ARRAY[]::TEXT[],
    true
  )
ON CONFLICT (id) DO NOTHING;
