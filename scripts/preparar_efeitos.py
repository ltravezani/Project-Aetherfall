#!/usr/bin/env python3
"""Monta as folhas de quadros dos efeitos a partir do Brackeys VFX Bundle (CC0): corta os quadros
vazios, reduz e, nas que o jogo tinge, deixa o desenho em branco.

Uso: python3 scripts/preparar_efeitos.py <pasta brackeys_vfx_bundle>
Requer o Pillow.
"""

import sys
from pathlib import Path

from PIL import Image, ImageChops
B=sys.argv[1].rstrip('/')+'/'
O=str(Path(__file__).resolve().parent.parent/'godot_project'/'assets'/'textures'/'vfx')+'/'
def go(src,name,cols,rows,first,last,out_cols,cell,gray):
    im=Image.open(B+src).convert('RGBA'); w,h=im.width/cols,im.height/rows
    n=last-first+1; out_rows=-(-n//out_cols)
    out=Image.new('RGBA',(out_cols*cell,out_rows*cell))
    for k in range(n):
        i=first+k; c,r=i%cols,i//cols
        f=im.crop((round(c*w),round(r*h),round((c+1)*w),round((r+1)*h)))
        s=max(f.size); q=Image.new('RGBA',(s,s)); q.paste(f,((s-f.width)//2,(s-f.height)//2))
        # reduz com alfa pré-multiplicado, sem franja escura
        q=q.convert('RGBa').resize((cell-4,cell-4),Image.LANCZOS).convert('RGBA')
        if gray:
            R,G,Bc,A=q.split(); m=ImageChops.lighter(ImageChops.lighter(R,G),Bc)
            lum=q.convert('L')
            # a claridade vira o miolo branco; o alfa guarda a forma
            q=Image.merge('RGBA',(lum,lum,lum,ImageChops.multiply(A,m)))
        out.paste(q,((k%out_cols)*cell+2,(k//out_cols)*cell+2))
    out.save(O+'quadros_%s.png'%name,optimize=True); print(name,out.size,n,out_cols,out_rows)
go('predrawn/big_hit_6x5.png','golpe_forte',6,5,1,10,5,192,True)
go('predrawn/impact_white_6x4.png','golpe',6,4,1,11,4,160,True)
go('predrawn/charge_7x6.png','carga',7,6,1,12,4,192,True)
go('predrawn/vortex_6x5.png','vortice',6,5,1,23,6,170,True)
go('predrawn/electric_ring_6x5.png','anel_raio',6,5,0,29,6,170,True)
go('predrawn/fire_ring_6x5.png','anel_fogo',6,5,0,29,6,170,True)
go('flipbooks/explosion_02_8x8.tga','explosao',5,5,0,24,5,204,False)
go('flipbooks/explosion_01_8x8.tga','explosao_fumaca',5,5,0,24,5,204,False)
go('flipbooks/explosion_smoke_01_8x8.tga','fumaca',5,5,0,24,5,204,False)
