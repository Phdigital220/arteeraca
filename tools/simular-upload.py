"""Simula a compressão que o site faz no upload, usando os mesmos presets."""

import io
import os
from pathlib import Path

from PIL import Image

RAIZ = Path(__file__).resolve().parent.parent
ARQUIVO = RAIZ / "teste" / "teste-upload-capoeira.jpg"

PRESETS = {
    "produtos (loja)": (900, 900, 0.80, 200),
    "nucleos": (1000, 1000, 0.78, 260),
    "eventos": (1000, 1000, 0.80, 300),
    "membros (teachers)": (600, 600, 0.82, 150),
    "patrocinadores": (600, 600, 0.85, 150),
}


def comprimir(src: Image.Image, max_w: int, max_h: int, qualidade: float, limite_kb: int):
    img = src.copy()
    escala = min(1.0, max_w / img.width, max_h / img.height)
    w = max(1, round(img.width * escala))
    h = max(1, round(img.height * escala))
    img = img.resize((w, h), Image.LANCZOS)

    q = qualidade
    while True:
        buf = io.BytesIO()
        img.save(buf, "WEBP", quality=q, method=6)
        kb = buf.tell() / 1024
        if kb <= limite_kb or q <= 0.52:
            return w, h, q, kb
        q = max(0.50, round(q - 0.1, 2))


def main() -> None:
    original_kb = os.path.getsize(ARQUIVO) / 1024
    src = Image.open(ARQUIVO).convert("RGB")
    print(f"Original: {src.width}x{src.height} - {original_kb:.0f} KB\n")
    print(f"{'destino':<20} {'dimensões':<14} {'qualidade':<10} {'resultado':<12} {'redução':<8} {'limite'}")
    print("-" * 78)
    for nome, (mw, mh, q, limite) in PRESETS.items():
        w, h, qf, kb = comprimir(src, mw, mh, q, limite)
        reducao = 100 * (1 - kb / original_kb)
        print(
            f"{nome:<20} {f'{w}x{h}':<14} {qf:<10.2f} {f'{kb:.0f} KB':<12} "
            f"{reducao:>5.0f}%  {limite} KB"
        )


if __name__ == "__main__":
    main()
