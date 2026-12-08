#!/usr/bin/env python3
"""D-210: mais estampas que o Lucas gerou com IA (três grades de pipas
fotografadas no céu: 4×4, 4×4 e 5×3). Para cada quadro: separa a pipa do céu
(GrabCut), endireita pelo lado de cima, estica cada coluna para o topo ficar
reto (como o papel da pipa do jogo), completa o que falta com a própria arte e
grava em assets/pipas/ com a miniatura. Ficam de fora: o Coringa (DC), o
ninja com a bandana da Folha (Naruto) e a folha de maconha.

Rode:
  python3 tools/estampas/estampas_do_lucas_2.py GRADE1.png GRADE2.png GRADE3.png
"""
import os
import sys

import cv2
import numpy as np
from PIL import Image

sys.path.insert(0, os.path.dirname(__file__))
from gerar_estampas import salvar, V_CAIXA  # noqa: E402

N = 1024

# (arquivo, colunas, linhas, nomes por linha; None = fica de fora)
GRADES = [
    (4, 4, [
        ["pantera_coroada", "cristo_e_bandeira", None, "carpa_dourada"],
        ["dragao_de_fogo", "bola_verde_amarela", "aguia_real", "lobo_uivando"],
        ["caveira_rei", "coqueiro_ao_entardecer", "tigre_da_mata", "coroa_neon"],
        ["naja_neon", "borboleta_azul", None, "pipa_brasil"],
    ]),
    (4, 4, [
        ["estrela_prisma", "praia_dourada", "lobo_eletrico", None],
        ["carpa_das_ondas", "pantera_neon", "bola_do_brasil", "coroa_de_raios"],
        ["caveira_grafite", "fenix_dourada", "saturno", "dragao_vermelho"],
        ["sorriso_grafite", "hibisco", "espiral_hipnose", "alienigena"],
    ]),
    (5, 3, [
        ["coroa_respingo", "lobo_azul", "por_do_sol_tropical", "leao_arco_iris", "galaxia_espiral"],
        ["carpa_vermelha", "caveira_em_brasa", "bola_respingo", "coroa_x", "dragao_da_lua"],
        ["borboleta_de_fogo", "planetas", "encapuzado_neon", "hibisco_de_fogo", "bandeira_do_brasil"],
    ]),
]


def molde():
    m = np.zeros((N, N), np.uint8)
    pts = np.array([(0, 0), (N - 1, 0), (N - 1, V_CAIXA * N), (N / 2, N - 1), (0, V_CAIXA * N)], np.int32)
    cv2.fillPoly(m, [pts], 1)
    return m


def pipa_do_quadro(t):
    h, w = t.shape[:2]
    mask = np.zeros((h, w), np.uint8)
    bg = np.zeros((1, 65), np.float64)
    fg = np.zeros((1, 65), np.float64)
    cv2.grabCut(t, mask, (4, 4, w - 8, h - 8), bg, fg, 6, cv2.GC_INIT_WITH_RECT)
    m = ((mask == cv2.GC_FGD) | (mask == cv2.GC_PR_FGD)).astype(np.uint8)
    n, lab, st, _ = cv2.connectedComponentsWithStats(m)
    if n > 1:
        k = 1 + int(np.argmax(st[1:, cv2.CC_STAT_AREA]))
        m = (lab == k).astype(np.uint8)
    pts = np.argwhere(m)[:, ::-1].astype(np.int32)
    casco = cv2.convexHull(pts)
    m2 = np.zeros_like(m)
    cv2.fillConvexPoly(m2, casco, 1)
    return m2, casco[:, 0, :]


def endireitar(t, m, casco):
    tl = casco[np.argmin(casco[:, 0] + casco[:, 1])]
    tr = casco[np.argmax(casco[:, 0] - casco[:, 1])]
    ang = np.degrees(np.arctan2(tr[1] - tl[1], tr[0] - tl[0]))
    h, w = t.shape[:2]
    M = cv2.getRotationMatrix2D((w / 2, h / 2), ang, 1.0)
    t2 = cv2.warpAffine(t, M, (w, h), flags=cv2.INTER_LANCZOS4, borderMode=cv2.BORDER_REPLICATE)
    m2 = cv2.warpAffine(m, M, (w, h), flags=cv2.INTER_NEAREST)
    return t2, m2


def para_o_molde(t, dentro0):
    ys, xs = np.where(dentro0)
    t = t[ys.min():ys.max() + 1, xs.min():xs.max() + 1]
    dentro0 = dentro0[ys.min():ys.max() + 1, xs.min():xs.max() + 1]
    h, w = dentro0.shape
    topo = np.array([np.argmax(dentro0[:, x]) if dentro0[:, x].any() else 0 for x in range(w)], np.float32)
    topo = cv2.GaussianBlur(topo[None], (1, 31), 0)[0] + 3
    ponta = float(h - 1)
    u = (np.arange(N) + 0.5) / N * w - 0.5
    v = (np.arange(N) + 0.5) / N
    tu = np.interp(u, np.arange(w), topo)
    mx = np.repeat(u[None, :], N, 0).astype(np.float32)
    my = (tu[None, :] + v[:, None] * (ponta - tu[None, :])).astype(np.float32)
    img = cv2.remap(t, mx, my, cv2.INTER_LANCZOS4, borderMode=cv2.BORDER_REPLICATE)
    dentro = cv2.remap(dentro0, mx, my, cv2.INTER_NEAREST)
    dentro = cv2.erode(dentro, np.ones((17, 17), np.uint8))
    m = molde() > 0
    fora = (dentro == 0)
    # embaixo (a ponta): espelha a arte de cima, coluna a coluna
    for x in range(N):
        ok = np.where(~fora[:, x] & m[:, x])[0]
        if ok.size == 0:
            continue
        r = ok.max()
        abaixo = np.arange(r + 1, N)
        if abaixo.size:
            img[abaixo, x] = img[np.clip(2 * r - abaixo, 0, N - 1), x]
            fora[abaixo, x] = False
    falta = (fora & m).astype(np.uint8) * 255
    if falta.any():
        img = cv2.inpaint(img, falta, 9, cv2.INPAINT_TELEA)
    return img


def main():
    feitos = []
    for arq, (cols, lins, nomes) in zip(sys.argv[1:4], GRADES):
        src = cv2.imread(arq)
        H, W = src.shape[:2]
        tw, th = W / cols, H / lins
        for li in range(lins):
            for co in range(cols):
                nome = nomes[li][co]
                if nome is None:
                    continue
                x0, y0 = int(round(co * tw)), int(round(li * th))
                x1, y1 = int(round((co + 1) * tw)), int(round((li + 1) * th))
                t = src[y0:y1, x0:x1].copy()
                m, casco = pipa_do_quadro(t)
                t2, m2 = endireitar(t, m, casco)
                img = para_o_molde(t2, m2)
                salvar(nome, Image.fromarray(cv2.cvtColor(img, cv2.COLOR_BGR2RGB)))
                feitos.append(nome)
    print(len(feitos), "estampas")


if __name__ == "__main__":
    main()
