#!/usr/bin/env python3
"""D-273: a moeda Kcoin (feita por este programa; CC0 do projeto).

- assets/ui/kcoin.png (256 × 256): moeda dourada com borda serrilhada, um
  "K" grosso e uma pipinha no alto, com brilho. Aparece ao lado dos preços,
  do saldo e das recompensas.

Uso: python3 tools/texturas/gerar_kcoin.py
"""
import math
import os
from PIL import Image, ImageDraw, ImageFilter, ImageFont

RAIZ = os.path.join(os.path.dirname(__file__), "..", "..")
FONTE = os.path.join(RAIZ, "game", "assets", "fontes", "LuckiestGuy-Regular.ttf")


def main():
	s = 1024   # desenha grande e reduz (bordas lisas)
	img = Image.new("RGBA", (s, s), (0, 0, 0, 0))
	d = ImageDraw.Draw(img)
	c = s / 2
	# serrilhado da borda
	pts = []
	for k in range(96):
		a = k * math.tau / 96
		r = s * 0.48 if k % 2 == 0 else s * 0.465
		pts.append((c + math.cos(a) * r, c + math.sin(a) * r))
	d.polygon(pts, fill=(150, 90, 10))
	d.ellipse([c - s * 0.455, c - s * 0.455, c + s * 0.455, c + s * 0.455], fill=(232, 160, 20))
	# miolo em degradê (claro em cima)
	miolo = Image.new("RGBA", (s, s), (0, 0, 0, 0))
	dm = ImageDraw.Draw(miolo)
	for k in range(200):
		t = k / 199
		r = s * 0.39 * (1 - t * 0.02)
		cor = (int(255 - 20 * t), int(205 - 60 * t), int(60 - 40 * t))
		y = c - s * 0.39 + t * s * 0.78
		dm.rectangle([0, y, s, y + s * 0.006], fill=cor + (255,))
	masc = Image.new("L", (s, s), 0)
	ImageDraw.Draw(masc).ellipse([c - s * 0.39, c - s * 0.39, c + s * 0.39, c + s * 0.39], fill=255)
	img.paste(miolo, (0, 0), masc)
	d = ImageDraw.Draw(img)
	d.ellipse([c - s * 0.39, c - s * 0.39, c + s * 0.39, c + s * 0.39], outline=(170, 100, 10), width=int(s * 0.018))
	# pipinha no alto
	px, py, pr = c + s * 0.23, c - s * 0.21, s * 0.075
	d.polygon([(px, py - pr), (px + pr * 0.75, py), (px, py + pr * 0.95), (px - pr * 0.75, py)], fill=(230, 40, 60), outline=(120, 20, 20))
	d.line([(px, py + pr * 0.95), (px - s * 0.05, py + s * 0.17)], fill=(120, 20, 20), width=int(s * 0.012))
	# o K
	f = ImageFont.truetype(FONTE, int(s * 0.5))
	l, t, r, b = d.textbbox((0, 0), "K", font=f)
	x = c - (r - l) / 2 - l - s * 0.03
	y = c - (b - t) / 2 - t + s * 0.04
	d.text((x + s * 0.02, y + s * 0.025), "K", font=f, fill=(150, 80, 5))
	d.text((x, y), "K", font=f, fill=(255, 248, 225), stroke_width=int(s * 0.02), stroke_fill=(160, 90, 10))
	# brilho
	br = Image.new("RGBA", (s, s), (0, 0, 0, 0))
	ImageDraw.Draw(br).ellipse([c - s * 0.3, c - s * 0.38, c + s * 0.05, c - s * 0.2], fill=(255, 255, 255, 90))
	img.alpha_composite(br.filter(ImageFilter.GaussianBlur(s * 0.02)))
	img.resize((256, 256), Image.LANCZOS).save(os.path.join(RAIZ, "assets", "ui", "kcoin.png"))
	print("ok")


if __name__ == "__main__":
	main()
