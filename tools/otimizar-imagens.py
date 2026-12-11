"""Otimiza as imagens do site mantendo os mesmos nomes de arquivo.

Uso:
    python tools/otimizar-imagens.py

As imagens originais continuam recuperáveis pelo histórico do Git.
"""

from pathlib import Path

from PIL import Image

RAIZ = Path(__file__).resolve().parent.parent
PASTA = RAIZ / "images"

# Largura máxima por tipo de imagem (o suficiente para telas 2x nos cards)
LARGURAS = {
    "produto-": 900,
    "roda-hero": 1280,
    "mestre-emilio": 900,
    "evento_33": 800,
}

QUALIDADE = 82


def largura_maxima(nome: str) -> int:
    for prefixo, largura in LARGURAS.items():
        if nome.startswith(prefixo):
            return largura
    return 1200


def otimizar(caminho: Path) -> tuple[int, int]:
    antes = caminho.stat().st_size
    with Image.open(caminho) as img:
        img = img.convert("RGB")
        limite = largura_maxima(caminho.stem)
        if img.width > limite:
            altura = round(img.height * limite / img.width)
            img = img.resize((limite, altura), Image.LANCZOS)
        img.save(
            caminho,
            format="JPEG",
            quality=QUALIDADE,
            optimize=True,
            progressive=True,
            subsampling=2,
        )
    return antes, caminho.stat().st_size


def main() -> None:
    total_antes = total_depois = 0
    for caminho in sorted(PASTA.iterdir()):
        if caminho.suffix.lower() not in {".jpg", ".jpeg"}:
            continue
        if caminho.name.lower() == "logo.jpg":
            continue
        antes, depois = otimizar(caminho)
        total_antes += antes
        total_depois += depois
        print(f"{caminho.name:<24} {antes // 1024:>5} KB -> {depois // 1024:>4} KB")
    if total_antes:
        reducao = 100 * (1 - total_depois / total_antes)
        print(
            f"\nTotal: {total_antes // 1024} KB -> {total_depois // 1024} KB "
            f"({reducao:.0f}% menor)"
        )


if __name__ == "__main__":
    main()
