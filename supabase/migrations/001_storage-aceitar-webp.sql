-- ============================================================================
-- 001 — Garantir que o Storage aceite as imagens otimizadas pelo site
--
-- O site comprime as fotos no navegador antes de enviar e prefere o formato
-- WebP (~30% menor que JPEG). Se o bucket não listar image/webp em
-- allowed_mime_types, o upload é recusado pelo Storage.
--
-- Rode este arquivo no SQL Editor do Supabase. É seguro executar mais de uma vez.
-- ============================================================================

BEGIN;

-- Bucket público com as fotos do site (núcleos, eventos, produtos, graduação)
UPDATE storage.buckets
SET allowed_mime_types = ARRAY['image/jpeg', 'image/png', 'image/webp', 'image/gif'],
    file_size_limit = 5242880
WHERE id = 'site-media';

-- Bucket privado com os comprovantes Pix (aceita imagem e PDF)
UPDATE storage.buckets
SET allowed_mime_types = ARRAY['image/jpeg', 'image/png', 'image/webp', 'application/pdf'],
    file_size_limit = 5242880
WHERE id = 'comprovantes-pix';

COMMIT;

-- Conferência: deve listar image/webp nos dois buckets
SELECT id, public, file_size_limit, allowed_mime_types
FROM storage.buckets
WHERE id IN ('site-media', 'comprovantes-pix');
