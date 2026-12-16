#!/usr/bin/env python3
"""D-269: as imagens da Loja de Pipa (feitas por este programa; CC0 do
projeto, com a logo PIPA BRASIL e as estampas do próprio jogo).

- assets/loja/loja_fachada.png (2048 × 512): à esquerda a fachada (8 × 4 m:
  grafite colorido, "LOJA DE PIPA" no alto e a logo grande ao lado da porta);
  à direita a parede do lado (6,5 × 4 m: pipa grande com rabiola e o slogan).
- assets/loja/loja_pipas.png (1024 × 1024): 16 estampas das pipas do jogo
  (4 × 4), para as pipas penduradas nas paredes da loja.

Uso: python3 tools/texturas/gerar_loja.py
"""
import math
import os
import random
from PIL import Image, ImageDraw, ImageFilter, ImageFont

RAIZ = os.path.join(os.path.dirname(__file__), "..", "..")
SAIDA = os.path.join(RAIZ, "assets", "loja")
FONTE = os.path.join(RAIZ, "game", "assets", "fontes", "LuckiestGuy-Regular.ttf")
FONTE2 = os.path.join(RAIZ, "game", "assets", "fontes", "Anton-Regular.ttf")
LOGO = os.path.join(RAIZ, "game", "ui", "logo_pipa_brasil.png")

CORES = [(255, 214, 0), (255, 46, 136), (0, 200, 255), (60, 220, 90), (255, 120, 20), (150, 70, 255), (255, 255, 255)]
PIPAS = ["aguia_real", "leao_coroado", "caveira_grafite", "bandeira_do_brasil", "dragao_de_fogo", "borboleta_azul",
	"carpa_dourada", "fenix_de_fogo", "coroa_neon", "lobo_eletrico", "estrela_prisma", "hibisco", "galaxia_espiral",
	"cristo_no_por_do_sol", "bola_do_brasil", "coruja_azul"]


def respingo(d, rng, cx, cy, r, cor):
	d.ellipse([cx - r, cy - r, cx + r, cy + r], fill=cor)
	for _ in range(rng.randint(6, 14)):
		a = rng.random() * math.tau
		dd = r * rng.uniform(1.0, 2.2)
		rr = r * rng.uniform(0.06, 0.25)
		x, y = cx + math.cos(a) * dd, cy + math.sin(a) * dd
		d.ellipse([x - rr, y - rr, x + rr, y + rr], fill=cor)
	# escorridos
	for _ in range(rng.randint(1, 4)):
		x = cx + rng.uniform(-r * 0.8, r * 0.8)
		w = rng.uniform(3, 7)
		h = rng.uniform(r * 0.6, r * 2.5)
		d.rectangle([x - w / 2, cy, x + w / 2, cy + h], fill=cor)
		d.ellipse([x - w, cy + h - w, x + w, cy + h + w], fill=cor)


def estrela(d, cx, cy, r, cor):
	pts = []
	for k in range(10):
		a = -math.pi / 2 + k * math.pi / 5
		rr = r if k % 2 == 0 else r * 0.42
		pts.append((cx + math.cos(a) * rr, cy + math.sin(a) * rr))
	d.polygon(pts, fill=cor)


def pipinha(d, cx, cy, s, cor, giro=0.0, rabiola=True, cor2=(255, 255, 255)):
	pts = [(0, -s), (s * 0.75, -s * 0.15), (0, s * 0.9), (-s * 0.75, -s * 0.15)]
	c, sn = math.cos(giro), math.sin(giro)
	pp = [(cx + x * c - y * sn, cy + x * sn + y * c) for x, y in pts]
	d.polygon(pp, fill=cor, outline=(20, 20, 30))
	d.line([pp[0], pp[2]], fill=(30, 20, 10), width=max(2, int(s * 0.05)))
	d.line([pp[1], pp[3]], fill=(30, 20, 10), width=max(2, int(s * 0.05)))
	if rabiola:
		x, y = pp[2]
		for k in range(9):
			nx = x + math.sin(k * 0.9 + giro * 3) * s * 0.25
			ny = y + s * 0.32
			d.line([(x, y), (nx, ny)], fill=cor2 if k % 2 else cor, width=max(3, int(s * 0.08)))
			x, y = nx, ny


def texto_grafite(img, txt, cx, cy, tam, cor, contorno=(15, 10, 30), sombra=(0, 0, 0)):
	f = ImageFont.truetype(FONTE, tam)
	d = ImageDraw.Draw(img)
	l, t, r, b = d.textbbox((0, 0), txt, font=f)
	x, y = cx - (r - l) / 2, cy - (b - t) / 2 - t
	camada = Image.new("RGBA", img.size, (0, 0, 0, 0))
	dc = ImageDraw.Draw(camada)
	dc.text((x + tam * 0.08, y + tam * 0.1), txt, font=f, fill=sombra + (170,), stroke_width=int(tam * 0.09), stroke_fill=sombra + (170,))
	dc.text((x, y), txt, font=f, fill=cor, stroke_width=int(tam * 0.09), stroke_fill=contorno)
	# brilho branco no alto das letras
	img.alpha_composite(camada)


def fundo_grafite(w, h, rng, base1, base2):
	img = Image.new("RGBA", (w, h))
	d = ImageDraw.Draw(img)
	for y in range(h):
		t = y / h
		c = tuple(int(base1[i] * (1 - t) + base2[i] * t) for i in range(3))
		d.line([(0, y), (w, y)], fill=c + (255,))
	# nuvens de spray (borradas)
	nuvem = Image.new("RGBA", (w, h), (0, 0, 0, 0))
	dn = ImageDraw.Draw(nuvem)
	for _ in range(16):
		cor = rng.choice(CORES)
		r = rng.uniform(h * 0.15, h * 0.4)
		x, y = rng.uniform(0, w), rng.uniform(0, h)
		dn.ellipse([x - r, y - r, x + r, y + r], fill=cor + (90,))
	nuvem = nuvem.filter(ImageFilter.GaussianBlur(h * 0.08))
	img.alpha_composite(nuvem)
	d = ImageDraw.Draw(img)
	for _ in range(26):
		respingo(d, rng, rng.uniform(0, w), rng.uniform(0, h), rng.uniform(h * 0.02, h * 0.07), rng.choice(CORES) + (255,))
	for _ in range(18):
		estrela(d, rng.uniform(0, w), rng.uniform(0, h), rng.uniform(h * 0.015, h * 0.04), rng.choice(CORES) + (255,))
	# riscos de spray
	for _ in range(10):
		x, y = rng.uniform(0, w), rng.uniform(0, h)
		pts = [(x + k * 12, y + math.sin(k * 0.7) * 14) for k in range(rng.randint(8, 20))]
		d.line(pts, fill=rng.choice(CORES) + (255,), width=rng.randint(5, 9))
	return img


def fachada(rng):
	w, h = 1024, 512
	img = fundo_grafite(w, h, rng, (18, 170, 190), (90, 40, 170))
	d = ImageDraw.Draw(img)
	# faixa do letreiro (o alto: y de 2,7 a 4 m = 0 a 166 px)
	# letreiro amarelo com letra roxa de contorno branco: lê de longe
	faixa = Image.new("RGBA", (w, 150), (255, 210, 20, 255))
	img.alpha_composite(faixa, (0, 6))
	for k in range(0, w, 64):
		d.polygon([(k, 156), (k + 32, 156), (k + 16, 170)], fill=CORES[(k // 64) % len(CORES)] + (255,))
	texto_grafite(img, "LOJA DE PIPA", w * 0.5, 82, 108, (70, 20, 140), contorno=(255, 255, 255), sombra=(120, 40, 0))
	# logo grande no painel da direita (x de 0 a 4 m = 512 a 1024 px; y de 0,9 a 2,7 m)
	logo = Image.open(LOGO).convert("RGBA")
	lw = 470
	logo = logo.resize((lw, int(logo.height * lw / logo.width)), Image.LANCZOS)
	sombra = Image.new("RGBA", logo.size, (0, 0, 0, 0))
	sombra.putalpha(logo.getchannel("A").point(lambda a: int(a * 0.55)))
	img.alpha_composite(sombra, (532 + 10, 200 + 12))
	img.alpha_composite(logo, (532, 196))
	# painel da esquerda (x de -4 a -2,6 m: 0 a 179 px): pipa com rabiola
	pipinha(d, 90, 270, 62, (255, 46, 136), 0.2, True, (255, 214, 0))
	estrela(d, 140, 200, 18, (255, 255, 255))
	return img


def lateral(rng):
	w, h = 1024, 512
	img = fundo_grafite(w, h, rng, (255, 150, 30), (230, 40, 120))
	d = ImageDraw.Draw(img)
	# pipa grande com rabiola
	pipinha(d, 300, 230, 150, (0, 170, 255), -0.25, True, (255, 214, 0))
	pipinha(d, 760, 140, 70, (60, 220, 90), 0.35, True, (255, 255, 255))
	pipinha(d, 860, 330, 48, (255, 214, 0), -0.4, False)
	texto_grafite(img, "SOLTE, COMBATA,", w * 0.66, 250, 62, (255, 255, 255))
	texto_grafite(img, "APARE!", w * 0.66, 330, 84, (255, 214, 0))
	return img


def atlas_pipas():
	img = Image.new("RGB", (1024, 1024))
	for i, n in enumerate(PIPAS):
		p = os.path.join(RAIZ, "assets", "pipas", n + ".png")
		e = Image.open(p).convert("RGB").resize((256, 256), Image.LANCZOS)
		img.paste(e, ((i % 4) * 256, (i // 4) * 256))
	return img


def main():
	os.makedirs(SAIDA, exist_ok=True)
	rng = random.Random(269)
	fach = Image.new("RGBA", (2048, 512))
	fach.alpha_composite(fachada(rng), (0, 0))
	fach.alpha_composite(lateral(rng), (1024, 0))
	fach.convert("RGB").save(os.path.join(SAIDA, "loja_fachada.png"))
	atlas_pipas().save(os.path.join(SAIDA, "loja_pipas.png"))
	# D-270: o letreiro (o mesmo pedaço da fachada) e a luz dele à noite: só as
	# letras acendem (rosa-neon com o miolo branco e um brilho em volta)
	fach.crop((0, 6, 1024, 156)).convert("RGB").save(os.path.join(SAIDA, "loja_letreiro.png"))
	neon = Image.new("RGBA", (1024, 150), (0, 0, 0, 255))
	f = ImageFont.truetype(FONTE, 108)
	d = ImageDraw.Draw(neon)
	l, t, r, b = d.textbbox((0, 0), "LOJA DE PIPA", font=f)
	x, y = 512 - (r - l) / 2, 76 - (b - t) / 2 - t
	brilho = Image.new("RGBA", (1024, 150), (0, 0, 0, 0))
	ImageDraw.Draw(brilho).text((x, y), "LOJA DE PIPA", font=f, fill=(255, 40, 200, 255), stroke_width=12, stroke_fill=(255, 40, 200, 255))
	brilho = brilho.filter(ImageFilter.GaussianBlur(10))
	neon.alpha_composite(brilho)
	d = ImageDraw.Draw(neon)
	d.text((x, y), "LOJA DE PIPA", font=f, fill=(255, 120, 230), stroke_width=9, stroke_fill=(255, 255, 255))
	neon.convert("RGB").save(os.path.join(SAIDA, "loja_letreiro_neon.png"))
	print("ok")


if __name__ == "__main__":
	main()
