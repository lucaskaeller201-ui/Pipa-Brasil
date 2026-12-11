#!/usr/bin/env python3
"""D-233: transforma os céus HDR (Poly Haven, CC0) em céus 8 bits leves.

Uso: python3 tools/ceus/ceus_ldr.py <pasta com manha.hdr, meio_dia.hdr, por_do_sol.hdr>
(os HDR originais saíram do repositório; estão no histórico do git, por
exemplo na marca backup-antes-auditoria-grafica, ou baixe com tools/baixar_ceus.py)
Saída: assets/ceus/<hora>.webp (só a metade de cima da foto, 2048 x 512).

O que faz, por quê:
- a mesma exposição de antes (0,6 / mediana do céu, em ceus.json), para o céu
  ficar com o mesmo brilho;
- o azul fica como está até um "joelho" e os brilhos fortes (nuvens perto do
  sol) são comprimidos devagar até ~0,92: nuvens com volume, sem branco chapado;
- o azul fica com a cor da foto (+5%) (céu natural, não "fundo de tela");
- grava em sRGB 8 bits, sem a metade de baixo (a cena cobre o chão): ~9 MB de
  textura de ponto flutuante viram ~4 MB de 8 bits, e a página baixa menos.
"""
import json, os, sys
import cv2
import numpy as np

AQUI = os.path.dirname(os.path.abspath(__file__))
RAIZ = os.path.dirname(os.path.dirname(AQUI))
JOELHO = 0.6
TETO = 0.97
SATURACAO = 1.7   # D-234: o Lucas quer o azul quase como o antigo
SATURACAO_HORA = {"por_do_sol": 1.3, "meio_dia": 1.9}
AZUL_FUNDO = 0.62
NUVEM_SAT = 0.55   # D-234: nuvem quase sem cor (a do meio-dia amarelava)   # pôr do sol guarda o dourado/rosa; o meio-dia da foto é enevoado


def curva(x):
    y = x.copy()
    a = x > JOELHO
    y[a] = JOELHO + (TETO - JOELHO) * (1.0 - np.exp(-(x[a] - JOELHO) / (TETO - JOELHO)))
    return y


def para_srgb(c):
    c = np.clip(c, 0.0, 1.0)
    return np.where(c <= 0.0031308, c * 12.92, 1.055 * np.power(c, 1.0 / 2.4) - 0.055)


def main(pasta):
    info = json.load(open(os.path.join(RAIZ, "assets/ceus/ceus.json")))
    for hora, dados in info.items():
        hdr = cv2.imread(os.path.join(pasta, hora + ".hdr"), cv2.IMREAD_ANYDEPTH | cv2.IMREAD_COLOR)
        if hdr is None:
            print("faltou", hora)
            continue
        rgb = hdr[:, :, ::-1].astype(np.float32)
        h = rgb.shape[0]
        rgb = rgb[: h // 2]                      # só o céu
        rgb *= 0.6 / max(float(dados["mediana_ceu"]), 0.02)
        lum = (rgb * np.array([0.2126, 0.7152, 0.0722], np.float32)).sum(axis=2, keepdims=True)
        sat = SATURACAO_HORA.get(hora, SATURACAO)
        # o azul ganha cor; as nuvens (claras) ficam neutras, brancas e
        # acinzentadas como nuvem de verdade (sem amarelar nem ciano)
        w = np.clip((lum - 0.35) / (1.4 - 0.35), 0.0, 1.0)
        w = w * w * (3.0 - 2.0 * w)
        sat_px = sat * (1.0 - w) + NUVEM_SAT * w
        rgb = lum + (rgb - lum) * sat_px
        # D-234: azul mais fundo (o antigo era quase azul puro): o céu sem
        # nuvem escurece, as nuvens ficam como estão (mais contraste entre os dois)
        rgb = rgb * (AZUL_FUNDO + (1.0 - AZUL_FUNDO) * w)
        lum2 = (rgb * np.array([0.2126, 0.7152, 0.0722], np.float32)).sum(axis=2, keepdims=True)
        # comprime pela luminância (mantém a cor das nuvens, sem desbotar)
        fator = curva(np.maximum(lum2, 1e-6)) / np.maximum(lum2, 1e-6)
        rgb = rgb * fator
        m = rgb.max(axis=2, keepdims=True)
        rgb = np.where(m > 1.0, rgb / np.maximum(m, 1e-6), rgb)
        out = (para_srgb(rgb) * 255.0 + 0.5).astype(np.uint8)
        out = cv2.resize(out, (2048, 512), interpolation=cv2.INTER_AREA)
        dest = os.path.join(RAIZ, "assets/ceus/%s.webp" % hora)
        cv2.imwrite(dest, out[:, :, ::-1], [cv2.IMWRITE_WEBP_QUALITY, 92])
        print(hora, "->", dest, os.path.getsize(dest) // 1024, "KB")


if __name__ == "__main__":
    main(sys.argv[1] if len(sys.argv) > 1 else os.path.join(RAIZ, "assets/ceus"))
