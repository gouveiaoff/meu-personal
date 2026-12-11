"""Gera o ícone do Meu Personal: "MP" verde-limão em fundo escuro."""
import pathlib
from PIL import Image, ImageDraw, ImageFont

ROOT = pathlib.Path(__file__).resolve().parent.parent
BG = (0x0E, 0x0F, 0x12, 255)
ACCENT = (0xC6, 0xF4, 0x32, 255)
FONT = str(ROOT / "assets/fonts/SpaceGrotesk-Bold.ttf")


def draw_mark(img, scale):
    """Desenha "MP" e uma barra (halter) centralizados; scale = fração do lado ocupada."""
    w, h = img.size
    d = ImageDraw.Draw(img)
    size = int(h * 0.34 * scale / 0.62)
    font = ImageFont.truetype(FONT, size)
    text = "MP"
    box = d.textbbox((0, 0), text, font=font)
    tw, th = box[2] - box[0], box[3] - box[1]
    bar_h = int(size * 0.13)
    gap = int(size * 0.16)
    total = th + gap + bar_h
    x = (w - tw) / 2 - box[0]
    y = (h - total) / 2 - box[1]
    d.text((x, y), text, font=font, fill=ACCENT)
    # halter: barra com dois pesos
    by = (h - total) / 2 + th + gap
    bx0, bx1 = (w - tw) / 2, (w + tw) / 2
    d.rounded_rectangle([bx0 + tw * 0.12, by + bar_h * 0.3, bx1 - tw * 0.12, by + bar_h * 0.7], radius=bar_h, fill=ACCENT)
    pw = tw * 0.1
    for px in (bx0, bx1 - pw):
        d.rounded_rectangle([px, by - bar_h * 0.35, px + pw, by + bar_h * 1.35], radius=bar_h * 0.3, fill=ACCENT)


full = Image.new("RGBA", (1024, 1024), BG)
draw_mark(full, 0.62)
full.save(ROOT / "assets/icon/icon.png")

# Primeiro plano do ícone adaptativo: transparente, marca dentro da zona segura (66%).
fg = Image.new("RGBA", (1024, 1024), (0, 0, 0, 0))
draw_mark(fg, 0.42)
fg.save(ROOT / "assets/icon/icon_foreground.png")
print("ok")
