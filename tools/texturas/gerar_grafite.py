#!/usr/bin/env python3
"""D-271: os grafites das paredes e o mural das arquibancadas (feitos por
este programa; CC0 do projeto, com a logo PIPA BRASIL do próprio jogo).

- assets/grafite/grafites.png (2048 × 2048): 12 peças de grafite com fundo
  transparente (2 colunas × 6 linhas de 1024 × 341, proporção 3 : 1), letras
  "bolha" com contorno, sombra em 3D, degradê, brilho, escorridos e
  estrelinhas. Vão nas paredes sem janela das casas (o Morro tem mais).
- assets/grafite/mural.png (2048 × 1024): dois painéis pintados de 4 : 1
  (em cima o dia com a logo e pipas; embaixo o pôr do sol com o Pão de
  Açúcar), para as costas das arquibancadas do Campo.

Uso: python3 tools/texturas/gerar_grafite.py
"""
import math
import os
import random
import sys
from PIL import Image, ImageChops, ImageDraw, ImageFilter, ImageFont

sys.path.insert(0, os.path.dirname(__file__))
import gerar_loja as gl  # noqa: E402  (respingo, estrela, pipinha)

RAIZ = os.path.join(os.path.dirname(__file__), "..", "..")
SAIDA = os.path.join(RAIZ, "assets", "grafite")
FONTE = gl.FONTE
LOGO = gl.LOGO

PALAVRAS = ["PIPA", "LAJE", "VOA!", "CRIA", "RELÔ", "PAZ", "MORRO", "APARA", "BRASIL", "SOLTA", "VENTO", "RABIOLA"]
VIVAS = [(255, 214, 0), (255, 46, 136), (0, 200, 255), (60, 220, 90), (255, 120, 20), (160, 80, 255), (255, 70, 60), (0, 230, 190)]
ESCURAS = [(20, 12, 40), (10, 10, 14), (40, 10, 60), (8, 30, 60)]


def _gradiente(w, h, c1, c2, c3=None):
	g = Image.new("RGBA", (w, h))
	d = ImageDraw.Draw(g)
	for y in range(h):
		t = y / max(1, h - 1)
		if c3 is not None and 0.46 < t < 0.56:
			c = c3   # a faixa do meio ("split")
		else:
			c = tuple(int(c1[i] * (1 - t) + c2[i] * t) for i in range(3))
		d.line([(0, y), (w, y)], fill=c + (255,))
	return g


def _bolha(d, rng, caixa, cor, contorno):
	"""Fundo de nuvem atrás das letras (várias elipses juntas)."""
	x0, y0, x1, y1 = caixa
	elipses = []
	n = rng.randint(7, 11)
	for k in range(n):
		cx = x0 + (x1 - x0) * (k + 0.5) / n + rng.uniform(-20, 20)
		cy = (y0 + y1) / 2 + rng.uniform(-(y1 - y0) * 0.15, (y1 - y0) * 0.15)
		rx = (x1 - x0) / n * rng.uniform(0.9, 1.4)
		ry = (y1 - y0) * rng.uniform(0.42, 0.62)
		elipses.append((cx - rx, cy - ry, cx + rx, cy + ry))
	for e in elipses:
		d.ellipse([e[0] - 10, e[1] - 10, e[2] + 10, e[3] + 10], fill=contorno + (255,))
	for e in elipses:
		d.ellipse(e, fill=cor + (255,))


def peca(txt, rng, w=1024, h=341):
	img = Image.new("RGBA", (w, h), (0, 0, 0, 0))
	c1, c2 = rng.sample(VIVAS, 2)
	c2 = c1
	c1 = tuple(min(255, int(v + (255 - v) * 0.55)) for v in c1)   # degradê do claro para a cor (sem passar pelo barro)
	c3 = rng.choice(VIVAS) if rng.random() < 0.4 else None
	contorno = rng.choice(ESCURAS)
	tam = 230
	f = ImageFont.truetype(FONTE, tam)
	dd = ImageDraw.Draw(img)
	l, t, r, b = dd.textbbox((0, 0), txt, font=f, stroke_width=18)
	while (r - l > w * 0.8 or b - t > h * 0.66) and tam > 40:
		tam -= 8
		f = ImageFont.truetype(FONTE, tam)
		l, t, r, b = dd.textbbox((0, 0), txt, font=f, stroke_width=18)
	x = (w - (r - l)) / 2 - l
	y = (h - (b - t)) / 2 - t - h * 0.04
	# camadas do tamanho da peça
	if rng.random() < 0.6:
		fundo = Image.new("RGBA", (w, h), (0, 0, 0, 0))
		cor_b = rng.choice([c for c in VIVAS if c not in (c1, c2)])
		_bolha(ImageDraw.Draw(fundo), rng, (x + l - 30, y + t - 10, x + r + 30, y + b + 14), cor_b, contorno)
		img.alpha_composite(fundo)
	mascara = Image.new("L", (w, h), 0)
	ImageDraw.Draw(mascara).text((x, y), txt, font=f, fill=255)
	traco = int(tam * 0.075)
	# sombra 3D (puxada para baixo e para o lado)
	prof = int(tam * 0.11)
	sombra = Image.new("L", (w, h), 0)
	ds = ImageDraw.Draw(sombra)
	for k in range(prof):
		ds.text((x + k * 0.8, y + k), txt, font=f, fill=255, stroke_width=traco, stroke_fill=255)
	cor_s = tuple(int(v * 0.35) for v in rng.choice(VIVAS))
	img.paste(Image.new("RGBA", (w, h), cor_s + (255,)), (0, 0), sombra)
	# contorno
	cont = Image.new("L", (w, h), 0)
	ImageDraw.Draw(cont).text((x, y), txt, font=f, fill=255, stroke_width=traco, stroke_fill=255)
	img.paste(Image.new("RGBA", (w, h), contorno + (255,)), (0, 0), cont)
	# escorridos da tinta (do pé das letras)
	esc = Image.new("L", (w, h), 0)
	de = ImageDraw.Draw(esc)
	colunas = [i for i in range(w) if mascara.getpixel((i, min(h - 1, int(y + b - 6)))) > 0]
	for _ in range(rng.randint(3, 7)):
		if not colunas:
			break
		cx = rng.choice(colunas)
		lg = rng.uniform(4, 9)
		comp = rng.uniform(20, h * 0.22)
		y0 = y + b - 14
		de.rectangle([cx - lg / 2, y0, cx + lg / 2, y0 + comp], fill=255)
		de.ellipse([cx - lg, y0 + comp - lg, cx + lg, y0 + comp + lg], fill=255)
	esc_cont = esc.filter(ImageFilter.MaxFilter(7))
	img.paste(Image.new("RGBA", (w, h), contorno + (255,)), (0, 0), esc_cont)
	# o recheio em degradê (letras e escorridos)
	recheio = ImageChops.lighter(mascara, esc)
	img.paste(_gradiente(w, h, c1, c2, c3), (0, 0), recheio)
	# brilho: riscos brancos no alto das letras (só dentro delas)
	brilho = Image.new("L", (w, h), 0)
	db = ImageDraw.Draw(brilho)
	for _ in range(rng.randint(10, 18)):
		bx = rng.uniform(x + l, x + r)
		by = rng.uniform(y + t + 8, y + t + (b - t) * 0.35)
		db.ellipse([bx - 4, by - 4, bx + rng.uniform(10, 26), by + 5], fill=255)
	brilho = ImageChops.multiply(brilho, mascara.filter(ImageFilter.MinFilter(9)))
	img.paste(Image.new("RGBA", (w, h), (255, 255, 255, 255)), (0, 0), brilho)
	# estrelinhas e pingos em volta
	d = ImageDraw.Draw(img)
	for _ in range(rng.randint(2, 5)):
		sx = rng.choice([rng.uniform(20, x + l), rng.uniform(x + r, w - 20)])
		sy = rng.uniform(20, h - 20)
		rr = rng.uniform(10, 24)
		d.polygon([(sx, sy - rr), (sx + rr * 0.22, sy - rr * 0.22), (sx + rr, sy), (sx + rr * 0.22, sy + rr * 0.22),
			(sx, sy + rr), (sx - rr * 0.22, sy + rr * 0.22), (sx - rr, sy), (sx - rr * 0.22, sy - rr * 0.22)], fill=(255, 255, 255, 255))
	for _ in range(rng.randint(3, 8)):
		px, py = rng.uniform(10, w - 10), rng.uniform(10, h - 10)
		rr = rng.uniform(2, 6)
		d.ellipse([px - rr, py - rr, px + rr, py + rr], fill=rng.choice(VIVAS) + (255,))
	# tinta gasta no reboco: furinhos transparentes
	a = img.getchannel("A")
	da = ImageDraw.Draw(a)
	for _ in range(int(w * h * 0.004)):
		px, py = rng.randrange(w), rng.randrange(h)
		da.point((px, py), fill=0)
	img.putalpha(a)
	return img


def _ceu(w, h, cima, baixo):
	return _gradiente(w, h, cima, baixo)


def _morros(d, w, h, base, cor, rng, alto):
	pts = [(0, h)]
	x = 0
	while x <= w:
		pts.append((x, base - alto * (0.5 + 0.5 * math.sin(x * 0.006 + rng.random())) * rng.uniform(0.7, 1.0)))
		x += 40
	pts.append((w, h))
	d.polygon(pts, fill=cor)


def _casinhas(d, w, y0, rng):
	x = 0
	while x < w:
		lw = rng.randint(50, 110)
		lh = rng.randint(40, 110)
		cor = rng.choice([(240, 120, 80), (250, 210, 90), (120, 190, 230), (230, 230, 220), (180, 110, 200), (90, 200, 140)])
		d.rectangle([x, y0 - lh, x + lw, y0], fill=cor)
		for jx in range(x + 10, x + lw - 16, 26):
			for jy in range(y0 - lh + 12, y0 - 18, 30):
				d.rectangle([jx, jy, jx + 12, jy + 14], fill=(40, 50, 70))
		if rng.random() < 0.5:
			d.ellipse([x + lw - 30, y0 - lh - 18, x + lw - 6, y0 - lh + 2], fill=(30, 110, 220))
		x += lw + rng.randint(0, 6)


def painel_dia(rng):
	w, h = 2048, 512
	img = _ceu(w, h, (40, 120, 235), (150, 215, 255)).convert("RGBA")
	d = ImageDraw.Draw(img)
	# sol com raios
	sx, sy = 1910, 100
	for k in range(16):
		a = k * math.tau / 16
		d.polygon([(sx, sy), (sx + math.cos(a - 0.08) * 170, sy + math.sin(a - 0.08) * 170),
			(sx + math.cos(a + 0.08) * 170, sy + math.sin(a + 0.08) * 170)], fill=(255, 235, 120))
	d.ellipse([sx - 70, sy - 70, sx + 70, sy + 70], fill=(255, 210, 40), outline=(255, 150, 20), width=8)
	# nuvens
	for _ in range(7):
		cx, cy = rng.uniform(0, w), rng.uniform(40, 220)
		for k in range(5):
			r = rng.uniform(26, 50)
			d.ellipse([cx + k * 34 - r, cy - r + rng.uniform(-10, 10), cx + k * 34 + r, cy + r], fill=(255, 255, 255))
	_morros(d, w, h, 400, (40, 150, 80), rng, 90)
	_casinhas(d, w, 512, rng)
	# pipas no céu com rabiola
	for _ in range(12):
		gl.pipinha(d, rng.uniform(60, w - 60), rng.uniform(50, 300), rng.uniform(26, 52), rng.choice(VIVAS), rng.uniform(-0.5, 0.5),
			True, rng.choice(VIVAS))
	# a logo grande e o slogan
	logo = Image.open(LOGO).convert("RGBA")
	lh = 330
	logo = logo.resize((int(logo.width * lh / logo.height), lh), Image.LANCZOS)
	img.alpha_composite(logo, (130, 40))
	gl.texto_grafite(img, "SOLTE, COMBATA, APARE!", 1290, 330, 110, (255, 214, 0), (20, 10, 40))
	return img


def painel_tarde(rng):
	w, h = 2048, 512
	img = _ceu(w, h, (90, 40, 150), (255, 140, 60)).convert("RGBA")
	d = ImageDraw.Draw(img)
	d.ellipse([1300, 230, 1520, 450], fill=(255, 210, 90))
	# mar
	d.rectangle([0, 380, w, h], fill=(30, 70, 140))
	for k in range(14):
		y = 392 + k * 9
		d.line([(rng.uniform(0, 400), y), (rng.uniform(1200, w), y)], fill=(255, 170, 110), width=2)
	# Pão de Açúcar e o morro do lado
	d.polygon([(1500, 380), (1620, 150), (1700, 140), (1790, 380)], fill=(50, 30, 70))
	d.polygon([(1760, 380), (1860, 260), (1960, 380)], fill=(60, 35, 80))
	d.polygon([(0, 380), (0, 250), (160, 200), (360, 300), (520, 380)], fill=(45, 30, 70))
	for _ in range(14):
		gl.pipinha(d, rng.uniform(60, w - 60), rng.uniform(40, 300), rng.uniform(24, 48), rng.choice(VIVAS), rng.uniform(-0.5, 0.5),
			True, rng.choice(VIVAS))
	gl.texto_grafite(img, "VIVA ESSA EMOÇÃO!", 820, 170, 150, (255, 46, 136), (255, 255, 255), (40, 10, 50))
	gl.texto_grafite(img, "PIPA BRASIL", 820, 330, 120, (0, 220, 255), (20, 10, 40))
	return img


def main():
	os.makedirs(SAIDA, exist_ok=True)
	rng = random.Random(271)
	atlas = Image.new("RGBA", (2048, 2048), (0, 0, 0, 0))
	for i, txt in enumerate(PALAVRAS):
		atlas.alpha_composite(peca(txt, rng), ((i % 2) * 1024, (i // 2) * 341))
	atlas.save(os.path.join(SAIDA, "grafites.png"))
	mural = Image.new("RGBA", (2048, 1024))
	mural.alpha_composite(painel_dia(rng), (0, 0))
	mural.alpha_composite(painel_tarde(rng), (0, 512))
	mural.convert("RGB").save(os.path.join(SAIDA, "mural.png"))
	print("ok")


if __name__ == "__main__":
	main()
