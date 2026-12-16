#!/usr/bin/env python3
"""D-272: os letreiros das lojinhas de bairro (feitos por este programa; CC0
do projeto).

- assets/lojinhas/letreiros.png (1024 × 1024): 6 letreiros de 1024 × 160
  (proporção 6,4 : 1, a faixa de 6,5 × 1 m em cima da porta), um por linha:
  bar, padaria, borracharia, açaí, bar do morro e mercadinho. À noite o
  letreiro inteiro acende (caixa de luz).

Uso: python3 tools/texturas/gerar_lojinhas.py
"""
import math
import os
from PIL import Image, ImageDraw, ImageFont

RAIZ = os.path.join(os.path.dirname(__file__), "..", "..")
SAIDA = os.path.join(RAIZ, "assets", "lojinhas")
FONTE = os.path.join(RAIZ, "game", "assets", "fontes", "LuckiestGuy-Regular.ttf")
FONTE2 = os.path.join(RAIZ, "game", "assets", "fontes", "Anton-Regular.ttf")

W, H = 1024, 160

# [texto grande, texto pequeno, fundo, borda, letra, contorno da letra, ícone]
LETREIROS = [
	["BAR DO ZÉ", "PETISCOS • SINUCA • REFRI", (20, 120, 60), (250, 210, 30), (255, 240, 60), (10, 50, 20), "garrafa"],
	["PADARIA PÃO QUENTE", "PÃO FRANCÊS TODA HORA", (250, 235, 200), (150, 80, 30), (150, 70, 20), (255, 255, 255), "pao"],
	["BORRACHARIA 24H", "CONSERTO • CÂMARA • BALANCEAMENTO", (250, 205, 0), (20, 20, 20), (20, 20, 20), (255, 255, 255), "pneu"],
	["AÇAÍ & LANCHES", "NA TIGELA • NO COPO • SUCOS", (90, 20, 120), (255, 120, 200), (255, 255, 255), (200, 30, 160), "tigela"],
	["BAR DO MORRO", "O PONTO DA RAPAZIADA", (190, 30, 30), (255, 220, 60), (255, 245, 220), (90, 10, 10), "garrafa"],
	["MERCADINHO DA ESQUINA", "FRUTAS • VERDURAS • FRIOS", (30, 90, 180), (255, 255, 255), (255, 255, 255), (10, 40, 90), "fruta"],
]


def icone(d, tipo, cx, cy, s):
	if tipo == "garrafa":
		d.rounded_rectangle([cx - s * 0.22, cy - s * 0.1, cx + s * 0.22, cy + s * 0.6], 8, fill=(40, 150, 70), outline=(10, 40, 20), width=4)
		d.rectangle([cx - s * 0.08, cy - s * 0.55, cx + s * 0.08, cy - s * 0.1], fill=(40, 150, 70), outline=(10, 40, 20), width=4)
		d.rectangle([cx - s * 0.2, cy + s * 0.1, cx + s * 0.2, cy + s * 0.32], fill=(255, 240, 200))
	elif tipo == "pao":
		d.ellipse([cx - s * 0.6, cy - s * 0.3, cx + s * 0.6, cy + s * 0.35], fill=(205, 135, 60), outline=(110, 60, 20), width=4)
		for k in (-1, 0, 1):
			d.line([(cx + k * s * 0.25 - s * 0.1, cy - s * 0.15), (cx + k * s * 0.25 + s * 0.1, cy + s * 0.15)], fill=(245, 205, 140), width=6)
	elif tipo == "pneu":
		d.ellipse([cx - s * 0.6, cy - s * 0.6, cx + s * 0.6, cy + s * 0.6], fill=(25, 25, 25))
		d.ellipse([cx - s * 0.3, cy - s * 0.3, cx + s * 0.3, cy + s * 0.3], fill=(180, 180, 185), outline=(80, 80, 80), width=4)
		for k in range(12):
			a = k * math.tau / 12
			d.line([(cx + math.cos(a) * s * 0.42, cy + math.sin(a) * s * 0.42), (cx + math.cos(a) * s * 0.58, cy + math.sin(a) * s * 0.58)], fill=(70, 70, 70), width=5)
	elif tipo == "tigela":
		d.chord([cx - s * 0.6, cy - s * 0.6, cx + s * 0.6, cy + s * 0.55], 0, 180, fill=(120, 40, 150), outline=(40, 0, 50), width=4)
		d.ellipse([cx - s * 0.6, cy - s * 0.2, cx + s * 0.6, cy + s * 0.12], fill=(80, 10, 90))
		for k, cor in enumerate([(255, 90, 120), (250, 230, 120), (255, 255, 255)]):
			x = cx - s * 0.3 + k * s * 0.3
			d.ellipse([x - s * 0.12, cy - s * 0.3, x + s * 0.12, cy - s * 0.06], fill=cor)
	elif tipo == "fruta":
		d.ellipse([cx - s * 0.45, cy - s * 0.35, cx + s * 0.45, cy + s * 0.55], fill=(230, 40, 40), outline=(100, 10, 10), width=4)
		d.ellipse([cx - s * 0.05, cy - s * 0.65, cx + s * 0.35, cy - s * 0.35], fill=(50, 170, 60))


def letreiro(spec):
	txt, sub, fundo, borda, letra, cont, ic = spec
	img = Image.new("RGB", (W, H), fundo)
	d = ImageDraw.Draw(img)
	# borda e o brilho de caixa de acrílico (mais claro no meio)
	for y in range(H):
		t = 1.0 - abs(y - H / 2) / (H / 2)
		c = tuple(min(255, int(v + 28 * t)) for v in fundo)
		d.line([(0, y), (W, y)], fill=c)
	d.rectangle([4, 4, W - 5, H - 5], outline=borda, width=10)
	icone(d, ic, 92, H * 0.48, 70)
	icone(d, ic, W - 92, H * 0.48, 70)
	tam = 92
	f = ImageFont.truetype(FONTE, tam)
	while (d.textbbox((0, 0), txt, font=f, stroke_width=6)[2] > W - 330 or d.textbbox((0, 0), txt, font=f, stroke_width=6)[3] - d.textbbox((0, 0), txt, font=f, stroke_width=6)[1] > 80) and tam > 40:
		tam -= 4
		f = ImageFont.truetype(FONTE, tam)
	l, t, r, b = d.textbbox((0, 0), txt, font=f, stroke_width=6)
	d.text(((W - (r - l)) / 2 - l, 12 - t + (90 - (b - t)) / 2), txt, font=f, fill=letra, stroke_width=6, stroke_fill=cont)
	f2 = ImageFont.truetype(FONTE2, 30)
	l, t, r, b = d.textbbox((0, 0), sub, font=f2)
	d.text(((W - (r - l)) / 2 - l, 104 - t), sub, font=f2, fill=borda if fundo != (250, 205, 0) else (20, 20, 20))
	return img


def main():
	os.makedirs(SAIDA, exist_ok=True)
	atlas = Image.new("RGB", (1024, 1024), (40, 40, 40))
	for i, spec in enumerate(LETREIROS):
		atlas.paste(letreiro(spec), (0, i * H))
	atlas.save(os.path.join(SAIDA, "letreiros.png"))
	print("ok")


if __name__ == "__main__":
	main()
