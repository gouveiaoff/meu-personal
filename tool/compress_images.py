"""Converte as fotos dos exercícios para WebP leve e atualiza o catálogo.

Uso: python3 tool/compress_images.py   (precisa de Pillow)
"""
import glob, io, json, os
from PIL import Image

ROOT = os.path.join(os.path.dirname(__file__), '..')
IMG = os.path.join(ROOT, 'assets/exercises/img')
CATALOG = os.path.join(ROOT, 'assets/exercises/catalog.json')
MAX_BYTES = 58 * 1024
MAX_WIDTH = 850

for src in sorted(glob.glob(os.path.join(IMG, '*/*.jpg'))):
    im = Image.open(src).convert('RGB')
    if im.width > MAX_WIDTH:
        im = im.resize((MAX_WIDTH, round(MAX_WIDTH * im.height / im.width)), Image.LANCZOS)
    for q in (72, 66, 60, 54, 48):
        buf = io.BytesIO()
        im.save(buf, 'WEBP', quality=q, method=6)
        if buf.tell() <= MAX_BYTES:
            break
    with open(src[:-4] + '.webp', 'wb') as f:
        f.write(buf.getvalue())
    os.remove(src)

with open(CATALOG, encoding='utf-8') as f:
    text = f.read()
with open(CATALOG, 'w', encoding='utf-8') as f:
    f.write(text.replace('.jpg"', '.webp"'))
