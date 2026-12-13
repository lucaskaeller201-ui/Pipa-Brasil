# D-238: pinta o céu do pôr do sol no estilo do Lucas (vermelho-laranja no
# horizonte, rosa, roxo e anil no alto), usando só o desenho das nuvens da
# foto (tools/ceus/por_do_sol_foto_base.webp, a saída antiga do ceus_ldr.py).
# Uso: python3 tools/ceus/pintar_por_do_sol.py assets/ceus/por_do_sol.webp
import numpy as np, cv2, sys, os
from PIL import Image
src = np.asarray(Image.open(os.path.join(os.path.dirname(__file__), 'por_do_sol_foto_base.webp')).convert('RGB')).astype(np.float32)/255
H, W, _ = src.shape
v = (np.arange(H)+0.5)/H
hn = (1.0 - v)[:,None]                 # 0 horizonte, 1 zênite
u = (np.arange(W)+0.5)/W
du = (u - 0.6072 + 0.5) % 1.0 - 0.5
lado = (np.cos(du*2*np.pi)*0.5+0.5)[None,:]   # 1 do lado do sol
def grad(stops, x):
    xs = np.array([s[0] for s in stops]); cs = np.array([s[1] for s in stops])
    out = np.zeros(x.shape+(3,), np.float32)
    for k in range(3): out[...,k] = np.interp(x, xs, cs[:,k])
    return out
sol_lado = [(0.0,(1.0,0.34,0.10)),(0.05,(0.98,0.40,0.16)),(0.13,(0.82,0.30,0.30)),(0.28,(0.48,0.20,0.40)),(0.5,(0.24,0.14,0.38)),(1.0,(0.08,0.08,0.24))]
outro = [(0.0,(0.56,0.20,0.26)),(0.06,(0.44,0.18,0.32)),(0.16,(0.30,0.15,0.36)),(0.32,(0.20,0.13,0.36)),(0.55,(0.13,0.11,0.32)),(1.0,(0.07,0.08,0.24))]
hh = np.broadcast_to(hn,(H,W))
a = grad(sol_lado, hh); b = grad(outro, hh)
L = lado[...,None]**2.2
base = b*(1-L) + a*L
# nuvens: o detalhe de brilho da foto (relativo à média da fileira, sem o sol)
lum = src @ np.array([0.3,0.5,0.2],np.float32)
media = cv2.GaussianBlur(lum,(0,0),40)
det = np.clip(lum/np.maximum(media,0.05),0.5,1.8)
nuvem = np.clip((det-1.0)*1.6,-0.5,1.0)[...,None]
iluminada = grad([(0.0,(1.0,0.62,0.36)),(0.3,(1.0,0.5,0.45)),(1.0,(0.75,0.45,0.65))],hh)
sombra = base*0.62 + np.array([0.04,0.0,0.05],np.float32)
c = np.where(nuvem>0, base + (iluminada*(0.55+0.45*L) - base)*nuvem*0.8, base + (sombra-base)*(-nuvem)*1.4)
# brilho do sol: halo largo dourado e um núcleo claro
el_sol = 7.82/90
dy = (hh - el_sol)*90/180*np.pi
dx = np.broadcast_to(du[None,:]*2*np.pi,(H,W))*np.cos(np.radians(hh*90))
ang = np.sqrt(dx**2+dy**2)
halo = np.exp(-ang/0.35)[...,None]*np.array([1.0,0.45,0.12]) * 0.55 + np.exp(-ang/0.09)[...,None]*np.array([1.0,0.7,0.35])*0.6
nucleo = (np.clip(1-ang/0.035,0,1)**0.5)[...,None]*np.array([1.0,0.92,0.75])
c = c + halo + nucleo*1.2
out = np.clip(c,0,1)
Image.fromarray((out*255+0.5).astype(np.uint8)).save(sys.argv[1], 'WEBP', quality=88)
