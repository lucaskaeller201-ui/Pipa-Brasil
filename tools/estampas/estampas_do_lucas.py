#!/usr/bin/env python3
"""D-205: pipas com as estampas que o Lucas gerou com IA e mandou (duas
imagens com várias pipas cada). Este script recorta cada pipa, endireita e
encaixa no formato do papel da pipa do jogo (u 0..1, v 0..1; caixa até
V_CAIXA e triângulo até a ponta), e grava em assets/pipas/ com a miniatura.

As imagens de origem não ficam no repositório (só o resultado).
O Coringa (personagem com direitos autorais da DC) não entra.

Rode:
  python3 tools/estampas/estampas_do_lucas.py FOTOS.png ESCUDOS.png
  (FOTOS: as 6 pipas no céu; ESCUDOS: as 8 pipas no fundo preto)
"""
import os
import sys

import cv2
import numpy as np
from PIL import Image

sys.path.insert(0, os.path.dirname(__file__))
from gerar_estampas import salvar, V_CAIXA  # noqa: E402

N = 1024
FAIXA_Y = 994   # a faixa com as pipas começa aqui nas duas capturas de tela

# Pipas no céu (foto): cantos na faixa (x, y): topo esq., topo dir., ombro
# dir., ponta, ombro esq.
FOTOS = [
    ("leao_coroado", [(2, 113), (330, 2), (440, 243), (232, 446), (186, 398)]),
    ("cristo_no_por_do_sol", [(445, 103), (820, 15), (878, 232), (628, 442), (546, 350)]),
    ("caveira_de_bone", [(893, 113), (1243, 5), (1322, 236), (1088, 446), (1012, 362)]),
    ("dragao_dourado", [(2, 535), (380, 442), (442, 694), (182, 884), (112, 792)]),
    ("coroa_grafite", [(450, 548), (812, 442), (878, 655), (622, 884), (556, 790)]),
    ("aguia_dourada", [(893, 548), (1255, 445), (1322, 690), (1046, 884), (1010, 800)]),
]

# Pipas em escudo no fundo preto: colunas de 330 px, duas linhas de 440 px
ESCUDOS = [
    ("aguia_coroada", 0, 0), ("cria_da_favela", 1, 0), ("carpa_nas_ondas", 2, 0),
    # (3, 0) é o Coringa: fica de fora
    ("leao_de_ouro", 0, 1), ("por_do_sol_na_praia", 1, 1), ("dragao_verde", 2, 1),
    ("bola_coroada", 3, 1),
]


def molde():
    """máscara do papel da pipa do jogo (1 = papel)"""
    m = np.zeros((N, N), np.uint8)
    pts = np.array([(0, 0), (N - 1, 0), (N - 1, V_CAIXA * N), (N / 2, N - 1), (0, V_CAIXA * N)], np.int32)
    cv2.fillPoly(m, [pts], 1)
    return m


def preencher(img, fora):
    """completa o que ficou fora da pipa de origem (céu/fundo) com a arte em
    volta, para não aparecer céu nem preto no papel"""
    fora = (fora > 0).astype(np.uint8) * 255
    if fora.sum() == 0:
        return img
    p = cv2.inpaint(img, fora, 9, cv2.INPAINT_TELEA)
    return p


def de_foto(src, cantos, ombro=0.66):
    tl, tr, rs, tip, ls = [np.float32((x, y + FAIXA_Y)) for x, y in cantos]
    de = np.float32([tl, tr, rs, ls])
    # os ombros da foto descem um pouco abaixo dos do molde: a ponta da pipa
    # da foto fica cortada pela borda do quadro
    para = np.float32([(0, 0), (N, 0), (N, ombro * N), (0, ombro * N)])
    H = cv2.getPerspectiveTransform(de, para)
    img = cv2.warpPerspective(src, H, (N, N), flags=cv2.INTER_LANCZOS4, borderMode=cv2.BORDER_REPLICATE)
    # o quadro de cada pipa (440 × 440): fora dele é outra pipa
    cx, cy = int(tl[0] // 440) * 440, FAIXA_Y + int((tl[1] - FAIXA_Y) // 440) * 440
    quadro = np.zeros(src.shape[:2], np.uint8)
    quadro[cy + 2:cy + 438, cx + 2:cx + 438] = 1
    no_quadro = cv2.warpPerspective(quadro, H, (N, N), flags=cv2.INTER_NEAREST)
    # o que é pipa na foto (polígono de 5 cantos), levado para o molde;
    # recua um pouco da borda (a costura e o céu da borda)
    poli = cv2.perspectiveTransform(np.float32([tl, tr, rs, tip, ls])[None], H)[0]
    centro = poli.mean(0)
    poli = centro + (poli - centro) * 0.97
    dentro = np.zeros((N, N), np.uint8)
    cv2.fillPoly(dentro, [poli.astype(np.int32)], 1)
    fora = (dentro == 0) | (no_quadro == 0)
    # céu perto da borda da pipa também é "fora"
    hsv = cv2.cvtColor(img, cv2.COLOR_BGR2HSV)
    ceu = (hsv[:, :, 0] > 95) & (hsv[:, :, 0] < 125) & (hsv[:, :, 1] > 90) & (hsv[:, :, 2] > 150)
    perto = cv2.dilate(fora.astype(np.uint8), np.ones((71, 71), np.uint8)) > 0
    fora = fora | (ceu & perto)
    fora = cv2.dilate(fora.astype(np.uint8), np.ones((7, 7), np.uint8)) > 0
    # a ponta (o que falta embaixo): espelha a arte de cima, coluna a coluna
    m = molde() > 0
    for x in range(N):
        ok = np.where(~fora[:, x] & m[:, x])[0]
        if ok.size == 0:
            continue
        r = ok.max()
        abaixo = np.arange(r + 1, N)
        if abaixo.size:
            img[abaixo, x] = img[np.clip(2 * r - abaixo, 0, N - 1), x]
            fora[abaixo, x] = False
    img = cv2.GaussianBlur(img, (1, 1), 0)
    return preencher(img, (fora & m).astype(np.uint8))


def de_escudo(src, col, lin):
    x0, y0 = col * 330, FAIXA_Y + lin * 440
    t = src[y0:y0 + 440, x0:x0 + 330]
    claro = t.astype(int).sum(2) > 75
    ys, xs = np.where(claro)
    t = t[ys.min():ys.max() + 1, xs.min():xs.max() + 1]
    claro = claro[ys.min():ys.max() + 1, xs.min():xs.max() + 1]
    h, w = claro.shape
    # topo da arte em cada coluna (o escudo tem um bico no meio): estica
    # cada coluna para o topo ficar reto, como o papel do jogo
    topo = np.array([np.argmax(claro[:, x]) if claro[:, x].any() else 0 for x in range(w)], np.float32)
    topo = cv2.GaussianBlur(topo[None], (1, 31), 0)[0] + 4
    ponta = float(h - 1)
    u = (np.arange(N) + 0.5) / N * w - 0.5
    v = (np.arange(N) + 0.5) / N
    tu = np.interp(u, np.arange(w), topo)
    mapa_x = np.repeat(u[None, :], N, 0).astype(np.float32)
    mapa_y = (tu[None, :] + v[:, None] * (ponta - tu[None, :])).astype(np.float32)
    img = cv2.remap(t, mapa_x, mapa_y, cv2.INTER_LANCZOS4, borderMode=cv2.BORDER_REPLICATE)
    # o escudo é convexo: dentro = o contorno da arte (o preto da própria arte
    # continua sendo arte)
    pts = np.argwhere(claro)[:, ::-1].astype(np.int32)
    casco = cv2.convexHull(pts)
    dentro0 = np.zeros((h, w), np.uint8)
    cv2.fillConvexPoly(dentro0, casco, 1)
    dentro = cv2.remap(dentro0, mapa_x, mapa_y, cv2.INTER_NEAREST)
    dentro = cv2.erode(dentro, np.ones((15, 15), np.uint8))
    fora = (molde() > 0) & (dentro == 0)
    return preencher(img, fora.astype(np.uint8))


def main():
    fotos = cv2.imread(sys.argv[1])
    escudos = cv2.imread(sys.argv[2])
    for nome, cantos in FOTOS:
        salvar(nome, Image.fromarray(cv2.cvtColor(de_foto(fotos, cantos), cv2.COLOR_BGR2RGB)))
    for nome, c, l in ESCUDOS:
        salvar(nome, Image.fromarray(cv2.cvtColor(de_escudo(escudos, c, l), cv2.COLOR_BGR2RGB)))


if __name__ == "__main__":
    main()
