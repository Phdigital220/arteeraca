"""Estima o tamanho final do arquivo depois do recorte 4:3 + otimização do site."""

import io
import os
from pathlib import Path

from PIL import Image

RAIZ = Path(__file__).resolve().parent.parent
ARQUIVO = RAIZ / "teste" / "teste-upload-capoeira.jpg"
TAMANHO_CANVAS = (960, 720)  # nucleo-crop-canvas


def recortar_cover(img: Image.Image, destino_w: int, destino_h: int) -> Image.Image:
    """Reproduz o modo 'cover' do modal de recorte (preenche 4:3 e corta o excesso)."""
    alvo_ratio = destino_w / destino_h
    ratio = img.width / img.height
    if ratio > alvo_ratio:
        nova_w = round(img.height * alvo_ratio)
        esquerda = (img.width - nova_w) // 2
        img = img.crop((esquerda, 0, esquerda + nova_w, img.height))
    else:
        nova_h = round(img.width / alvo_ratio)
        topo = (img.height - nova_h) // 2
        img = img.crop((0, topo, img.width, topo + nova_h))
    return img.resize((destino_w, destino_h), Image.LANCZOS)


def tamanho(img: Image.Image, formato: str, qualidade: float) -> int:
    q = max(1, min(100, round(qualidade * 100)))
    buf = io.BytesIO()
    if formato == "webp":
        img.save(buf, "WEBP", quality=q, method=6)
    else:
        img.save(buf, "JPEG", quality=q, optimize=True, progressive=True)
    return buf.tell()


def main() -> None:
    original = Image.open(ARQUIVO).convert("RGB")
    print(f"Original: {original.width}x{original.height} - {os.path.getsize(ARQUIVO) // 1024} KB\n")

    recorte = recortar_cover(original, *TAMANHO_CANVAS)
    print(f"Recorte 4:3 (canvas do site): {recorte.width}x{recorte.height}")
    print(f"  JPEG q0.86 (export do recorte): {tamanho(recorte, 'jpeg', 0.86) // 1024} KB\n")

    print("Envio ao Storage (preset nucleos: 1000x1000, q0.78, limite 260 KB):")
    print(f"  WebP q0.78 : {tamanho(recorte, 'webp', 0.78) // 1024} KB")
    print(f"  JPEG q0.78 : {tamanho(recorte, 'jpeg', 0.78) // 1024} KB")


if __name__ == "__main__":
    main()
