# Desenvolvimento local — Arte e Raça

Guia rápido de como rodar, editar e publicar o site.

---

## 1. Rodar localmente

```bash
python -m http.server 5500
```

Depois abra **http://localhost:5500**.

> Use sempre `http://localhost`, nunca abra o arquivo direto (`file://`).
> O login do Supabase e o carregamento de imagens dependem de um servidor HTTP.

---

## 2. Editar estilos (CSS)

O CSS **não é mais carregado pelo CDN do Tailwind**. Ele é gerado localmente
no arquivo `styles.css` a partir de `src/tailwind.css`.

Isso significa que, **ao usar uma classe Tailwind que ainda não existe no site**,
é preciso rebuildar o CSS:

```bash
npm install          # só na primeira vez
npm run build:css
```

Ou deixar reconstruindo automaticamente enquanto edita:

```bash
npm run watch:css
```

Se esquecer desse passo, a classe nova simplesmente não terá efeito.

### Onde ficam os arquivos

| Arquivo | Papel |
|---|---|
| `index.html` | Página principal (SPA com todas as telas) |
| `src/tailwind.css` | Entrada do Tailwind (`@tailwind base/components/utilities`) |
| `tailwind.config.js` | Diz ao Tailwind quais arquivos escanear |
| `styles.css` | **Gerado** — não editar à mão |
| `404.html` | Página de erro do GitHub Pages |
| `robots.txt` / `sitemap.xml` | SEO |

> `styles.css` é gerado, mas **deve ser commitado**, porque o GitHub Pages
> não roda build. É ele que o navegador baixa.

---

## 3. Antes de publicar

```bash
npm run build:css
python tools/verificar-site.py
```

O verificador checa:

- arquivos e imagens referenciados que não existem;
- `<img>` sem `alt`;
- CDN do Tailwind ainda presente;
- classes Tailwind usadas no HTML que não foram geradas no `styles.css`.

Se aparecer `Tudo certo. Pode publicar.`, pode seguir.

---

## 4. Otimizar imagens novas

Ao adicionar fotos, rode:

```bash
pip install Pillow          # só na primeira vez
python tools/otimizar-imagens.py
```

Ele redimensiona e recomprime tudo em `images/`, mantendo os mesmos nomes.
Os originais continuam recuperáveis pelo histórico do Git.

---

## 5. Publicar

O site é publicado pelo **GitHub Pages** a partir da branch `main`
em https://phdigital220.github.io/arteeraca/

```bash
git add -A
git commit -m "descrição da alteração"
git push
```

A publicação leva cerca de 1 minuto após o push.

---

## 6. Banco de dados

Mudanças de estrutura (tabelas, colunas, políticas de segurança) ficam em
`supabase/migrations/`. Veja o `README.md` daquela pasta.

As chaves do Supabase em `index.html` são as **públicas** (`publishable`/anon).
A segurança real vem das políticas de RLS. Nunca coloque a chave
`service_role` no repositório — ele é público.
