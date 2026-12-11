"""Verificação rápida do site antes de publicar.

Uso:
    python tools/verificar-site.py

Checa: arquivos referenciados que não existem, CDN do Tailwind ainda
presente, <img> sem alt e utilitários Tailwind usados no HTML que não
foram gerados no styles.css.
"""

import re
import sys
from pathlib import Path

RAIZ = Path(__file__).resolve().parent.parent
HTMLS = [RAIZ / "index.html", RAIZ / "404.html"]

# Prefixos que indicam utilitários do Tailwind (para não confundir com
# classes que existem só como gancho de JavaScript, ex.: "add-cart-btn").
PREFIXOS_TAILWIND = (
    "bg-", "text-", "border-", "rounded", "shadow", "font-", "p-", "px-",
    "py-", "pt-", "pb-", "pl-", "pr-", "m-", "mx-", "my-", "mt-", "mb-",
    "ml-", "mr-", "w-", "h-", "min-", "max-", "gap-", "space-", "flex",
    "grid", "items-", "justify-", "inline", "block", "hidden", "relative",
    "absolute", "sticky", "fixed", "top-", "left-", "right-", "bottom-",
    "z-", "overflow-", "opacity-", "transition", "duration-", "hover:",
    "focus:", "sm:", "md:", "lg:", "xl:", "truncate", "object-", "leading-",
    "tracking-", "divide-", "col-", "row-", "order-", "aspect-", "sr-only",
    "uppercase", "italic", "underline", "pointer-", "cursor-", "disabled:",
)

falhas: list[str] = []
avisos: list[str] = []


def eh_dinamico(ref: str) -> bool:
    return (
        "${" in ref
        or ref.startswith(("/", "#", "data:", "mailto:", "tel:", "http:", "https:", "//"))
    )


def checar_arquivos_locais(nome: Path, texto: str) -> None:
    for ref in re.findall(r'(?:src|href)="([^"]+)"', texto):
        if eh_dinamico(ref) or not ref.strip():
            continue
        alvo = RAIZ / ref.split("?")[0]
        if not alvo.exists():
            falhas.append(f"{nome.name}: arquivo referenciado não existe -> {ref}")


def classes_tailwind(texto: str) -> set[str]:
    usadas: set[str] = set()
    for bloco in re.findall(r'class="([^"]*)"', texto):
        if "${" in bloco:
            continue
        for cls in bloco.split():
            if cls.startswith(PREFIXOS_TAILWIND):
                usadas.add(cls)
    return usadas


def checar_classes(nome: Path, texto: str, css: str) -> None:
    # Normaliza os escapes do Tailwind: "\2c " vira "," e as barras são removidas
    css_normalizado = css.replace("\\2c ", ",").replace("\\", "")
    faltando = []
    for cls in sorted(classes_tailwind(texto)):
        if f".{cls}" in css_normalizado:
            continue
        # Classes usadas como seletor no JavaScript são ganchos de comportamento,
        # não utilitários visuais (ex.: querySelector('.order-tab-btn')).
        if re.search(r"['\"\.]" + re.escape(cls) + r"['\"]", texto):
            continue
        faltando.append(cls)
    if faltando:
        avisos.append(
            f"{nome.name}: {len(faltando)} classe(s) sem utilitário gerado -> {', '.join(faltando[:10])}"
        )


def main() -> int:
    css_path = RAIZ / "styles.css"
    if not css_path.exists():
        falhas.append(
            "styles.css não existe — rode: npx tailwindcss -i ./src/tailwind.css -o ./styles.css --minify"
        )
        css = ""
    else:
        css = css_path.read_text(encoding="utf-8")

    for html in HTMLS:
        if not html.exists():
            avisos.append(f"{html.name} não encontrado")
            continue
        texto = html.read_text(encoding="utf-8")
        checar_arquivos_locais(html, texto)
        checar_classes(html, texto, css)
        if "cdn.tailwindcss.com" in texto:
            falhas.append(f"{html.name}: ainda carrega o Tailwind via CDN")
        semalt = len(re.findall(r"<img(?![^>]*\balt=)[^>]*>", texto))
        if semalt:
            falhas.append(f"{html.name}: {semalt} <img> sem atributo alt")

    imgs = list((RAIZ / "images").iterdir())
    total_kb = round(sum(f.stat().st_size for f in imgs) / 1024)
    print(f"Imagens: {len(imgs)} arquivos, {total_kb} KB")
    print(f"index.html: {round((RAIZ / 'index.html').stat().st_size / 1024)} KB")
    if css_path.exists():
        print(f"styles.css: {round(css_path.stat().st_size / 1024)} KB")

    for aviso in avisos:
        print(f"[aviso] {aviso}")
    for falha in falhas:
        print(f"[FALHA] {falha}")

    if falhas:
        print(f"\n{len(falhas)} problema(s) encontrado(s).")
        return 1
    print("\nTudo certo. Pode publicar.")
    return 0


if __name__ == "__main__":
    sys.exit(main())
