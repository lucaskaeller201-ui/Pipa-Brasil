# D-239: céu de dia no estilo do Manda Busca: azul fundo no alto, clareando
# até um azul-claro limpo no horizonte, poucas nuvens brancas (o desenho das
# nuvens vem das fotos antigas em tools/ceus/<hora>_foto_base.webp).
# Uso: python3 tools/ceus/pintar_dia.py manha assets/ceus/manha.webp
import numpy as np, cv2, sys, os, json
from PIL import Image
hora, saida = sys.argv[1], sys.argv[2]
aqui = os.path.dirname(os.path.abspath(__file__))
# D-240: as nuvens da manhã servem para as duas horas (a foto do meio-dia
# tinha o brilho do sol borrando as nuvens em volta; o sol fica quase no mesmo lugar)
src = np.asarray(Image.open(os.path.join(aqui, 'manha_foto_base.webp')).convert('RGB')).astype(np.float32) / 255
info = json.load(open(os.path.join(aqui, '..', '..', 'assets', 'ceus', 'ceus.json')))[hora]
H, W, _ = src.shape
v = (np.arange(H) + 0.5) / H
hn = np.broadcast_to((1.0 - v)[:, None], (H, W))
u = (np.arange(W) + 0.5) / W
u_sol = info['sol_azimute'] / 360.0
el_sol = info['sol_elevacao'] / 90.0
du = (u - u_sol + 0.5) % 1.0 - 0.5
def grad(stops, x):
    xs = np.array([s[0] for s in stops]); cs = np.array([s[1] for s in stops], np.float32)
    out = np.zeros(x.shape + (3,), np.float32)
    for k in range(3):
        out[..., k] = np.interp(x, xs, cs[:, k])
    return out
CORES = {
    'manha':    [(0.0, (0.70, 0.86, 0.98)), (0.06, (0.52, 0.76, 0.98)), (0.2, (0.27, 0.59, 0.95)), (0.45, (0.12, 0.44, 0.90)), (1.0, (0.05, 0.30, 0.80))],
    'meio_dia': [(0.0, (0.66, 0.85, 0.99)), (0.06, (0.46, 0.73, 0.99)), (0.2, (0.20, 0.55, 0.97)), (0.45, (0.08, 0.40, 0.92)), (1.0, (0.03, 0.26, 0.82))],
}
base = grad(CORES[hora], hn)
# nuvens: o branco da foto (pouca cor e claro) vira máscara; menos nuvem que na foto
mn = src.min(axis=2); mx = src.max(axis=2)
lum = src @ np.array([0.3, 0.5, 0.2], np.float32)
# D-240: as nuvens saem da foto sem recorte: em cada ponto, quanto da cor é
# nuvem (branco) e quanto é céu (azul) = 1 - saturação / saturação do céu limpo
# em volta. Assim a borda fica fofa e as nuvens finas continuam finas.
sat = (mx - mn) / np.maximum(mx, 1e-3)
ceu_sat = cv2.dilate(sat, cv2.getStructuringElement(cv2.MORPH_ELLIPSE, (41, 41)))
ceu_sat = np.maximum(cv2.GaussianBlur(ceu_sat, (0, 0), 20), 0.08)
mascara = np.clip(1.0 - sat / ceu_sat, 0, 1)
mascara = np.clip((mascara - 0.08) / 0.92, 0, 1) ** 1.15
mascara *= 0.6 + 0.4 * np.clip(hn / 0.12, 0, 1)       # menos nuvem colada no horizonte
# a cor da nuvem é a luz da própria foto (sombra cinza-azulada embaixo,
# branco no alto), um pouco mais clara
claridade = np.clip(lum / np.maximum(np.percentile(lum, 99.5), 1e-3), 0, 1)
nuvem = np.stack([claridade * 0.99, claridade * 1.0, claridade * 1.02], -1) * 1.05
nuvem = nuvem * 0.85 + base * 0.15                # o azul do céu reflete na nuvem
c = base * (1 - mascara[..., None]) + nuvem * mascara[..., None]
# brilho em volta do sol (sem estourar)
dy = (hn - el_sol) * np.pi / 2
dx = du[None, :] * 2 * np.pi * np.cos(hn * np.pi / 2)
ang = np.sqrt(dx ** 2 + dy ** 2)
c += np.exp(-ang / 0.25)[..., None] * np.array([0.25, 0.22, 0.12]) + np.exp(-ang / 0.05)[..., None] * np.array([0.6, 0.55, 0.4])
c += (np.clip(1 - ang / 0.03, 0, 1) ** 0.5)[..., None] * 1.0
Image.fromarray((np.clip(c, 0, 1) * 255 + 0.5).astype(np.uint8)).save(saida, 'WEBP', quality=88)
