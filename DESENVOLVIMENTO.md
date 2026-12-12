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
npm test
npm run verificar
```

- **`npm test`** — checa a sintaxe de todos os scripts do `index.html` e roda os
  testes da compressão de imagens.
- **`npm run verificar`** — checa arquivos e imagens que não existem, `<img>` sem
  `alt`, CDN do Tailwind e classes usadas sem CSS gerado.

Se aparecer `Tudo certo. Pode publicar.`, pode seguir.

---

## 3.1 Upload de imagens (automático)

**Toda imagem enviada pelo painel é otimizada antes de chegar ao servidor.**
Não é preciso fazer nada: o navegador redimensiona, comprime e converte.

| Onde | Largura máxima | Limite de tamanho |
|---|---|---|
| Produtos da loja | 900 px | 200 KB |
| Núcleos | 1000 px | 260 KB |
| Eventos | 1000 px | 300 KB |
| Membros / Professores | 600 px | 150 KB |
| Patrocinadores | 600 px | 150 KB |
| Quadro de graduação | 1400 px | 600 KB |
| Comprovante Pix | 1400 px | 900 KB (sempre JPEG) |

Detalhes do comportamento:

- O formato preferido é **WebP** (~30% menor que JPEG). Se o navegador do
  responsável não suportar, cai automaticamente para JPEG.
- Se o bucket do Storage recusar WebP, o site reenvia em JPEG sem avisar o usuário.
- A qualidade é reduzida em passos até caber no limite; se ainda assim passar,
  a imagem é redimensionada novamente.
- O painel mostra um aviso do tipo *"Imagem otimizada: 3,4 MB → 178 KB (95% menor)"*.
- Arquivos acima de **25 MB** são recusados com mensagem clara.

> Comprovantes Pix são sempre salvos em JPEG para garantir que abram em qualquer
> celular e possam ser impressos.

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

Migrações já criadas:

| Arquivo | O que faz |
|---|---|
| `001_storage-aceitar-webp.sql` | Libera `image/webp` nos buckets (imagens ~30% menores) |
| `002_nucleos-ordem-destaque.sql` | Adiciona `sort_order`, `highlight` e `badge` em `nucleos` |

> O site funciona sem a 002 (cai na ordem antiga e avisa ao salvar), mas a
> ordenação e o destaque só aparecem depois de rodá-la.

---

## 7. Núcleos: ordenar e destacarNo painel, cada card de núcleo tem, no canto superior direito:

| Botão | O que faz |
|---|---|
| ⌃ | Move o núcleo uma posição para cima |
| ⌄ | Move uma posição para baixo |
| ★ | Liga/desliga o destaque (borda vermelha no card) |
| ✏ | Edita |
| 🗑 | Remove |

No formulário, o campo **"Selo em destaque"** adiciona a etiqueta sobre a foto:
*"Sede"*, *"Vagas abertas"*, *"Novo"* (até 24 caracteres).

A ordem é salva no banco (`sort_order`) e vale também para as listas de
seleção de núcleo nos formulários de pedido e matrícula.

---

## 8. Formulários em modal

Todos os cadastros do painel abrem em **modal**, nunca empurrando a página:

| Formulário | ID |
|---|---|
| Produto | `product-form-panel` |
| Patrocinador | `sponsors-form-panel` |
| Evento | `event-form-panel` |
| Núcleo | `nucleo-form-panel` |
| Membro | `student-modal` |
| Administrador | `edit-admin-modal` |

Comportamento:

- **Celular:** sobe de baixo como gaveta, ocupando até 92% da altura,
  com o conteúdo rolando por dentro e o botão de salvar fixo no rodapé.
- **Desktop:** modal centralizado.
- Fecha ao clicar no fundo escuro, no **Esc** ou no **X**.
- Ao mudar de página com um formulário aberto, o site pergunta antes de
  descartar (função `getOpenAdminFormInfo`).

> Ao criar um formulário novo, siga o mesmo casco: `role="dialog"`,
> `aria-modal="true"`, `flex items-end sm:items-center`,
> um `div.modal-scroll` para o conteúdo e um rodapé `sticky bottom-0`.

---

## 9. Colar imagem com Ctrl+V

Todos os campos de imagem aceitam **colar** uma imagem da área de transferência,
sem precisar salvar o arquivo antes:

| Campo | Onde |
|---|---|
| `st-foto` | Foto do membro |
| `nuc-fotos` | Fotos do núcleo (até 3) |
| `ev-foto` | Foto do evento |
| `prod-foto` | Foto do produto |
| `sponsor-logo` | Logo do patrocinador |
| `pedido-comprovante` | Comprovante Pix (aceita imagem e PDF) |
| `grad-custom-img-input` | Quadro de graduação |

Como funciona:

- Basta estar com o formulário aberto e apertar **Ctrl+V** (Cmd+V no Mac).
- O site procura a imagem no clipboard; se o que foi copiado for texto, nada
  acontece — você pode colar texto normalmente nos campos de texto.
- A imagem colada entra no mesmo fluxo do upload normal: é otimizada,
  redimensionada e enviada igual a um arquivo escolhido.
- No comprovante Pix, um **print** colado é aceito direto, inclusive PDF.
- Lista de campos em `CAMPOS_COLA`, dentro de `inicializarColagemImagens()`.

> No celular o "colar imagem" depende do sistema (Android: copiar imagem na
> galeria e colar; iOS tem suporte limitado). O botão de escolher arquivo
> continua funcionando normalmente.

---

## 10. Professores gerenciando apenas o seu núcleo

O login é o mesmo da Área do Responsável. O que muda é o **escopo** do administrador.

No cadastro de administrador existem dois campos:

**Professor vinculado (recomendado)**
Liga o usuário ao cadastro de `teachers`. A regra passa a ser:
> vê apenas os alunos cujo campo `teacher` seja o nome desse professor.

**Núcleos que gerencia (opcional)**
Usado quando não há professor vinculado. Serve para coordenadores que
acompanham um núcleo inteiro, com vários professores.

Regras, em ordem de precedência:

| Situação | O que o usuário vê |
|---|---|
| Administrador principal | todos os alunos e professores |
| Vinculado a um professor | só os alunos dele + o próprio cadastro |
| Sem vínculo, com núcleos marcados | só os alunos daqueles núcleos |
| Sem vínculo e sem núcleo | todos os alunos |

Um professor **nunca vê o cadastro de outro professor** na área de Membros, e
também não consegue editar o registro de outro professor (`teachers` com escopo).

A regra vive no banco (migração `003_admins-escopo-nucleos.sql`):

| Objeto | Regra |
|---|---|
| `admins.teacher_id` | ID do professor em `teachers` |
| `admins.nucleos` | `TEXT[]` para escopo por núcleo |
| `public.admin_pode_gerenciar_aluno(teacher, nucleo)` | Função usada pelo RLS |
| `public.admin_pode_gerenciar_nucleo(nome)` | Escrita em núcleos |

> O filtro também é aplicado na tela (`escopoDoAdminLogado` /
> `alunoNoEscopoDoAdmin`), mas quem protege de verdade é o RLS.

### Como criar um acesso de professor

1. Cadastre o professor primeiro em **Membros** (marcando "é professor")
2. **Configurações → Administradores**
3. E-mail e senha inicial
4. Permissão **Membros e Prof.** (`alunos`)
5. Em **Professor vinculado**, escolha o cadastro dele
6. Envie o acesso pelo botão de WhatsApp

> Se o nome do professor for alterado depois, o vínculo continua válido no
> banco, mas os alunos antigos guardam o nome anterior em `students.teacher`.
> Nesse caso, reatribua os alunos ou mantenha o nome.





As chaves do Supabase em `index.html` são as **públicas** (`publishable`/anon).
A segurança real vem das políticas de RLS. Nunca coloque a chave
`service_role` no repositório — ele é público.
