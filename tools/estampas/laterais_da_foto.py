# D-291: recorta as 6 laterais de carretilha da foto que o Lucas mandou
# (cada face vira um círculo de 512 px com fundo transparente).
# Uso: python3 tools/estampas/laterais_da_foto.py  (lê a foto no caminho abaixo)
import cv2, numpy as np
im=cv2.imread('/mnt/user-data/uploads/89aed351-image.png')
# [nome, centro, semi-eixos (a horizontal, b vertical)]
E=[("leao",(367,202),(199,192)),("dragao",(1025,198),(203,195)),("caveira",(385,598),(181,193)),
   ("astronauta",(1033,597),(195,195)),("tigre",(363,996),(200,196)),("fenix",(1027,1000),(201,197))]
N=512
for nome,(cx,cy),(a,b) in E:
    # afim: elipse -> círculo de raio N/2
    src=np.float32([[cx,cy],[cx+a,cy],[cx,cy+b]])
    dst=np.float32([[N/2,N/2],[N,N/2],[N/2,N]])
    M=cv2.getAffineTransform(src,dst)
    out=cv2.warpAffine(im,M,(N,N),flags=cv2.INTER_CUBIC,borderMode=cv2.BORDER_REPLICATE)
    yy,xx=np.mgrid[0:N,0:N]
    r=np.sqrt((xx-N/2+0.5)**2+(yy-N/2+0.5)**2)/(N/2)
    alfa=np.clip((0.995-r)*200,0,1)
    # aro de metal escuro na borda (esconde o resto do fundo da foto)
    aro=(r>0.965)&(r<=1.0)
    out[aro]=(out[aro]*0.35+np.array([40,40,44])*0.65).astype(np.uint8)
    rgba=np.dstack([out,(alfa*255).astype(np.uint8)])
    cv2.imwrite('%s.png'%nome,rgba)
g=np.hstack([cv2.imread('%s.png'%n[0]) for n in E])
cv2.imwrite('todas.png',cv2.resize(g,(N*6//2,N//2)))
