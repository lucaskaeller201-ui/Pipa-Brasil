#!/usr/bin/env python3
"""D-203: estampas novas das pipas, desenhadas aqui (CC0, desenhos nossos:
nenhum personagem, marca ou bandeira de verdade). Inspiradas no estilo das
pipas de plástico impressas que o Lucas mostrou: rostos de monstro com olhos
brilhando e sorriso de dentes, estrelas, xis, bolinhas, losangos.

Desenho vetorial em 2048 px reduzido para 1024 px (bordas lisas, sem
"pixel"), com degradês e brilho de plástico por cima.

Coordenadas: u (0 esquerda → 1 direita) e v (0 = onde o papel começa em cima
→ 1 = ponta de baixo). No formato da pipa nova (m = [80, 64, 60, 18, 30, 32])
o papel é quase um retângulo até v ≈ 0,48 e um triângulo até a ponta.

Rode: python3 tools/estampas/gerar_estampas.py  → assets/pipas/*.png
"""
import math
import os

import numpy as np
from PIL import Image, ImageDraw, ImageFilter

N = 2048          # desenha grande
SAIDA = 1024      # e reduz (borda lisa)
OUT = os.path.join(os.path.dirname(__file__), "..", "..", "assets", "pipas")
V_CAIXA = 30.0 / 62.0   # onde a vareta de baixo cruza (fim da "caixa")


def P(u, v):
    return (u * N, v * N)


def novo(cor=(0, 0, 0)):
    return Image.new("RGBA", (N, N), cor + (255,))


def degrade_v(img, c0, c1, v0=0.0, v1=1.0):
    a = np.zeros((N, N, 4), np.float32)
    t = np.clip((np.arange(N) / N - v0) / max(v1 - v0, 1e-6), 0, 1)[:, None]
    for k in range(3):
        a[:, :, k] = c0[k] * (1 - t) + c1[k] * t
    a[:, :, 3] = 255
    img.alpha_composite(Image.fromarray(a.astype(np.uint8), "RGBA"))


def degrade_radial(img, centro, raio, c0, c1):
    yy, xx = np.mgrid[0:N, 0:N] / N
    d = np.clip(np.hypot(xx - centro[0], yy - centro[1]) / raio, 0, 1)[..., None]
    a = np.zeros((N, N, 4), np.float32)
    for k in range(3):
        a[:, :, k] = (c0[k] * (1 - d) + c1[k] * d)[..., 0]
    a[:, :, 3] = 255
    img.alpha_composite(Image.fromarray(a.astype(np.uint8), "RGBA"))


def camada():
    return Image.new("RGBA", (N, N), (0, 0, 0, 0))


def brilho(img, cor, desenho, raio=40, forca=1.0):
    """brilho neon: desenha numa camada, borra e soma por baixo"""
    c = camada()
    desenho(ImageDraw.Draw(c), cor)
    g = c.filter(ImageFilter.GaussianBlur(raio))
    arr = np.array(g).astype(np.float32)
    arr[:, :, 3] = np.clip(arr[:, :, 3] * forca, 0, 255)
    img.alpha_composite(Image.fromarray(arr.astype(np.uint8)))
    img.alpha_composite(c)


def poligono(d, pts, cor, contorno=None, larg=0):
    d.polygon([P(u, v) for u, v in pts], fill=cor, outline=contorno, width=larg)


def elipse(d, cu, cv, ru, rv, cor, contorno=None, larg=0):
    d.ellipse([P(cu - ru, cv - rv), P(cu + ru, cv + rv)], fill=cor, outline=contorno, width=larg)


def curva(p0, p1, p2, n=24):
    """bezier quadrática (lista de pontos u, v)"""
    out = []
    for i in range(n + 1):
        t = i / n
        out.append(((1 - t) ** 2 * p0[0] + 2 * (1 - t) * t * p1[0] + t * t * p2[0],
                    (1 - t) ** 2 * p0[1] + 2 * (1 - t) * t * p1[1] + t * t * p2[1]))
    return out


def plastico(img, forca=1.0):
    """brilho de plástico: faixa diagonal clara, reflexo no alto e vinheta"""
    yy, xx = np.mgrid[0:N, 0:N] / N
    faixa = np.exp(-((xx * 0.8 + yy - 0.55) / 0.12) ** 2) * 0.22
    faixa += np.exp(-((xx * 0.8 + yy - 0.85) / 0.04) ** 2) * 0.10
    alto = np.exp(-(((xx - 0.3) / 0.35) ** 2 + ((yy - 0.08) / 0.12) ** 2)) * 0.18
    a = np.clip((faixa + alto) * forca, 0, 1)
    luz = np.zeros((N, N, 4), np.uint8)
    luz[:, :, :3] = 255
    luz[:, :, 3] = (a * 255).astype(np.uint8)
    img.alpha_composite(Image.fromarray(luz, "RGBA"))
    vin = np.clip((np.hypot(xx - 0.5, (yy - 0.42) * 0.9) - 0.45) / 0.4, 0, 1) * 0.35
    esc = np.zeros((N, N, 4), np.uint8)
    esc[:, :, 3] = (vin * 255).astype(np.uint8)
    img.alpha_composite(Image.fromarray(esc, "RGBA"))


def salvar(nome, img):
    os.makedirs(OUT, exist_ok=True)
    img = img.convert("RGB").resize((SAIDA, SAIDA), Image.LANCZOS)
    img.save(os.path.join(OUT, nome + ".png"), optimize=True)
    # miniatura para as telas de escolha: já recortada no formato do papel
    # (fundo transparente), 256 px
    M = 256
    mini = img.resize((M, M), Image.LANCZOS).convert("RGBA")
    masc = Image.new("L", (M * 4, M * 4), 0)
    larg_inf = 60.0 / 64.0
    ImageDraw.Draw(masc).polygon([(0, 0), (M * 4, 0), (M * 4 * (0.5 + larg_inf / 2), V_CAIXA * M * 4),
                                  (M * 2, M * 4), (M * 4 * (0.5 - larg_inf / 2), V_CAIXA * M * 4)], fill=255)
    mini.putalpha(masc.resize((M, M), Image.LANCZOS))
    os.makedirs(os.path.join(OUT, "miniaturas"), exist_ok=True)
    mini.save(os.path.join(OUT, "miniaturas", nome + ".png"), optimize=True)
    print("ok", nome)


# ---------------- pedaços de rosto ----------------

def olho_bravo(d, cu, cv, lado, cor_olho, cor_iris, tam=0.11):
    """olho bravo: amêndoa inclinada para o meio, íris e brilho"""
    s = lado   # +1 olho direito, -1 esquerdo
    pts = []
    pts += curva((cu - s * tam * 1.1, cv - tam * 0.15), (cu - s * tam * 0.1, cv - tam * 1.05), (cu + s * tam * 1.15, cv + tam * 0.35))
    pts += curva((cu + s * tam * 1.15, cv + tam * 0.35), (cu - s * tam * 0.1, cv + tam * 0.85), (cu - s * tam * 1.1, cv - tam * 0.15))
    poligono(d, pts, cor_olho)
    elipse(d, cu + s * tam * 0.15, cv + tam * 0.12, tam * 0.36, tam * 0.4, cor_iris)
    elipse(d, cu + s * tam * 0.15, cv + tam * 0.12, tam * 0.14, tam * 0.2, (10, 10, 10, 255))
    elipse(d, cu + s * tam * 0.02, cv - tam * 0.02, tam * 0.07, tam * 0.07, (255, 255, 255, 255))


def sorriso_dentes(d, cv, larg, alt, cor_boca, cor_dente, n=9, cor_contorno=None):
    """sorriso largo em meia-lua cheio de dentes pontudos"""
    topo = curva((0.5 - larg, cv - alt * 0.25), (0.5, cv + alt * 0.35), (0.5 + larg, cv - alt * 0.25), 40)
    baixo = curva((0.5 + larg, cv - alt * 0.25), (0.5, cv + alt * 1.25), (0.5 - larg, cv - alt * 0.25), 40)
    poligono(d, topo + baixo, cor_boca, cor_contorno, 18 if cor_contorno else 0)
    # dentes de cima (apontando para baixo) e de baixo (para cima)
    for k in range(n):
        t0 = k / n
        t1 = (k + 1) / n
        a = topo[int(t0 * 40)]
        b = topo[int(t1 * 40)]
        m = ((a[0] + b[0]) / 2, (a[1] + b[1]) / 2 + alt * 0.33)
        poligono(d, [a, b, m], cor_dente)
    for k in range(n - 1):
        t0 = (k + 0.5) / n
        t1 = (k + 1.5) / n
        a = baixo[40 - int(t0 * 40)]
        b = baixo[40 - int(t1 * 40)]
        m = ((a[0] + b[0]) / 2, (a[1] + b[1]) / 2 - alt * 0.3)
        poligono(d, [a, b, m], cor_dente)


# ---------------- as estampas ----------------

def sorriso_neon():
    img = novo()
    degrade_radial(img, (0.5, 0.35), 0.75, (70, 20, 110), (8, 4, 18))
    d = ImageDraw.Draw(img)
    # cabeça de bicho: orelhas pontudas em verde neon
    def cabeca(dd, cor):
        poligono(dd, [(0.12, 0.08), (0.30, 0.22), (0.12, 0.30)], cor)
        poligono(dd, [(0.88, 0.08), (0.70, 0.22), (0.88, 0.30)], cor)
    brilho(img, (90, 255, 120, 255), cabeca, 30)
    d = ImageDraw.Draw(img)

    def olhos(dd, cor):
        olho_bravo(dd, 0.33, 0.27, -1, cor, (255, 210, 0, 255), 0.12)
        olho_bravo(dd, 0.67, 0.27, 1, cor, (255, 210, 0, 255), 0.12)
    brilho(img, (240, 255, 240, 255), olhos, 25, 0.8)
    d = ImageDraw.Draw(img)
    elipse(d, 0.5, 0.42, 0.045, 0.04, (255, 40, 60, 255))
    elipse(d, 0.488, 0.41, 0.012, 0.012, (255, 200, 200, 255))
    sorriso_dentes(d, 0.50, 0.32, 0.24, (20, 5, 25, 255), (250, 230, 60, 255), 10, (90, 255, 120, 255))
    plastico(img)
    salvar("sorriso_neon", img)


def olhos_de_fogo():
    img = novo()
    degrade_v(img, (20, 30, 90), (5, 8, 30))

    def olhos(dd, cor):
        olho_bravo(dd, 0.32, 0.24, -1, cor, (255, 120, 0, 255), 0.13)
        olho_bravo(dd, 0.68, 0.24, 1, cor, (255, 120, 0, 255), 0.13)
    brilho(img, (255, 230, 120, 255), olhos, 45, 1.2)
    d = ImageDraw.Draw(img)
    elipse(d, 0.5, 0.40, 0.06, 0.055, (230, 20, 40, 255))
    elipse(d, 0.485, 0.385, 0.018, 0.016, (255, 160, 170, 255))
    # sorriso de lua com dentes grandes
    sorriso_dentes(d, 0.50, 0.35, 0.26, (10, 0, 10, 255), (255, 255, 255, 255), 8)
    plastico(img)
    salvar("olhos_de_fogo", img)


def coruja_azul():
    img = novo()
    degrade_radial(img, (0.5, 0.35), 0.8, (10, 20, 60), (2, 4, 12))

    def corpo(dd, cor):
        larg = 22
        # sobrancelhas em V (penas)
        for k in range(4):
            o = k * 0.035
            dd.line([P(0.12 + o, 0.10 + o * 0.6), P(0.47, 0.30 + o * 0.5)], fill=cor, width=larg)
            dd.line([P(0.88 - o, 0.10 + o * 0.6), P(0.53, 0.30 + o * 0.5)], fill=cor, width=larg)
        # contorno do rosto
        dd.arc([P(0.10, 0.12), P(0.90, 0.90)], 20, 160, fill=cor, width=larg)
        # bico
        poligono(dd, [(0.46, 0.36), (0.54, 0.36), (0.5, 0.52)], (255, 190, 60, 255))
    brilho(img, (60, 170, 255, 255), corpo, 35, 1.3)
    d = ImageDraw.Draw(img)
    for s in (-1, 1):
        elipse(d, 0.5 + s * 0.17, 0.33, 0.09, 0.09, (240, 245, 255, 255), (60, 170, 255, 255), 14)
        elipse(d, 0.5 + s * 0.17, 0.34, 0.05, 0.05, (220, 20, 30, 255))
        elipse(d, 0.5 + s * 0.17, 0.34, 0.02, 0.02, (10, 10, 10, 255))
    plastico(img)
    salvar("coruja_azul", img)


def caveira_bicolor():
    img = novo((245, 245, 245))
    d = ImageDraw.Draw(img)
    d.rectangle([P(0.5, 0), P(1, 1)], fill=(10, 10, 12, 255))
    cav = camada()
    dc = ImageDraw.Draw(cav)
    branco = (255, 255, 255, 255)
    # ossos cruzados
    for a in (35, -35):
        r = math.radians(a)
        cx, cy, L = 0.5, 0.45, 0.36
        dx, dy = math.cos(r) * L, math.sin(r) * L
        dc.line([P(cx - dx, cy - dy), P(cx + dx, cy + dy)], fill=branco, width=70)
        for s in (-1, 1):
            ex, ey = cx + s * dx, cy + s * dy
            elipse(dc, ex - 0.02 * math.sin(r), ey + 0.02 * math.cos(r), 0.035, 0.035, branco)
            elipse(dc, ex + 0.02 * math.sin(r), ey - 0.02 * math.cos(r), 0.035, 0.035, branco)
    # crânio
    elipse(dc, 0.5, 0.30, 0.17, 0.16, branco)
    dc.rounded_rectangle([P(0.40, 0.36), P(0.60, 0.48)], radius=60, fill=branco)
    preto = (0, 0, 0, 0)
    for s in (-1, 1):
        elipse(dc, 0.5 + s * 0.07, 0.30, 0.05, 0.055, (0, 0, 0, 255))
    poligono(dc, [(0.5, 0.35), (0.48, 0.39), (0.52, 0.39)], (0, 0, 0, 255))
    for k in range(4):
        x = 0.435 + k * 0.043
        dc.line([P(x, 0.43), P(x, 0.48)], fill=(0, 0, 0, 255), width=10)
    # inverte as cores do lado preto: onde é branco na esquerda vira preto
    arr = np.array(cav)
    base = np.array(img)
    mask = arr[:, :, 3] > 0
    claro = arr[:, :, 0] > 128
    lado_dir = np.zeros_like(mask)
    lado_dir[:, N // 2:] = True
    out = base.copy()
    out[mask & claro & ~lado_dir] = (15, 15, 18, 255)
    out[mask & claro & lado_dir] = (245, 245, 245, 255)
    out[mask & ~claro & ~lado_dir] = (245, 245, 245, 255)
    out[mask & ~claro & lado_dir] = (15, 15, 18, 255)
    img = Image.fromarray(out)
    plastico(img, 0.8)
    salvar("caveira_bicolor", img)


def estrela_raiada():
    img = novo((10, 60, 40))
    d = ImageDraw.Draw(img)
    c = (0.5, 0.40)
    for k in range(16):
        a0 = k * 2 * math.pi / 16
        a1 = (k + 1) * 2 * math.pi / 16
        cor = (20, 160, 90, 255) if k % 2 == 0 else (8, 30, 20, 255)
        poligono(d, [c, (c[0] + 2 * math.cos(a0), c[1] + 2 * math.sin(a0)), (c[0] + 2 * math.cos(a1), c[1] + 2 * math.sin(a1))], cor)

    def estrela(dd, cor):
        pts = []
        for k in range(8):
            r = 0.30 if k % 2 == 0 else 0.07
            a = -math.pi / 2 + k * math.pi / 4
            pts.append((c[0] + r * math.cos(a), c[1] + r * math.sin(a) * 1.05))
        poligono(dd, pts, cor)
    brilho(img, (255, 225, 40, 255), estrela, 40, 1.3)
    plastico(img)
    salvar("estrela_raiada", img)


def xis_tropical():
    img = novo()
    d = ImageDraw.Draw(img)
    poligono(d, [(0, 0), (1, 0), (0.5, 0.45)], (230, 30, 120, 255))
    poligono(d, [(0, 1), (1, 1), (0.5, 0.45)], (230, 30, 120, 255))
    poligono(d, [(0, 0), (0, 1), (0.5, 0.45)], (10, 150, 150, 255))
    poligono(d, [(1, 0), (1, 1), (0.5, 0.45)], (10, 150, 150, 255))
    d.line([P(-0.05, -0.05), P(1.05, 0.95)], fill=(255, 225, 40, 255), width=170)
    d.line([P(1.05, -0.05), P(-0.05, 0.95)], fill=(255, 225, 40, 255), width=170)
    plastico(img)
    salvar("xis_tropical", img)


def bolinhas_rubi():
    img = novo()
    degrade_v(img, (25, 25, 30), (5, 5, 8))
    d = ImageDraw.Draw(img)
    for i, v in enumerate((0.12, 0.30, 0.48, 0.66)):
        for u in (0.18, 0.5, 0.82):
            if v > 0.6 and abs(u - 0.5) > 0.2:
                continue
            elipse(d, u, v, 0.085, 0.085, (200, 20, 60, 255))
            elipse(d, u - 0.02, v - 0.025, 0.03, 0.025, (255, 140, 160, 255))
    plastico(img, 1.2)
    salvar("bolinhas_rubi", img)


def losangos_violeta():
    img = novo((30, 10, 60))
    d = ImageDraw.Draw(img)
    passo = 0.125
    for i in range(-10, 20):
        x = i * passo
        d.line([P(x, 0), P(x + 1.0, 1.0)], fill=(140, 60, 230, 255), width=36)
        d.line([P(x, 0), P(x - 1.0, 1.0)], fill=(140, 60, 230, 255), width=36)
        d.line([P(x + passo / 2, 0), P(x + passo / 2 + 1.0, 1.0)], fill=(230, 220, 255, 255), width=10)
        d.line([P(x + passo / 2, 0), P(x + passo / 2 - 1.0, 1.0)], fill=(230, 220, 255, 255), width=10)
    plastico(img)
    salvar("losangos_violeta", img)


def lua_magenta():
    img = novo()
    degrade_v(img, (20, 120, 220), (10, 40, 120))

    def lua(dd, cor):
        elipse(dd, 0.5, 0.36, 0.24, 0.24, cor)
    brilho(img, (230, 40, 220, 255), lua, 60, 1.4)
    plastico(img, 1.3)
    salvar("lua_magenta", img)


def mascara_oni():
    img = novo()
    degrade_radial(img, (0.5, 0.35), 0.8, (60, 10, 10), (10, 2, 2))
    d = ImageDraw.Draw(img)
    vermelho = (215, 30, 30, 255)
    escuro = (120, 10, 10, 255)
    ouro = (255, 200, 40, 255)
    # chifres
    poligono(d, [(0.28, 0.20), (0.36, 0.17), (0.20, 0.0)], (235, 225, 200, 255))
    poligono(d, [(0.72, 0.20), (0.64, 0.17), (0.80, 0.0)], (235, 225, 200, 255))
    # rosto
    pts = curva((0.18, 0.18), (0.5, 0.05), (0.82, 0.18)) + curva((0.82, 0.18), (0.92, 0.55), (0.5, 0.80)) + curva((0.5, 0.80), (0.08, 0.55), (0.18, 0.18))
    poligono(d, pts, vermelho)
    # rugas da testa
    for k in range(3):
        d.arc([P(0.38, 0.15 + k * 0.03), P(0.62, 0.25 + k * 0.03)], 200, 340, fill=escuro, width=14)
    # sobrancelhas grossas
    poligono(d, [(0.22, 0.24), (0.46, 0.30), (0.44, 0.34), (0.24, 0.29)], (40, 10, 10, 255))
    poligono(d, [(0.78, 0.24), (0.54, 0.30), (0.56, 0.34), (0.76, 0.29)], (40, 10, 10, 255))

    def olhos(dd, cor):
        olho_bravo(dd, 0.34, 0.37, -1, cor, (40, 10, 0, 255), 0.09)
        olho_bravo(dd, 0.66, 0.37, 1, cor, (40, 10, 0, 255), 0.09)
    brilho(img, ouro, olhos, 25)
    d = ImageDraw.Draw(img)
    # nariz
    poligono(d, [(0.5, 0.40), (0.44, 0.52), (0.56, 0.52)], escuro)
    # boca com presas
    boca = curva((0.30, 0.58), (0.5, 0.52), (0.70, 0.58)) + curva((0.70, 0.58), (0.5, 0.74), (0.30, 0.58))
    poligono(d, boca, (30, 0, 0, 255))
    for s in (-1, 1):
        poligono(d, [(0.5 + s * 0.13, 0.56), (0.5 + s * 0.09, 0.565), (0.5 + s * 0.12, 0.66)], (250, 245, 230, 255))
        poligono(d, [(0.5 + s * 0.06, 0.70), (0.5 + s * 0.02, 0.705), (0.5 + s * 0.045, 0.61)], (250, 245, 230, 255))
    plastico(img)
    salvar("mascara_oni", img)


def mosaico_sol():
    img = novo()
    d = ImageDraw.Draw(img)
    cores = [(255, 200, 30, 255), (20, 170, 180, 255), (230, 50, 70, 255), (40, 70, 200, 255)]
    n = 8
    for i in range(n):
        for j in range(n):
            x0, y0 = i / n, j / n
            x1, y1 = (i + 1) / n, (j + 1) / n
            a = cores[(i + j) % 4]
            b = cores[(i + 2 * j + 1) % 4]
            if (i + j) % 2 == 0:
                poligono(d, [(x0, y0), (x1, y0), (x0, y1)], a)
                poligono(d, [(x1, y0), (x1, y1), (x0, y1)], b)
            else:
                poligono(d, [(x0, y0), (x1, y0), (x1, y1)], a)
                poligono(d, [(x0, y0), (x1, y1), (x0, y1)], b)
    plastico(img)
    salvar("mosaico_sol", img)


def capuz_sombrio():
    img = novo()
    degrade_radial(img, (0.5, 0.35), 0.9, (25, 70, 30), (3, 8, 4))
    d = ImageDraw.Draw(img)
    # capuz
    pts = curva((0.12, 0.70), (0.10, 0.02), (0.5, 0.04)) + curva((0.5, 0.04), (0.90, 0.02), (0.88, 0.70))
    poligono(d, pts, (20, 120, 50, 255))
    pts2 = curva((0.24, 0.66), (0.24, 0.16), (0.5, 0.15)) + curva((0.5, 0.15), (0.76, 0.16), (0.76, 0.66))
    poligono(d, pts2, (5, 10, 5, 255))

    def olhos(dd, cor):
        olho_bravo(dd, 0.40, 0.33, -1, cor, (255, 255, 255, 255), 0.07)
        olho_bravo(dd, 0.60, 0.33, 1, cor, (255, 255, 255, 255), 0.07)
    brilho(img, (140, 255, 120, 255), olhos, 30, 1.3)
    d = ImageDraw.Draw(img)
    elipse(d, 0.5, 0.42, 0.03, 0.03, (230, 30, 40, 255))
    sorriso_dentes(d, 0.49, 0.18, 0.14, (5, 10, 5, 255), (240, 255, 230, 255), 8)
    plastico(img)
    salvar("capuz_sombrio", img)


if __name__ == "__main__":
    for f in (sorriso_neon, olhos_de_fogo, coruja_azul, caveira_bicolor, estrela_raiada, xis_tropical,
              bolinhas_rubi, losangos_violeta, lua_magenta, mascara_oni, mosaico_sol, capuz_sombrio):
        f()
