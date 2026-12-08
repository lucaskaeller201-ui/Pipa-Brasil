#!/usr/bin/env python3
"""D-204: estampas ilustradas (estilo aerógrafo / neon das pipas impressas
que o Lucas mostrou): fundo psicodélico de chamas e mármore (ruído
"domain-warped" com paleta neon e contornos escuros), e um tema por cima com
sombreado, contorno preto grosso e brilho. Desenhos NOSSOS (CC0): nenhum
personagem, marca ou bandeira de verdade.

Usa o mesmo formato e as mesmas funções de gerar_estampas.py.
Rode: python3 tools/estampas/estampas_ilustradas.py → assets/pipas/*.png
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
rng = np.random.default_rng(42)


# ---------------- ruído e fundos ----------------

def _ruido_base(n, freq, semente):
    r = np.random.default_rng(semente)
    g = r.random((freq + 3, freq + 3)).astype(np.float32)
    img = Image.fromarray((g * 255).astype(np.uint8)).resize((n, n), Image.BICUBIC)
    return np.asarray(img).astype(np.float32) / 255.0


def fbm(n, semente, oitavas=5, base=4):
    out = np.zeros((n, n), np.float32)
    amp = 1.0
    tot = 0.0
    for o in range(oitavas):
        out += amp * _ruido_base(n, base * (2 ** o), semente + o * 17)
        tot += amp
        amp *= 0.5
    return out / tot


def campo_chamas(semente, escala=1.0, subir=True):
    """ruído torcido (domain warp) com cara de chama/mármore, 0..1"""
    n = 512
    a = fbm(n, semente)
    b = fbm(n, semente + 101)
    yy, xx = np.mgrid[0:n, 0:n] / n
    wx = xx + 0.35 * escala * (a - 0.5)
    wy = yy + 0.35 * escala * (b - 0.5) + (0.25 * yy if subir else 0.0)
    c = fbm(n, semente + 202)
    ix = np.clip((wx * n).astype(int) % n, 0, n - 1)
    iy = np.clip((wy * n).astype(int) % n, 0, n - 1)
    v = c[iy, ix]
    v = (v - v.min()) / (v.max() - v.min() + 1e-6)
    img = Image.fromarray((v * 255).astype(np.uint8)).resize((N, N), Image.BICUBIC)
    return np.asarray(img).astype(np.float32) / 255.0


def paleta(v, cores):
    """v 0..1 → cor numa paleta de várias paradas (lista de (pos, (r,g,b)))"""
    out = np.zeros(v.shape + (3,), np.float32)
    for k in range(len(cores) - 1):
        p0, c0 = cores[k]
        p1, c1 = cores[k + 1]
        m = (v >= p0) & (v <= p1)
        t = ((v - p0) / max(p1 - p0, 1e-6))[m][:, None]
        out[m] = np.array(c0) * (1 - t) + np.array(c1) * t
    return out


def fundo_psicodelico(semente, cores, linhas=0.6, bandas=7.0):
    """chamas/mármore neon com contornos escuros (o ar de aerógrafo)"""
    v = campo_chamas(semente)
    faixa = (v * bandas) % 1.0
    cor = paleta(v, cores)
    # contorno escuro nas bordas das faixas (traço de tinta)
    borda = np.clip(1.0 - np.abs(faixa - 0.5) * 14.0, 0, 1) * linhas
    cor = cor * (1.0 - borda[..., None] * 0.85)
    # brilho claro no meio das faixas
    meio = np.clip(1.0 - np.abs(faixa - 0.25) * 6.0, 0, 1) * 0.25
    cor = cor + meio[..., None] * 255 * 0.5
    arr = np.clip(cor, 0, 255).astype(np.uint8)
    img = Image.fromarray(arr, "RGB").convert("RGBA")
    return img


def neon(img, desenho, cor, raio=30, forca=1.3):
    G.brilho(img, cor, desenho, raio, forca)


def contorno_preto(img, desenho, larg=14):
    """desenha o tema numa camada, contorna de preto (traço de HQ) e cola"""
    c = G.camada()
    desenho(ImageDraw.Draw(c))
    alfa = c.split()[3]
    gordo = alfa.filter(ImageFilter.MaxFilter(larg * 2 + 1))
    preto = Image.new("RGBA", (N, N), (5, 5, 8, 255))
    sombra = Image.new("RGBA", (N, N), (0, 0, 0, 0))
    sombra.paste(preto, (0, 0), gordo)
    img.alpha_composite(sombra)
    img.alpha_composite(c)


def sombreado(img, mascara_desenho, centro, raio, luz=(255, 255, 255), escuro=(0, 0, 0), forca=0.55):
    """luz e sombra por cima do tema (volume): claro no centro, escuro na borda"""
    m = G.camada()
    mascara_desenho(ImageDraw.Draw(m))
    alfa = np.asarray(m.split()[3]).astype(np.float32) / 255.0
    yy, xx = np.mgrid[0:N, 0:N] / N
    d = np.clip(np.hypot(xx - centro[0], yy - centro[1]) / raio, 0, 1)
    camada = np.zeros((N, N, 4), np.float32)
    camada[:, :, :3] = np.array(escuro) * d[..., None] + np.array(luz) * (1 - d[..., None])
    camada[:, :, 3] = alfa * forca * (np.abs(d - 0.45) * 1.4)
    img.alpha_composite(Image.fromarray(np.clip(camada, 0, 255).astype(np.uint8)))


def tubo(img, caminho, raio0, raio1, cor_claro, cor_escuro, contorno=True, escamas=False):
    """corpo grosso (serpente, tentáculo) ao longo de um caminho, com volume"""
    c = G.camada()
    d = ImageDraw.Draw(c)
    n = len(caminho)
    if contorno:
        for i, (u, v) in enumerate(caminho):
            r = raio0 + (raio1 - raio0) * i / max(n - 1, 1)
            G.elipse(d, u, v, r + 0.012, r + 0.012, (5, 5, 8, 255))
    for i, (u, v) in enumerate(caminho):
        r = raio0 + (raio1 - raio0) * i / max(n - 1, 1)
        G.elipse(d, u, v, r, r, cor_escuro)
    for i, (u, v) in enumerate(caminho):
        r = raio0 + (raio1 - raio0) * i / max(n - 1, 1)
        G.elipse(d, u - r * 0.25, v - r * 0.25, r * 0.6, r * 0.6, cor_claro)
    if escamas:
        for i in range(0, n, 3):
            u, v = caminho[i]
            r = raio0 + (raio1 - raio0) * i / max(n - 1, 1)
            d.arc([P(u - r * 0.7, v - r * 0.5), P(u + r * 0.7, v + r * 0.9)], 200, 340, fill=(0, 0, 0, 120), width=8)
    img.alpha_composite(c.filter(ImageFilter.GaussianBlur(2)))


def bezier3(p0, p1, p2, p3, n=60):
    out = []
    for i in range(n + 1):
        t = i / n
        a = (1 - t) ** 3
        b = 3 * (1 - t) ** 2 * t
        c = 3 * (1 - t) * t * t
        e = t ** 3
        out.append((a * p0[0] + b * p1[0] + c * p2[0] + e * p3[0], a * p0[1] + b * p1[1] + c * p2[1] + e * p3[1]))
    return out


def presas(d, pts, cor=(250, 248, 230, 255), sombra=(160, 150, 120, 255)):
    """dentes/presas: lista de (u, v, larg, comp, para_baixo)"""
    for u, v, w, l, baixo in pts:
        s = 1 if baixo else -1
        G.poligono(d, [(u - w, v), (u + w, v), (u + w * 0.15, v + s * l)], cor, (5, 5, 8, 255), 8)
        G.poligono(d, [(u + w * 0.2, v), (u + w, v), (u + w * 0.15, v + s * l)], sombra)


def texto_cromado(img, texto, cu, cv, tam, inclina=-0.25, cor_borda=(30, 200, 230, 255)):
    from PIL import ImageFont
    fonte = ImageFont.truetype("/usr/share/fonts/truetype/dejavu/DejaVuSans-Bold.ttf", int(tam * N))
    c = G.camada()
    d = ImageDraw.Draw(c)
    bb = d.textbbox((0, 0), texto, font=fonte)
    w, h = bb[2] - bb[0], bb[3] - bb[1]
    d.text((cu * N - w / 2, cv * N - h / 2), texto, font=fonte, fill=(255, 255, 255, 255))
    # cromado: degradê vertical prata com faixa escura no meio
    alfa = c.split()[3]
    yy = np.mgrid[0:N, 0:N][0] / N
    t = np.clip((yy - (cv - tam * 0.45)) / (tam * 0.9), 0, 1)
    cromo = np.zeros((N, N, 4), np.float32)
    perfil = np.interp(t, [0, 0.45, 0.5, 0.55, 1], [250, 200, 90, 220, 140])
    for k in range(3):
        cromo[:, :, k] = perfil
    cromo[:, :, 3] = np.asarray(alfa)
    ci = Image.fromarray(cromo.astype(np.uint8))
    # inclina (itálico)
    ci = ci.transform((N, N), Image.AFFINE, (1, inclina, -inclina * cv * N, 0, 1, 0), resample=Image.BICUBIC)
    borda = ci.split()[3].filter(ImageFilter.MaxFilter(25))
    glow = Image.new("RGBA", (N, N), cor_borda)
    gl = G.camada()
    gl.paste(glow, (0, 0), borda)
    img.alpha_composite(gl.filter(ImageFilter.GaussianBlur(18)))
    preto = G.camada()
    preto.paste(Image.new("RGBA", (N, N), (5, 5, 8, 255)), (0, 0), ci.split()[3].filter(ImageFilter.MaxFilter(13)))
    img.alpha_composite(preto)
    img.alpha_composite(ci)


# ---------------- os temas ----------------

NEON_ROSA = [(0.0, (90, 0, 90)), (0.25, (255, 40, 200)), (0.5, (255, 240, 40)), (0.7, (60, 255, 90)), (0.85, (255, 60, 220)), (1.0, (40, 0, 60))]
NEON_DRAGAO = [(0.0, (60, 0, 120)), (0.3, (200, 40, 255)), (0.5, (40, 255, 120)), (0.7, (255, 230, 40)), (0.85, (255, 80, 200)), (1.0, (30, 0, 80))]
CIANO_ESCURO = [(0.0, (3, 6, 12)), (0.45, (5, 15, 25)), (0.6, (20, 180, 220)), (0.7, (5, 30, 45)), (1.0, (2, 4, 8))]
ABOBORA = [(0.0, (40, 0, 60)), (0.3, (140, 30, 200)), (0.5, (255, 140, 20)), (0.7, (255, 220, 60)), (0.85, (180, 40, 220)), (1.0, (20, 0, 40))]
CEU = [(0.0, (190, 235, 255)), (0.4, (120, 210, 240)), (0.6, (250, 255, 255)), (0.8, (60, 170, 220)), (1.0, (230, 250, 255))]
FOGO = [(0.0, (40, 0, 0)), (0.3, (200, 20, 0)), (0.55, (255, 140, 0)), (0.75, (255, 240, 120)), (1.0, (60, 0, 0))]
TOXICO = [(0.0, (0, 20, 0)), (0.35, (40, 200, 40)), (0.55, (200, 255, 60)), (0.75, (20, 90, 20)), (1.0, (0, 10, 0))]
GALAXIA = [(0.0, (5, 0, 20)), (0.3, (60, 20, 140)), (0.5, (20, 120, 255)), (0.65, (255, 80, 220)), (0.8, (40, 0, 90)), (1.0, (5, 0, 15))]
OCEANO = [(0.0, (0, 10, 30)), (0.35, (0, 80, 140)), (0.55, (0, 200, 200)), (0.75, (10, 40, 90)), (1.0, (0, 5, 20))]


def caveira_em_chamas():
    img = fundo_psicodelico(7, NEON_ROSA, 0.7)
    cranio = lambda d: (G.elipse(d, 0.5, 0.30, 0.25, 0.22, (240, 60, 210, 255)),
                        G.poligono(d, G.curva((0.30, 0.38), (0.5, 0.72), (0.70, 0.38), 30), (240, 60, 210, 255)))

    def desenho(d):
        G.elipse(d, 0.5, 0.30, 0.25, 0.22, (245, 70, 215, 255))
        G.poligono(d, [(0.29, 0.36), (0.71, 0.36), (0.64, 0.60), (0.36, 0.60)], (245, 70, 215, 255))
        # órbitas
        for s in (-1, 1):
            G.poligono(d, G.curva((0.5 + s * 0.03, 0.27), (0.5 + s * 0.20, 0.18), (0.5 + s * 0.22, 0.33), 20) + G.curva((0.5 + s * 0.22, 0.33), (0.5 + s * 0.12, 0.40), (0.5 + s * 0.03, 0.27), 20), (15, 5, 20, 255))
        # nariz
        G.poligono(d, [(0.5, 0.38), (0.465, 0.45), (0.535, 0.45)], (15, 5, 20, 255))
        # boca aberta
        G.poligono(d, G.curva((0.34, 0.49), (0.5, 0.46), (0.66, 0.49), 20) + G.curva((0.66, 0.49), (0.5, 0.70), (0.34, 0.49), 20), (40, 0, 40, 255))
    contorno_preto(img, desenho, 12)
    sombreado(img, cranio, (0.45, 0.25), 0.35, (255, 230, 120), (60, 0, 80), 0.6)
    d = ImageDraw.Draw(img)
    presas(d, [(0.36 + k * 0.04, 0.495, 0.018, 0.07 if k in (1, 6) else 0.045, True) for k in range(8)])
    presas(d, [(0.39 + k * 0.044, 0.655, 0.016, 0.05 if k in (0, 5) else 0.035, False) for k in range(6)])

    def olhos(dd, cor):
        for s in (-1, 1):
            G.elipse(dd, 0.5 + s * 0.13, 0.30, 0.055, 0.045, cor)
    neon(img, olhos, (120, 255, 60, 255), 35, 1.6)
    d = ImageDraw.Draw(img)
    for s in (-1, 1):
        G.elipse(d, 0.5 + s * 0.13, 0.30, 0.03, 0.025, (255, 255, 120, 255))
    G.plastico(img, 0.9)
    G.salvar("caveira_em_chamas", img)


def serpente_neon():
    img = fundo_psicodelico(19, NEON_DRAGAO, 0.65)
    corpo = bezier3((0.85, 0.95), (0.05, 0.85), (0.95, 0.45), (0.38, 0.33), 90)
    tubo(img, corpo, 0.05, 0.075, (255, 240, 60, 255), (220, 120, 0, 255), True, True)
    d = ImageDraw.Draw(img)
    # cabeça (por cima), boca aberta com presas
    def cabeca(dd):
        G.poligono(dd, G.curva((0.22, 0.30), (0.30, 0.10), (0.52, 0.22), 24) + G.curva((0.52, 0.22), (0.56, 0.30), (0.46, 0.34), 10) + [(0.30, 0.36)], (60, 200, 80, 255))
        G.poligono(dd, [(0.24, 0.36), (0.46, 0.36), (0.40, 0.48), (0.26, 0.44)], (50, 160, 70, 255))
        G.poligono(dd, [(0.27, 0.355), (0.45, 0.355), (0.40, 0.44), (0.28, 0.42)], (150, 0, 60, 255))
    contorno_preto(img, cabeca, 12)
    sombreado(img, cabeca, (0.36, 0.2), 0.25, (220, 255, 120), (0, 60, 40), 0.6)
    d = ImageDraw.Draw(img)
    presas(d, [(0.30, 0.355, 0.015, 0.075, True), (0.43, 0.355, 0.015, 0.07, True), (0.33, 0.44, 0.012, 0.04, False)])

    def olho(dd, cor):
        G.elipse(dd, 0.40, 0.235, 0.04, 0.025, cor)
    neon(img, olho, (255, 60, 40, 255), 25, 1.6)
    d = ImageDraw.Draw(img)
    G.elipse(d, 0.40, 0.235, 0.008, 0.022, (10, 0, 0, 255))
    # língua bifurcada
    d.line([P(0.24, 0.42), P(0.12, 0.46), P(0.08, 0.43)], fill=(255, 40, 90, 255), width=16)
    d.line([P(0.12, 0.46), P(0.09, 0.50)], fill=(255, 40, 90, 255), width=16)
    G.plastico(img, 0.9)
    G.salvar("serpente_neon", img)


def palhaco_sinistro():
    img = fundo_psicodelico(33, CIANO_ESCURO, 0.4)
    cx, cy, rx, ry = 0.5, 0.33, 0.21, 0.24

    def cabelo(dd, cor):
        for k in range(18):
            a = math.pi * (-0.15 + 1.3 * k / 17)
            r0 = 0.17
            r1 = 0.36 + 0.06 * math.sin(k * 2.3)
            G.poligono(dd, [(cx - math.cos(a) * r0, cy - math.sin(a) * r0 * 1.1), (cx - math.cos(a + 0.08) * r1, cy - math.sin(a + 0.08) * r1 * 0.9),
                            (cx - math.cos(a + 0.22) * (r0 + 0.02), cy - math.sin(a + 0.22) * r0 * 1.1)], cor)
    neon(img, cabelo, (40, 230, 255, 255), 35, 1.6)

    def rosto(dd):
        G.elipse(dd, cx, cy, rx, ry, (245, 245, 250, 255))
    contorno_preto(img, rosto, 14)
    sombreado(img, rosto, (0.45, 0.25), 0.30, (255, 255, 255), (110, 130, 170), 0.55)
    d = ImageDraw.Draw(img)
    for s_ in (-1, 1):
        G.poligono(d, [(cx + s_ * 0.04, 0.28), (cx + s_ * 0.17, 0.20), (cx + s_ * 0.18, 0.32), (cx + s_ * 0.07, 0.32)], (20, 140, 170, 255))
        G.olho_bravo(d, cx + s_ * 0.10, 0.285, s_, (255, 255, 255, 255), (220, 20, 30, 255), 0.055)
    G.elipse(d, cx, 0.38, 0.055, 0.045, (230, 20, 30, 255))
    G.elipse(d, cx - 0.015, 0.365, 0.016, 0.013, (255, 180, 180, 255))
    G.sorriso_dentes(d, 0.45, 0.17, 0.12, (120, 0, 10, 255), (250, 240, 200, 255), 10, (220, 20, 30, 255))
    coroa = [(0.38, 0.70), (0.62, 0.70), (0.66, 0.58), (0.58, 0.64), (0.5, 0.55), (0.42, 0.64), (0.34, 0.58)]

    def cor_(dd):
        G.poligono(dd, coroa, (255, 200, 40, 255))
    contorno_preto(img, cor_, 10)
    sombreado(img, cor_, (0.5, 0.6), 0.15, (255, 255, 200), (140, 80, 0), 0.6)
    d = ImageDraw.Draw(img)
    for u, v in ((0.34, 0.58), (0.5, 0.55), (0.66, 0.58)):
        G.elipse(d, u, v, 0.013, 0.013, (40, 230, 255, 255))
    G.plastico(img, 0.9)
    G.salvar("palhaco_sinistro", img)


def abobora_mistica():
    img = fundo_psicodelico(51, ABOBORA, 0.6)

    def gomos(dd):
        for k, (u, ru) in enumerate(((0.32, 0.12), (0.68, 0.12), (0.42, 0.13), (0.58, 0.13), (0.5, 0.13))):
            G.elipse(dd, u, 0.40, ru, 0.20, (255, 130, 20, 255) if k < 4 else (255, 150, 30, 255))
        G.poligono(dd, [(0.47, 0.20), (0.53, 0.20), (0.56, 0.10), (0.50, 0.12)], (60, 130, 40, 255))
    contorno_preto(img, gomos, 12)
    sombreado(img, gomos, (0.45, 0.33), 0.32, (255, 230, 150), (120, 20, 0), 0.65)

    def cara(dd, cor):
        for s in (-1, 1):
            G.poligono(dd, [(0.5 + s * 0.05, 0.37), (0.5 + s * 0.16, 0.37), (0.5 + s * 0.11, 0.29)], cor)
        G.poligono(dd, [(0.5, 0.40), (0.47, 0.45), (0.53, 0.45)], cor)
        boca = G.curva((0.33, 0.47), (0.5, 0.62), (0.67, 0.47), 30)
        G.poligono(dd, boca + [(0.6, 0.50), (0.55, 0.53), (0.5, 0.505), (0.45, 0.53), (0.4, 0.50)], cor)
    neon(img, cara, (255, 240, 120, 255), 30, 1.7)
    G.plastico(img, 0.9)
    G.salvar("abobora_mistica", img)


def asas_do_vento():
    img = fundo_psicodelico(64, CEU, 0.35, 5.0)

    def asa(dd, s):
        for k in range(6):
            G.poligono(dd, [(0.5 + s * 0.04, 0.24 + k * 0.025), (0.5 + s * (0.40 - k * 0.04), 0.10 + k * 0.05), (0.5 + s * (0.34 - k * 0.04), 0.20 + k * 0.05)], (250, 250, 255, 255))

    def asas(dd):
        asa(dd, -1)
        asa(dd, 1)
    contorno_preto(img, asas, 9)
    sombreado(img, asas, (0.5, 0.2), 0.45, (255, 255, 255), (120, 160, 200), 0.5)

    def bastao(dd):
        dd.line([P(0.5, 0.10), P(0.5, 0.78)], fill=(255, 200, 40, 255), width=46)
        G.elipse(dd, 0.5, 0.10, 0.04, 0.04, (255, 210, 60, 255))
    contorno_preto(img, bastao, 10)
    sombreado(img, bastao, (0.48, 0.3), 0.5, (255, 255, 200), (150, 90, 0), 0.5)
    # duas serpentes entrelaçadas
    for fase, cor in ((0.0, (60, 200, 120, 255)), (math.pi, (40, 160, 220, 255))):
        cam = [(0.5 + 0.09 * math.sin(fase + t * 3 * math.pi), 0.22 + t * 0.52) for t in np.linspace(0, 1, 70)]
        tubo(img, cam, 0.018, 0.018, (200, 255, 220, 255), cor, True)
    G.plastico(img, 1.0)
    G.salvar("asas_do_vento", img)


def lobo_da_lua():
    img = G.novo()
    G.degrade_v(img, (20, 10, 60), (80, 20, 120))

    def lua(dd, cor):
        G.elipse(dd, 0.5, 0.30, 0.25, 0.25, cor)
    neon(img, lua, (255, 240, 200, 255), 60, 1.2)
    d = ImageDraw.Draw(img)
    for k in range(9):
        G.elipse(d, 0.4 + 0.2 * rng.random(), 0.2 + 0.2 * rng.random(), 0.03 * rng.random() + 0.01, 0.02, (230, 220, 190, 255))
    # lobo uivando (silhueta) num morro
    # lobo sentado de perfil, focinho para cima (uivando)
    lobo = [(0.30, 0.62), (0.33, 0.50), (0.36, 0.42), (0.40, 0.36), (0.42, 0.30), (0.40, 0.25), (0.43, 0.22),
            (0.47, 0.16), (0.49, 0.10), (0.51, 0.12), (0.50, 0.17), (0.56, 0.12), (0.62, 0.08), (0.63, 0.10),
            (0.58, 0.16), (0.55, 0.21), (0.54, 0.27), (0.56, 0.34), (0.58, 0.42), (0.64, 0.48), (0.68, 0.56),
            (0.74, 0.58), (0.78, 0.62)]
    G.poligono(d, lobo, (8, 5, 20, 255))
    G.poligono(d, [(0, 0.62), (0.3, 0.58), (0.6, 0.62), (1, 0.56), (1, 1), (0, 1)], (8, 5, 20, 255))

    def borda(dd, cor):
        dd.line([P(u, v) for u, v in lobo], fill=cor, width=10)
    neon(img, borda, (200, 120, 255, 255), 20, 1.4)
    G.plastico(img, 0.9)
    G.salvar("lobo_da_lua", img)


def olho_cosmico():
    img = fundo_psicodelico(77, GALAXIA, 0.5)

    def branco(dd):
        G.poligono(dd, G.curva((0.12, 0.34), (0.5, 0.02), (0.88, 0.34), 40) + G.curva((0.88, 0.34), (0.5, 0.66), (0.12, 0.34), 40), (245, 245, 255, 255))
    contorno_preto(img, branco, 14)
    sombreado(img, branco, (0.5, 0.34), 0.42, (255, 255, 255), (120, 100, 160), 0.55)
    # íris de galáxia
    iris = G.camada()
    di = ImageDraw.Draw(iris)
    G.elipse(di, 0.5, 0.34, 0.15, 0.15, (255, 255, 255, 255))
    gal = fundo_psicodelico(88, GALAXIA, 0.2, 4.0)
    img.paste(gal, (0, 0), iris.split()[3])
    d = ImageDraw.Draw(img)
    G.elipse(d, 0.5, 0.34, 0.15, 0.15, None, (5, 5, 8, 255), 12)
    G.elipse(d, 0.5, 0.34, 0.06, 0.06, (5, 0, 10, 255))
    G.elipse(d, 0.47, 0.30, 0.025, 0.02, (255, 255, 255, 255))

    def raios(dd, cor):
        for k in range(12):
            a = k * math.pi / 6
            dd.line([P(0.5 + 0.38 * math.cos(a), 0.34 + 0.32 * math.sin(a)), P(0.5 + 0.48 * math.cos(a), 0.34 + 0.42 * math.sin(a))], fill=cor, width=18)
    neon(img, raios, (255, 120, 240, 255), 20, 1.3)
    G.plastico(img, 0.9)
    G.salvar("olho_cosmico", img)


def coroa_cromada():
    img = fundo_psicodelico(91, CIANO_ESCURO, 0.4)
    coroa = [(0.30, 0.40), (0.70, 0.40), (0.76, 0.18), (0.62, 0.28), (0.5, 0.10), (0.38, 0.28), (0.24, 0.18)]

    def cor_(dd):
        G.poligono(dd, coroa, (255, 200, 40, 255))
    contorno_preto(img, cor_, 12)
    sombreado(img, cor_, (0.5, 0.25), 0.3, (255, 255, 210), (150, 80, 0), 0.65)
    d = ImageDraw.Draw(img)
    for u, v in ((0.24, 0.18), (0.5, 0.10), (0.76, 0.18)):
        G.elipse(d, u, v, 0.022, 0.022, (40, 230, 255, 255), (5, 5, 8, 255), 6)
    texto_cromado(img, "PIPA", 0.5, 0.52, 0.17, -0.2)
    texto_cromado(img, "BRASIL", 0.5, 0.68, 0.11, -0.2, (255, 210, 40, 255))
    G.plastico(img, 0.9)
    G.salvar("coroa_cromada", img)


def polvo_abissal():
    img = fundo_psicodelico(105, OCEANO, 0.5)
    for k in range(6):
        a = math.pi * (0.15 + 0.7 * k / 5)
        p0 = (0.5 + 0.08 * math.cos(a), 0.38)
        p3 = (0.5 + 0.48 * math.cos(a), 0.75 + 0.15 * math.sin(k))
        cam = bezier3(p0, (p0[0] + 0.1 * math.cos(a), 0.55), (p3[0] - 0.15 * math.cos(a), 0.62), p3, 50)
        tubo(img, cam, 0.045, 0.012, (255, 140, 200, 255), (170, 30, 120, 255), True)

    def cabeca(dd):
        G.elipse(dd, 0.5, 0.25, 0.17, 0.19, (220, 60, 150, 255))
    contorno_preto(img, cabeca, 12)
    sombreado(img, cabeca, (0.45, 0.18), 0.25, (255, 200, 230), (90, 0, 60), 0.6)
    d = ImageDraw.Draw(img)
    for s in (-1, 1):
        G.olho_bravo(d, 0.5 + s * 0.07, 0.30, s, (255, 240, 120, 255), (20, 0, 0, 255), 0.045)
    G.plastico(img, 0.9)
    G.salvar("polvo_abissal", img)


def fenix_de_fogo():
    img = fundo_psicodelico(117, FOGO, 0.55)

    def asas(dd, cor):
        for s in (-1, 1):
            for k in range(7):
                G.poligono(dd, [(0.5, 0.36), (0.5 + s * (0.12 + k * 0.05), 0.08 + k * 0.035), (0.5 + s * (0.10 + k * 0.05), 0.20 + k * 0.05)], cor)
    neon(img, asas, (255, 200, 40, 255), 30, 1.3)

    def corpo(dd):
        G.elipse(dd, 0.5, 0.36, 0.06, 0.12, (255, 110, 20, 255))
        G.elipse(dd, 0.5, 0.20, 0.045, 0.045, (255, 130, 30, 255))
        G.poligono(dd, [(0.49, 0.21), (0.51, 0.21), (0.5, 0.27)], (255, 220, 60, 255))
        for k in range(5):
            G.poligono(dd, [(0.49, 0.46), (0.51, 0.46), (0.5 + (k - 2) * 0.08, 0.80)], (255, 80 + k * 30, 10, 255))
    contorno_preto(img, corpo, 10)
    sombreado(img, corpo, (0.48, 0.3), 0.3, (255, 250, 180), (120, 0, 0), 0.5)
    d = ImageDraw.Draw(img)
    G.elipse(d, 0.512, 0.195, 0.01, 0.01, (20, 0, 0, 255))
    G.plastico(img, 0.9)
    G.salvar("fenix_de_fogo", img)


def raio_toxico():
    img = fundo_psicodelico(131, TOXICO, 0.6)
    raio = [(0.56, 0.02), (0.30, 0.36), (0.47, 0.36), (0.36, 0.78), (0.72, 0.28), (0.54, 0.28), (0.66, 0.02)]

    def r_(dd, cor):
        G.poligono(dd, raio, cor)
    neon(img, r_, (220, 255, 60, 255), 45, 1.6)

    def r2(dd):
        G.poligono(dd, raio, (240, 255, 120, 255))
    contorno_preto(img, r2, 12)
    G.plastico(img, 1.0)
    G.salvar("raio_toxico", img)


TEMAS = (caveira_em_chamas, serpente_neon, palhaco_sinistro, abobora_mistica, asas_do_vento, lobo_da_lua,
         olho_cosmico, coroa_cromada, polvo_abissal, fenix_de_fogo, raio_toxico)

if __name__ == "__main__" and "laterais" not in sys.argv[1:]:
    so = sys.argv[1:]
    for f in TEMAS:
        if not so or f.__name__ in so:
            f()


# ---------------- D-204: laterais das carretilhas ----------------
# Disco estampado com o anel de furos (transparentes) e aro de metal nos furos,
# como as carretilhas impressas. 512 px, fundo fora do disco transparente.

OUT_CARR = os.path.join(os.path.dirname(__file__), "..", "..", "assets", "carretilhas")


def _lateral(nome, img):
    yy, xx = np.mgrid[0:N, 0:N] / N
    r = np.hypot(xx - 0.5, yy - 0.5)
    alfa = np.where(r <= 0.497, 255, 0).astype(np.uint8)
    d = ImageDraw.Draw(img)
    # aro de fora e cubo do meio
    G.elipse(d, 0.5, 0.5, 0.49, 0.49, None, (40, 40, 48, 255), 26)
    G.elipse(d, 0.5, 0.5, 0.075, 0.075, (200, 200, 210, 255), (40, 40, 48, 255), 14)
    G.elipse(d, 0.5, 0.5, 0.025, 0.025, (60, 60, 70, 255))
    # D-213: como as carretilhas de verdade (vídeos do Lucas): mais furos, um
    # anel de fora com 16 furos menores e um de dentro com 8 pequenos
    for k in range(16):
        a = k * math.pi / 8
        cu, cv = 0.5 + 0.415 * math.cos(a), 0.5 + 0.415 * math.sin(a)
        G.elipse(d, cu, cv, 0.04, 0.04, None, (215, 215, 225, 255), 12)
        alfa[np.hypot(xx - cu, yy - cv) < 0.034] = 0
    for k in range(8):
        a = k * math.pi / 4
        cu, cv = 0.5 + 0.175 * math.cos(a), 0.5 + 0.175 * math.sin(a)
        G.elipse(d, cu, cv, 0.035, 0.035, None, (215, 215, 225, 255), 10)
        alfa[np.hypot(xx - cu, yy - cv) < 0.029] = 0
    # anel do meio: 8 furos grandes com aro de metal (o dedo vai num deles)
    for k in range(8):
        a = k * math.pi / 4 + math.pi / 8
        cu, cv = 0.5 + 0.31 * math.cos(a), 0.5 + 0.31 * math.sin(a)
        G.elipse(d, cu, cv, 0.07, 0.07, None, (215, 215, 225, 255), 20)
        rr = np.hypot(xx - cu, yy - cv)
        alfa[rr < 0.062] = 0
    arr = np.array(img.convert("RGBA"))
    arr[:, :, 3] = alfa
    out = Image.fromarray(arr).resize((512, 512), Image.LANCZOS)
    os.makedirs(OUT_CARR, exist_ok=True)
    out.save(os.path.join(OUT_CARR, nome + ".png"), optimize=True)
    print("ok", nome)


def laterais():
    # 0 galáxia com estrela
    img = fundo_psicodelico(201, GALAXIA, 0.4)
    d = ImageDraw.Draw(img)

    def estrela(dd, cor):
        pts = []
        for k in range(10):
            r = 0.22 if k % 2 == 0 else 0.09
            a = -math.pi / 2 + k * math.pi / 5
            pts.append((0.5 + r * math.cos(a), 0.5 + r * math.sin(a)))
        G.poligono(dd, pts, cor)
    neon(img, estrela, (255, 230, 120, 255), 30, 1.4)
    _lateral("lateral_0", img)
    # 1 chamas vermelhas e pretas
    _lateral("lateral_1", fundo_psicodelico(202, FOGO, 0.6))
    # 2 caveira neon rosa
    img = fundo_psicodelico(203, NEON_ROSA, 0.6)

    def cav(dd):
        G.elipse(dd, 0.5, 0.45, 0.2, 0.18, (245, 245, 250, 255))
        G.poligono(dd, [(0.38, 0.5), (0.62, 0.5), (0.58, 0.66), (0.42, 0.66)], (245, 245, 250, 255))
        for s in (-1, 1):
            G.elipse(dd, 0.5 + s * 0.08, 0.45, 0.05, 0.05, (10, 10, 15, 255))
        G.poligono(dd, [(0.5, 0.5), (0.48, 0.55), (0.52, 0.55)], (10, 10, 15, 255))
    contorno_preto(img, cav, 10)
    _lateral("lateral_2", img)
    # 3 tóxico com raio
    img = fundo_psicodelico(204, TOXICO, 0.5)

    def raio(dd, cor):
        G.poligono(dd, [(0.54, 0.22), (0.40, 0.52), (0.50, 0.52), (0.44, 0.78), (0.62, 0.46), (0.52, 0.46), (0.60, 0.22)], cor)
    neon(img, raio, (230, 255, 80, 255), 30, 1.5)
    _lateral("lateral_3", img)
    # 4 oceano com olho
    img = fundo_psicodelico(205, OCEANO, 0.5)
    d = ImageDraw.Draw(img)
    G.elipse(d, 0.5, 0.5, 0.16, 0.10, (245, 245, 255, 255), (5, 5, 8, 255), 10)
    G.elipse(d, 0.5, 0.5, 0.07, 0.07, (40, 200, 220, 255))
    G.elipse(d, 0.5, 0.5, 0.03, 0.03, (5, 5, 10, 255))
    _lateral("lateral_4", img)
    # a linha enrolada agora é desenhada pelo shader linha_enrolada.gdshader (D-209)


if __name__ == "__main__" and "laterais" in sys.argv[1:]:
    laterais()
