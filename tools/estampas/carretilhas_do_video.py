#!/usr/bin/env python3
"""D-214: laterais de carretilha no estilo das carretilhas dos vídeos que o
Lucas mandou (só como referência; desenhos nossos, CC0, sem marca nem texto):
0 madeira clara com muitos furos; 1 branca pintada com redemoinhos vermelhos e
azuis; 2 preta com mandala neon; 3 preta com linhas douradas e coloridas;
4 preta com os furos contornados em neon. Todas mantêm os 8 furos grandes do
meio (raio 0,31), onde o dedo entra para enrolar.

Rode: python3 tools/estampas/carretilhas_do_video.py → assets/carretilhas/
"""
import math
import os
import sys

import numpy as np
from PIL import Image, ImageDraw, ImageFilter

sys.path.insert(0, os.path.dirname(__file__))
import gerar_estampas as G  # noqa: E402
from estampas_ilustradas import fbm, OUT_CARR  # noqa: E402

N = G.N
YY, XX = np.mgrid[0:N, 0:N] / N
R = np.hypot(XX - 0.5, YY - 0.5)
ANG = np.arctan2(YY - 0.5, XX - 0.5)


def furos_padrao(denso=False):
    """(u, v, raio) dos furos; os 8 do meio (dedo) sempre iguais"""
    f = []
    aneis = [(0.13, 6, 0.032), (0.215, 10, 0.034), (0.405, 18, 0.036)] if not denso else \
        [(0.12, 6, 0.03), (0.195, 11, 0.03), (0.39, 20, 0.032), (0.452, 26, 0.022)]
    for r, n, rr in aneis:
        for k in range(n):
            a = k * 2 * math.pi / n + (0.5 if n % 2 else 0.0) * math.pi / n
            f.append((0.5 + r * math.cos(a), 0.5 + r * math.sin(a), rr))
    for k in range(8):
        a = k * math.pi / 4 + math.pi / 8
        f.append((0.5 + 0.31 * math.cos(a), 0.5 + 0.31 * math.sin(a), 0.062))
    return f


def salvar(nome, img, furos, aro=None, larg_aro=0, cubo=(200, 200, 210, 255), borda=(30, 30, 36, 255)):
    alfa = np.where(R <= 0.497, 255, 0).astype(np.uint8)
    d = ImageDraw.Draw(img)
    G.elipse(d, 0.5, 0.5, 0.49, 0.49, None, borda, 22)
    for i, (u, v, rr) in enumerate(furos):
        cor = aro(i, u, v, rr) if callable(aro) else aro
        if cor is not None:
            G.elipse(d, u, v, rr + 0.008, rr + 0.008, None, cor, larg_aro)
        alfa[np.hypot(XX - u, YY - v) < rr] = 0
    G.elipse(d, 0.5, 0.5, 0.07, 0.07, cubo, borda, 10)
    G.elipse(d, 0.5, 0.5, 0.024, 0.024, (60, 60, 70, 255))
    arr = np.array(img.convert("RGBA"))
    arr[:, :, 3] = alfa
    # sombrinha dentro da borda de cada furo (espessura da lateral)
    out = Image.fromarray(arr).resize((512, 512), Image.LANCZOS)
    os.makedirs(OUT_CARR, exist_ok=True)
    out.save(os.path.join(OUT_CARR, nome + ".png"), optimize=True)
    print("ok", nome)


def madeira():
    v = fbm(512, 301, 5, 3)
    v = np.asarray(Image.fromarray((v * 255).astype(np.uint8)).resize((N, N), Image.BICUBIC)).astype(np.float32) / 255
    veio = 0.5 + 0.5 * np.sin((R * 90 + v * 9.0))
    base = np.array([222, 200, 160], np.float32)
    escuro = np.array([170, 135, 90], np.float32)
    cor = base * (1 - veio[..., None] * 0.35) + escuro * veio[..., None] * 0.35
    img = Image.fromarray(np.clip(cor, 0, 255).astype(np.uint8)).convert("RGBA")
    # anel escuro do rótulo no miolo
    d = ImageDraw.Draw(img)
    G.elipse(d, 0.5, 0.5, 0.1, 0.1, (235, 230, 220, 255), (90, 70, 50, 255), 6)
    salvar("lateral_0", img, furos_padrao(True), (120, 90, 55, 255), 5, (230, 225, 215, 255), (110, 85, 55, 255))


def pintada():
    img = Image.new("RGBA", (N, N), (245, 245, 242, 255))
    rng = np.random.default_rng(302)
    c = G.camada()
    d = ImageDraw.Draw(c)
    cores = [(215, 30, 35, 255), (30, 80, 200, 255), (40, 170, 210, 255), (230, 120, 30, 255)]
    for k in range(46):
        # redemoinho: espiral pintada com contorno preto
        cu, cv = rng.uniform(0.12, 0.88, 2)
        if math.hypot(cu - 0.5, cv - 0.5) > 0.44:
            continue
        cor = cores[k % len(cores)]
        r0 = rng.uniform(0.05, 0.11)
        a0 = rng.uniform(0, 2 * math.pi)
        pts = []
        for t in np.linspace(0, 2.6 * math.pi, 50):
            r = r0 * (1 - t / (3.2 * math.pi))
            pts.append(G.P(cu + r * math.cos(a0 + t), cv + r * math.sin(a0 + t)))
        d.line(pts, fill=(10, 10, 12, 255), width=30, joint="curve")
        d.line(pts, fill=cor, width=20, joint="curve")
        d.line(pts, fill=(255, 255, 255, 140), width=5, joint="curve")
    img.alpha_composite(c)
    salvar("lateral_1", img, furos_padrao(), lambda i, u, v, r: (200, 25, 30, 255) if i % 2 else (25, 70, 190, 255), 9)


def mandala():
    img = Image.new("RGBA", (N, N), (10, 10, 14, 255))
    c = G.camada()
    d = ImageDraw.Draw(c)
    neon = [(255, 40, 170, 255), (40, 200, 255, 255), (120, 255, 60, 255), (255, 230, 40, 255)]
    for anel, (r0, r1, n) in enumerate([(0.09, 0.17, 12), (0.17, 0.26, 16), (0.26, 0.36, 20), (0.36, 0.47, 24)]):
        for k in range(n):
            a = k * 2 * math.pi / n
            pts = []
            for t in np.linspace(-1, 1, 14):
                rr = r0 + (r1 - r0) * (1 - t * t)
                aa = a + t * math.pi / n * 0.9
                pts.append(G.P(0.5 + rr * math.cos(aa), 0.5 + rr * math.sin(aa)))
            d.line(pts, fill=neon[(k + anel) % 4], width=7, joint="curve")
    g = c.filter(ImageFilter.GaussianBlur(10))
    img.alpha_composite(g)
    img.alpha_composite(c)
    salvar("lateral_2", img, furos_padrao(), lambda i, u, v, r: neon[i % 4], 8, (230, 230, 240, 255), (15, 15, 20, 255))


def linhas_douradas():
    img = Image.new("RGBA", (N, N), (14, 12, 12, 255))
    rng = np.random.default_rng(304)
    c = G.camada()
    d = ImageDraw.Draw(c)
    cores = [(240, 190, 60, 255), (255, 120, 40, 255), (230, 60, 140, 255), (60, 200, 240, 255), (140, 230, 80, 255)]
    for k in range(70):
        u, v = rng.uniform(0.05, 0.95, 2)
        pts = [G.P(u, v)]
        a = rng.uniform(0, 2 * math.pi)
        for j in range(12):
            a += rng.uniform(-0.6, 0.6)
            u += 0.03 * math.cos(a)
            v += 0.03 * math.sin(a)
            pts.append(G.P(u, v))
        d.line(pts, fill=cores[k % 5], width=4, joint="curve")
    g = c.filter(ImageFilter.GaussianBlur(4))
    img.alpha_composite(g)
    img.alpha_composite(c)
    d2 = ImageDraw.Draw(img)
    # faixa do rótulo em volta do miolo (traços dourados, sem texto)
    G.elipse(d2, 0.5, 0.5, 0.25, 0.25, None, (200, 160, 50, 255), 6)
    G.elipse(d2, 0.5, 0.5, 0.11, 0.11, None, (200, 160, 50, 255), 6)
    salvar("lateral_3", img, furos_padrao(), (220, 175, 60, 255), 7, (230, 200, 120, 255), (20, 18, 18, 255))


def contorno_neon():
    img = Image.new("RGBA", (N, N), (12, 12, 16, 255))
    c = G.camada()
    d = ImageDraw.Draw(c)
    neon = [(255, 40, 170, 255), (120, 255, 60, 255), (40, 180, 255, 255)]
    for k in range(3):
        G.elipse(d, 0.5, 0.5, 0.455 - k * 0.012, 0.455 - k * 0.012, None, neon[k], 6)
    for i, (u, v, rr) in enumerate(furos_padrao()):
        G.elipse(d, u, v, rr + 0.014, rr + 0.014, None, neon[i % 3], 7)
        G.elipse(d, u, v, rr + 0.026, rr + 0.026, None, neon[(i + 1) % 3], 4)
    g = c.filter(ImageFilter.GaussianBlur(9))
    img.alpha_composite(g)
    img.alpha_composite(c)
    salvar("lateral_4", img, furos_padrao(), None, 0, (220, 220, 230, 255), (15, 15, 20, 255))


if __name__ == "__main__":
    madeira()
    pintada()
    mandala()
    linhas_douradas()
    contorno_neon()
