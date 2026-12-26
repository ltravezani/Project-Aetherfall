"""Prepara os glTFs do Quaternius para o jogo.

Remove normal/ORM (o shader toon só usa a cor). Modos:
  full       mantém o modelo inteiro (trajes, cabelos e cenário)
  head       mantém só a cabeça do corpo base
  head_hands mantém a cabeça, os antebraços e as mãos, para trajes de manga curta (camponês)
  head_hood  igual a "head", sem o topo de trás do crânio, que atravessaria o capuz

Uso: python3 scripts/preparar_quaternius.py ORIGEM.gltf DESTINO.gltf full|head|head_hands|head_hood
As texturas *_BaseColor precisam ser copiadas para a pasta de destino.
"""
import json,struct,sys,os
src,dst,mode=sys.argv[1:4]
g=json.load(open(src)); buf=bytearray(open(os.path.join(os.path.dirname(src),g['buffers'][0]['uri']),'rb').read())
SZ={5121:1,5123:2,5125:4}; FM={5121:'B',5123:'H',5125:'I',5126:'f'}
def read(i,n):
    a=g['accessors'][i]; v=g['bufferViews'][a['bufferView']]; f=FM[a['componentType']]; s=struct.calcsize(f)
    o=v.get('byteOffset',0)+a.get('byteOffset',0); st=v.get('byteStride',s*n)
    return [struct.unpack_from('<%d%s'%(n,f),buf,o+k*st) for k in range(a['count'])]
if mode.startswith('head'):
    for node in g['nodes']:
        if 'mesh' not in node: continue
        m=g['meshes'][node['mesh']]
        if not node['name'].lower().startswith('superhero'): continue
        js=[g['nodes'][j]['name'] for j in g['skins'][node['skin']]['joints']]
        arms=('lowerarm_','hand_','index_','middle_','pinky_','ring_','thumb_') if mode=='head_hands' else ()
        keep={i for i,n in enumerate(js) if n in('Head','neck_01') or n.startswith(tuple(arms))}
        for p in m['primitives']:
            J=read(p['attributes']['JOINTS_0'],4); W=read(p['attributes']['WEIGHTS_0'],4)
            ok=[sum(w for j,w in zip(a,b) if j in keep)>=0.5*sum(b) for a,b in zip(J,W)]
            V=read(p['attributes']['POSITION'],3); top=max(v[1] for v in V)
            front=max(v[2] for v in V if v[1]>top-0.12)  # testa; o rosto olha para +Z
            idx=[x[0] for x in read(p['indices'],1)]
            out=[i for k in range(0,len(idx),3) if any(ok[t] for t in idx[k:k+3]) and not (mode=='head_hood' and all(V[t][1]>top-0.05 and V[t][2]<front-0.05 for t in idx[k:k+3])) for i in idx[k:k+3]]
            while len(buf)%4: buf.append(0)
            g['bufferViews'].append({'buffer':0,'byteOffset':len(buf),'byteLength':4*len(out),'target':34963})
            g['accessors'].append({'bufferView':len(g['bufferViews'])-1,'componentType':5125,'count':len(out),'type':'SCALAR'})
            buf+=struct.pack('<%dI'%len(out),*out); p['indices']=len(g['accessors'])-1
            print('triangulos',len(idx)//3,'->',len(out)//3)
imgs=[];tex=[]
for m in g.get('materials',[]):
    m.pop('normalTexture',None); m.pop('occlusionTexture',None)
    r=m.setdefault('pbrMetallicRoughness',{}); r.pop('metallicRoughnessTexture',None); r['metallicFactor']=0
    if 'baseColorTexture' not in r: continue
    t=g['textures'][r['baseColorTexture']['index']]
    imgs.append(g['images'][t['source']]); tex.append({**t,'source':len(imgs)-1}); r['baseColorTexture']['index']=len(tex)-1
for key,value in (('images',imgs),('textures',tex)):
    if value: g[key]=value
    else: g.pop(key,None)
name=os.path.basename(dst)[:-5]
g['buffers']=[{'byteLength':len(buf),'uri':name+'.bin'}]
open(dst,'w').write(json.dumps(g)); open(dst[:-5]+'.bin','wb').write(buf)
print(name,[i['uri'] for i in imgs])
