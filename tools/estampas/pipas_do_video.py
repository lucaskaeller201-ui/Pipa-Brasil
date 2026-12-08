#!/usr/bin/env python3
"""D-214: pipas de plástico impresso no estilo das que aparecem nos vídeos do
Lucas (só como referência; desenhos nossos, CC0, sem marca, texto ou
personagem): fundo preto com neon, um bocão de monstro, penas arco-íris, um
olho egípcio neon, uma máscara dourada e plásticos lisos neon.

Rode: python3 tools/estampas/pipas_do_video.py → assets/pipas/
"""
import math
import os
import sys

import numpy as np
from PIL import Image, ImageDraw, ImageFilter

sys.path.insert(0, os.path.dirname(__file__))
import gerar_estampas as G  # noqa: E402

N = G.N
P = G.P


def brilho_neon(img, desenho, raio=24, forca=1.4):
    c = G.camada()
    desenho(ImageDraw.Draw(c))
    g = c.filter(ImageFilter.GaussianBlur(raio))
    a = np.array(g).astype(np.float32)
    a[:, :, 3] = np.clip(a[:, :, 3] * forca, 0, 255)
    img.alpha_composite(Image.fromarray(a.astype(np.uint8)))
    img.alpha_composite(c)


def penas_arco_iris():
    img = G.novo((8, 8, 12))
    cores = [(255, 40, 60), (255, 130, 30), (255, 230, 40), (90, 230, 60), (30, 200, 230), (60, 90, 255), (180, 60, 230), (255, 50, 170)]
    cu, cv = 0.5, 0.36

    def desenho(d):
        for anel, (r0, r1, n) in enumerate([(0.12, 0.24, 18), (0.22, 0.36, 24), (0.33, 0.5, 30)]):
            for k in range(n):
                a = k * 2 * math.pi / n + anel * 0.1
                c = cores[(k + anel * 3) % len(cores)]
                pts = []
                for t in np.linspace(-1, 1, 16):
                    rr = r0 + (r1 - r0) * (1 - t * t) ** 0.6
                    aa = a + t * math.pi / n * 0.95
                    pts.append((cu + rr * math.cos(aa), cv + rr * math.sin(aa)))
                G.poligono(d, [(cu + r0 * 0.9 * math.cos(a), cv + r0 * 0.9 * math.sin(a))] + pts, c + (255,), (5, 5, 8, 255), 6)
                # nervura da pena
                d.line([P(cu + r0 * math.cos(a), cv + r0 * math.sin(a)), P(cu + r1 * 0.95 * math.cos(a), cv + r1 * 0.95 * math.sin(a))], fill=(255, 255, 255, 200), width=5)
        G.elipse(d, cu, cv, 0.11, 0.11, (20, 30, 40, 255), (40, 230, 255, 255), 14)
        G.elipse(d, cu, cv, 0.05, 0.05, (40, 230, 255, 255))
    brilho_neon(img, desenho, 30, 1.2)
    G.plastico(img, 1.0)
    G.salvar("penas_arco_iris", img)


def bocao_monstro():
    img = G.novo((22, 14, 26))
    G.degrade_radial(img, (0.5, 0.4), 0.7, (60, 30, 70), (12, 8, 14))
    d = ImageDraw.Draw(img)
    # olhos: amêndoas inclinadas, magenta por fora e laranja por dentro
    for s in (-1, 1):
        cu = 0.5 + s * 0.2
        pts = G.curva((cu - s * 0.2, 0.14), (cu + s * 0.02, 0.06), (cu + s * 0.17, 0.4), 30) + G.curva((cu + s * 0.17, 0.4), (cu - s * 0.05, 0.38), (cu - s * 0.2, 0.14), 30)
        G.poligono(d, pts, (220, 40, 200, 255), (5, 5, 8, 255), 16)
        pts2 = G.curva((cu - s * 0.12, 0.22), (cu + s * 0.02, 0.18), (cu + s * 0.12, 0.36), 30) + G.curva((cu + s * 0.12, 0.36), (cu - s * 0.02, 0.33), (cu - s * 0.12, 0.22), 30)
        G.poligono(d, pts2, (255, 150, 40, 255))
        G.elipse(d, cu + s * 0.01, 0.28, 0.018, 0.045, (10, 5, 10, 255))
    # boca com dentes pontudos brancos
    topo = G.curva((0.08, 0.5), (0.5, 0.6), (0.92, 0.5), 40)
    G.poligono(d, topo + G.curva((0.92, 0.5), (0.5, 0.98), (0.08, 0.5), 40), (8, 4, 8, 255))
    rng = np.random.default_rng(5)
    for k in range(11):
        a = topo[int(k / 11 * 40)]
        b = topo[int((k + 1) / 11 * 40)]
        h = rng.uniform(0.1, 0.17)
        G.poligono(d, [a, b, ((a[0] + b[0]) / 2, (a[1] + b[1]) / 2 + h)], (245, 240, 230, 255), (5, 5, 8, 255), 6)
    baixo = G.curva((0.15, 0.62), (0.5, 0.96), (0.85, 0.62), 40)
    for k in range(9):
        a = baixo[int(k / 9 * 40)]
        b = baixo[int((k + 1) / 9 * 40)]
        G.poligono(d, [a, b, ((a[0] + b[0]) / 2, (a[1] + b[1]) / 2 - 0.1)], (245, 240, 230, 255), (5, 5, 8, 255), 6)
    G.plastico(img, 1.0)
    G.salvar("bocao_monstro", img)


def olho_do_egito():
    img = G.novo((10, 10, 40))
    G.degrade_v(img, (20, 10, 60), (60, 10, 80))
    d = ImageDraw.Draw(img)
    # faixas neon como o lenço de faraó (listras amarelo/azul em leque)
    for k in range(18):
        a0 = math.pi * (0.05 + k * 0.05)
        a1 = a0 + 0.05
        c = (255, 220, 30, 255) if k % 2 == 0 else (30, 120, 255, 255)
        G.poligono(d, [(0.5, 0.15), (0.5 + 0.9 * math.cos(a0), 0.15 + 0.9 * math.sin(a0)), (0.5 + 0.9 * math.cos(a1), 0.15 + 0.9 * math.sin(a1))], c, (5, 5, 8, 255), 6)

    def olho(dd):
        pts = G.curva((0.22, 0.4), (0.5, 0.2), (0.78, 0.4), 30) + G.curva((0.78, 0.4), (0.5, 0.56), (0.22, 0.4), 30)
        G.poligono(dd, pts, (250, 250, 240, 255), (255, 40, 170, 255), 22)
        G.elipse(dd, 0.5, 0.39, 0.085, 0.085, (40, 230, 120, 255), (5, 5, 8, 255), 10)
        G.elipse(dd, 0.5, 0.39, 0.035, 0.035, (5, 5, 8, 255))
        dd.line([P(0.22, 0.4), P(0.12, 0.44)], fill=(255, 40, 170, 255), width=26)
        dd.line([P(0.47, 0.53), P(0.47, 0.72)], fill=(255, 40, 170, 255), width=26)
        dd.line([P(0.56, 0.52), P(0.66, 0.64), P(0.74, 0.64)], fill=(255, 40, 170, 255), width=26, joint="curve")
        dd.line([P(0.25, 0.25), P(0.5, 0.17), P(0.75, 0.25)], fill=(255, 40, 170, 255), width=30, joint="curve")
    brilho_neon(img, olho, 26, 1.5)
    G.plastico(img, 1.0)
    G.salvar("olho_do_egito", img)


def mascara_dourada():
    img = G.novo((236, 230, 214))
    d = ImageDraw.Draw(img)
    ouro, escuro, verm = (225, 175, 50, 255), (60, 45, 25, 255), (210, 35, 45, 255)
    # máscara: placas douradas simétricas com contorno escuro
    for s in (-1, 1):
        G.poligono(d, [(0.5, 0.08), (0.5 + s * 0.42, 0.16), (0.5 + s * 0.4, 0.44), (0.5 + s * 0.12, 0.6), (0.5, 0.56)], ouro, escuro, 14)
        G.poligono(d, [(0.5 + s * 0.08, 0.28), (0.5 + s * 0.32, 0.24), (0.5 + s * 0.3, 0.36), (0.5 + s * 0.1, 0.38)], (20, 18, 16, 255), escuro, 8)
        G.poligono(d, [(0.5 + s * 0.3, 0.42), (0.5 + s * 0.44, 0.5), (0.5 + s * 0.3, 0.62)], verm, escuro, 10)
    # nariz e boca de grade
    G.poligono(d, [(0.46, 0.38), (0.54, 0.38), (0.52, 0.5), (0.48, 0.5)], (200, 150, 40, 255), escuro, 8)
    G.poligono(d, [(0.36, 0.6), (0.64, 0.6), (0.58, 0.78), (0.42, 0.78)], (40, 35, 30, 255), escuro, 10)
    for k in range(5):
        u = 0.4 + k * 0.05
        d.line([P(u, 0.61), P(u + 0.005, 0.77)], fill=ouro, width=10)
    # faixas vermelhas de lado (as "garras" das pipas impressas)
    for s in (-1, 1):
        G.poligono(d, [(0.5 + s * 0.06, 0.82), (0.5 + s * 0.4, 0.55), (0.5 + s * 0.44, 0.6), (0.5 + s * 0.1, 0.9)], verm, escuro, 10)
    G.plastico(img, 0.9)
    G.salvar("mascara_dourada", img)


def liso(nome, cor):
    img = G.novo(cor)
    G.degrade_radial(img, (0.45, 0.3), 0.9, tuple(min(255, int(c * 1.08)) for c in cor), tuple(int(c * 0.85) for c in cor))
    G.plastico(img, 1.2)
    G.salvar(nome, img)


if __name__ == "__main__":
    penas_arco_iris()
    bocao_monstro()
    olho_do_egito()
    mascara_dourada()
    liso("plastico_verde_neon", (70, 230, 60))
    liso("plastico_amarelo_neon", (235, 235, 40))
