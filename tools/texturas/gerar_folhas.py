#!/usr/bin/env python3
"""D-265: a imagem das folhas da copa cheia (D-249), feita por este programa
(sem foto, sem licença de terceiros: CC0 do projeto).

Antes a imagem era desenhada pelo jogo ao abrir, em 256 × 256, com cada folha
pintada ponto a ponto (borda serrilhada: de perto as folhas ficavam "de
pixel"). Agora: 512 × 512, desenhada em 2048 e reduzida (borda lisa), folhas
com forma de folha de verdade (larga no meio, ponta fina, cabinho), dobradas
(um lado mais claro, outro mais escuro, como a luz numa folha curva), nervura,
brilho leve no lado claro, e as de trás mais escuras (sombra de dentro do
tufo). A cor sai em tons de verde variados, com algumas amareladas.

Uso (na pasta do projeto): python3 tools/texturas/gerar_folhas.py
Gera assets/vegetacao/folhas_copa.png
"""
import os
import numpy as np
from PIL import Image

SAIDA = os.path.join(os.path.dirname(__file__), "..", "..", "assets", "vegetacao", "folhas_copa.png")
N = 512
S = 4                      # desenha em 4× e reduz (borda lisa)
M = N * S

VERDES = np.array([
	[0.20, 0.36, 0.09], [0.26, 0.44, 0.11], [0.32, 0.50, 0.13], [0.17, 0.31, 0.08],
	[0.36, 0.54, 0.15], [0.29, 0.42, 0.10], [0.42, 0.56, 0.14], [0.23, 0.38, 0.12],
], np.float32)
AMARELADAS = np.array([[0.52, 0.58, 0.16], [0.46, 0.50, 0.12]], np.float32)


def main():
	rng = np.random.default_rng(265)
	cor = np.zeros((M, M, 3), np.float32)
	alfa = np.zeros((M, M), np.float32)
	n_folhas = 430
	# de trás para a frente: as primeiras ficam embaixo (e mais escuras)
	for k in range(n_folhas):
		profundo = k / n_folhas                     # 0 = atrás, 1 = na frente
		ang = rng.random() * 2 * np.pi
		r = np.sqrt(rng.random()) * 0.4 * M
		cx = M * 0.5 + np.cos(ang) * r
		cy = M * 0.5 + np.sin(ang) * r * 0.94
		comp = rng.uniform(0.05, 0.074) * M        # meio comprimento
		larg = comp * rng.uniform(0.36, 0.48)
		# as folhas apontam mais ou menos para fora do tufo (como num galho)
		giro = ang + rng.normal(0.0, 0.7)
		cs, sn = np.cos(giro), np.sin(giro)
		x0, x1 = int(max(0, cx - comp - 4)), int(min(M, cx + comp + 4))
		y0, y1 = int(max(0, cy - comp - 4)), int(min(M, cy + comp + 4))
		if x1 <= x0 or y1 <= y0:
			continue
		ys, xs = np.mgrid[y0:y1, x0:x1].astype(np.float32)
		dx, dy = xs - cx, ys - cy
		u = (dx * cs + dy * sn) / comp              # ao longo da folha: -1 (base) .. 1 (ponta)
		v = (-dx * sn + dy * cs) / larg             # de lado
		dobra = rng.uniform(-0.25, 0.25)
		v = v - dobra * u * u                       # folha levemente curva
		# meia-largura: larga perto do meio (um pouco para a base), fina na ponta
		t = np.clip(1.0 - u * u, 0.0, 1.0)
		meia = np.power(t, 0.75) * (1.0 - 0.28 * u)
		dentro = (np.abs(v) <= meia) & (u > -1.0) & (u < 1.0)
		# cabinho até perto do centro do tufo
		if not dentro.any():
			continue
		base = VERDES[rng.integers(len(VERDES))] if rng.random() > 0.08 else AMARELADAS[rng.integers(len(AMARELADAS))]
		base = base * rng.uniform(0.95, 1.25)
		# luz: vem de cima (folhas de cima mais claras) e a folha é dobrada na
		# nervura (um lado claro, o outro escuro)
		lado = np.where(v * np.sign(-sn + 1e-3) > 0, 1.1, 0.9)
		alto = 1.0 + np.clip((M * 0.5 - cy) / M, -0.2, 0.25) * 0.8
		fundo = 0.74 + 0.26 * profundo              # as de trás mais escuras
		vn = np.where(meia > 0, np.abs(v) / np.maximum(meia, 1e-3), 1.0)
		borda = 1.0 - 0.18 * vn * vn                 # borda da folha um pouco mais escura
		nervura = np.where((np.abs(v) < 0.07) & (u < 0.85), 0.78, 1.0)
		veias = 1.0 - 0.06 * (np.abs(np.sin((u * 7.0 - vn * 3.0))) < 0.18)
		brilho = np.clip(1.0 - np.abs(vn - 0.45) * 3.0, 0.0, 1.0) * (lado > 1.0) * 0.12
		c = base[None, None, :] * (lado * alto * fundo * borda * nervura * veias)[..., None] + brilho[..., None] * np.array([0.9, 1.0, 0.7], np.float32)
		# sombra que a folha de cima faz nas de baixo: escurece o que já
		# estava logo em volta (fica a impressão de camadas)
		perto = (np.abs(v) <= meia * 1.35) & ~dentro & (u > -1.1) & (u < 1.1)
		cor[y0:y1, x0:x1][perto] *= 0.82
		cor[y0:y1, x0:x1][dentro] = c[dentro]
		alfa[y0:y1, x0:x1][dentro] = 1.0
	# cabinhos e galhinhos finos (aparecem nos vãos)
	img = np.concatenate([np.clip(cor, 0, 1), alfa[..., None]], axis=2)
	pequeno = Image.fromarray((img * 255).astype(np.uint8), "RGBA").resize((N, N), Image.LANCZOS)
	# nos vãos (alfa 0) a cor vira a média das folhas em volta: sem halo
	# escuro na borda quando o jogo filtra e recorta
	a = np.asarray(pequeno).astype(np.float32) / 255.0
	rgb, al = a[..., :3], a[..., 3:]
	pre = Image.fromarray((rgb * al * 255).astype(np.uint8)).resize((N // 8, N // 8), Image.BOX).resize((N, N), Image.BILINEAR)
	pa = Image.fromarray((al[..., 0] * 255).astype(np.uint8)).resize((N // 8, N // 8), Image.BOX).resize((N, N), Image.BILINEAR)
	media = np.asarray(pre).astype(np.float32) / 255.0 / np.maximum(np.asarray(pa).astype(np.float32)[..., None] / 255.0, 0.05)
	rgb = np.where(al > 0.02, rgb / np.maximum(al, 0.02) * np.minimum(al * 4.0, 1.0) + media * (1.0 - np.minimum(al * 4.0, 1.0)), media)
	saida = np.concatenate([np.clip(rgb, 0, 1), al], axis=2)
	Image.fromarray((saida * 255).astype(np.uint8), "RGBA").save(SAIDA)
	print("salvo", SAIDA)


if __name__ == "__main__":
	main()
