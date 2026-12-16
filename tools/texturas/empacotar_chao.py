#!/usr/bin/env python3
"""D-263: junta o "grão" das fotos CC0 do chão (Poly Haven, D-067) em duas
imagens só, para o celular (o D-245 tinha tirado as fotos do chão pela
memória: eram 10 texturas; agora são 2).

- chao_grao.png (RGBA): o claro e escuro de cada foto, sem a cor e sem as
  manchas grandes (fica só o detalhe), centrado em 0,5:
  R = grama, G = terra, B = concreto, A = asfalto.
- chao_relevo.png (RGBA): a inclinação do relevo (x e y do mapa de normais)
  da grama (R, G) e da terra (B, A).

Uso (na pasta do projeto): python3 tools/texturas/empacotar_chao.py
"""
import os
import numpy as np
from PIL import Image, ImageFilter

PASTA = os.path.join(os.path.dirname(__file__), "..", "..", "assets", "texturas")


def lum(nome):
	im = Image.open(os.path.join(PASTA, nome + "_cor.jpg")).convert("RGB")
	a = np.asarray(im).astype(np.float32) / 255.0
	a = a ** 2.2   # linear
	y = a @ np.array([0.3, 0.59, 0.11], np.float32)
	# tira as manchas grandes (> ~1/8 da foto): o shader faz as dele
	borrada = np.asarray(Image.fromarray((y * 255).astype(np.uint8)).filter(ImageFilter.GaussianBlur(48))).astype(np.float32) / 255.0
	d = y / np.maximum(borrada, 0.02)          # detalhe relativo (1 = médio)
	d = np.log(np.clip(d, 0.2, 5.0))
	d = d / (4.0 * d.std() + 1e-6)              # ±2 desvios cabem em 0..1
	return np.clip(0.5 + d, 0.0, 1.0)


def inclinacao(nome):
	im = Image.open(os.path.join(PASTA, nome + "_normal.jpg")).convert("RGB")
	a = np.asarray(im).astype(np.float32) / 255.0
	return a[:, :, 0], a[:, :, 1]


def main():
	g = [lum(n) for n in ("grama", "terra", "concreto", "asfalto")]
	grao = (np.stack(g, axis=2) * 255.0 + 0.5).astype(np.uint8)
	Image.fromarray(grao, "RGBA").save(os.path.join(PASTA, "chao_grao.png"))
	gx, gy = inclinacao("grama")
	tx, ty = inclinacao("terra")
	rel = (np.stack([gx, gy, tx, ty], axis=2) * 255.0 + 0.5).astype(np.uint8)
	Image.fromarray(rel, "RGBA").save(os.path.join(PASTA, "chao_relevo.png"))
	for i, n in enumerate(("grama", "terra", "concreto", "asfalto")):
		print(n, "média %.3f desvio %.3f" % (g[i].mean(), g[i].std()))


if __name__ == "__main__":
	main()
