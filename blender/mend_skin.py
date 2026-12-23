"""首の肌の色を、顔の肌の色に合わせる（mend_cloth.py のあと、Godot に取り込む前に、人物の .glb の絵を直す）：python3 blender/mend_skin.py
2026-12-23（ユーザー、試作349「前からある形の不自然さをはじめ、仕上げで直すものもここで直したい」）。Tripo の頭と体は別々に作った絵なので、あごの下の
継ぎ目で肌の色が段になり、頭を首に載せた人形に見えた（大河：首と腕が赤い、夏希：首が茶色い帯）。体の絵の肌のところだけ、頭の側の首の肌に合わせる。
  1 体の、首の骨に付いた頂点の絵の色（B）と、頭の側の、そのすぐ近くの頂点の色（H）を取る
  2 体の絵のうち、B に近い色みの所（肌）だけを H/B 倍する。服の色はそのまま（色みの近さで、境目はなめらかに）
直した .glb には印（asset.extras.skin）を付け、二度は直さない。"""
import sys,os,io,numpy as np
from PIL import Image
from scipy.spatial import cKDTree
from scipy.ndimage import gaussian_filter,binary_dilation
sys.path.insert(0,os.path.dirname(os.path.abspath(__file__)))
from mend_cloth import G,weld,edges
def tex(g,pr):
    m=g.j['materials'][pr['material']]; t=m['pbrMetallicRoughness'].get('baseColorTexture')
    if t is None: return None,None
    i=g.j['textures'][t['index']]['source']; im=g.j['images'][i]; v=g.j['bufferViews'][im['bufferView']]; o=v.get('byteOffset',0)
    return i,Image.open(io.BytesIO(bytes(g.b[o:o+v['byteLength']]))).convert('RGB')
def at(a,uv):
    h,w=a.shape[:2]; return a[np.clip((uv[:,1]%1)*h,0,h-1).astype(int),np.clip((uv[:,0]%1)*w,0,w-1).astype(int)].astype(float)
def world(g,P,J,W,names,IB):   # the rest pose is the mesh's own space: heads and bodies share it once the skins' bind matrices agree
    return P
def lum(c): return c@np.array([.3,.59,.11])
def fix(f,dst=None):
    g=G(f)
    if g.j['asset'].get('extras',{}).get('skin'): print(f,'直し済み'); return
    P,J,W,I,names,IB,_=g.body('_body'); pr=g.pr; uv=g.acc(pr['attributes']['TEXCOORD_0']).astype(float); ib,imb=tex(g,pr); A=np.asarray(imb)
    neck=[i for i,n in enumerate(names) if n in('neck_01','neck_02','head')]
    wn=sum((W*(J==k)).sum(1) for k in neck); cb=at(A,uv)
    HP=[];HC=[]
    for ni,n in enumerate(g.j['nodes']):
        if 'skin' in n and not n['name'].endswith('_body'):
            for q in g.j['meshes'][n['mesh']]['primitives']:
                i,im=tex(g,q)
                if im is None: continue
                HP.append(g.acc(q['attributes']['POSITION']).astype(float)); HC.append(at(np.asarray(im),g.acc(q['attributes']['TEXCOORD_0']).astype(float)))
    HP=np.concatenate(HP);HC=np.concatenate(HC)
    # skin: red above green above blue, not dark, not grey (a sweater's cream has its red and blue close)
    sk=lambda c:(c[:,0]>c[:,1]+9)&(c[:,1]>c[:,2]+2)&(lum(c)>75)&(c[:,0]-c[:,2]>18)
    bn=(wn>.5)&sk(cb)
    if bn.sum()<40: print(f,'首の肌が見つからない',bn.sum()); return
    d,_=cKDTree(P[bn]).query(HP); hn=(d<.035)&sk(HC)
    if hn.sum()<40: print(f,'頭の側の肌が見つからない',hn.sum()); return
    B=np.median(cb[bn],0); H=np.median(HC[hn],0); k=H/B
    if '-v' in sys.argv: print(' body',B,'head',H)
    X=A.astype(np.float32); s=X.sum(2)+1; c=X/s[...,None]; cB=(B/B.sum()).astype(np.float32)
    e=np.sqrt(((c-cB)**2).sum(2)); l=X@np.array([.3,.59,.11],np.float32)
    m=np.clip((.052-e)/.025,0,1)*np.clip((l-60)/50,0,1)*np.clip((X[...,0]-X[...,2]-18)/22,0,1)
    m=gaussian_filter(m,1.5)[...,None]
    Y=np.clip(X*(1+m*(k.astype(np.float32)-1)),0,255).astype(np.uint8)
    o=io.BytesIO(); Image.fromarray(Y).save(o,'JPEG',quality=94,subsampling=0) if g.j['images'][ib]['mimeType']=='image/jpeg' else Image.fromarray(Y).save(o,'PNG')
    z=o.getvalue(); g.b+=b'\0'*(-len(g.b)%4); v=g.j['bufferViews'][g.j['images'][ib]['bufferView']]; v['byteOffset']=len(g.b); v['byteLength']=len(z); g.b+=z; g.b+=b'\0'*(-len(g.b)%4)
    g.j['buffers'][0]['byteLength']=len(g.b); g.j['asset'].setdefault('extras',{})['skin']=1; g.save(dst or f)
    print(f,'首',B.round(),'→',H.round(),'倍',k.round(3),'肌の割合 %.1f%%'%(m.mean()*100),'頂点',int(bn.sum()),int(hn.sum()))
def tail(f,dst=None):
    """澪の束ねた髪：体の側の束の上の端が、四角い切り口のまま頭の側の束より太く、箱を背負ったように見えた。上へ行くほど細くして、頭の側の束の中へ入れる"""
    g=G(f)
    if g.j['asset'].get('extras',{}).get('tail'): print(f,'束は直し済み'); return
    P,J,W,I,names,IB,_=g.body('_body'); i,im=tex(g,g.pr); c=lum(at(np.asarray(im),g.acc(g.pr['attributes']['TEXCOORD_0']).astype(float)))
    m=(abs(P[:,0]-.013)<.05)&(P[:,1]>1.2)&((P[:,2]<-.1)|((P[:,2]<-.066)&(c<50)))
    fi,inv=weld(P); a=np.zeros(len(fi),bool); np.logical_or.at(a,inv,m)
    E=edges(inv[I])[0]; k=a.astype(float); n=np.bincount(E.ravel(),minlength=len(fi))   # the edge of it eased into the sweater: no teeth
    for _ in range(6): q=np.bincount(E[:,0],k[E[:,1]],len(fi))+np.bincount(E[:,1],k[E[:,0]],len(fi)); k=np.where(a,1,.5*k+.5*q/np.maximum(n,1))
    k=k[inv]; m=a[inv]
    t=np.clip((P[:,1]-1.23)/.11,0,1); t=t*t*(3-2*t)
    X=.002+(P[:,0]-.0135)*(.060/.077); Z=-.0885+(P[:,2]+.1015)*(.045/.066)
    e=np.clip((1.262-P[:,1])/.072,0,1); e=e*e*(3-2*e); xe=.012+(P[:,0]-.012)*(1-.62*e); ze=-.108+(P[:,2]+.108)*(1-.5*e)   # and its end drawn to a point
    Q=P.copy(); Q[:,0]+=((X-P[:,0])*t+(xe-P[:,0])*e)*k; Q[:,2]+=((Z-P[:,2])*t+(ze-P[:,2])*e)*k
    # pale streaks at its end (light painted into the picture): hair's own dark
    A=np.asarray(im).copy(); uv=g.acc(g.pr['attributes']['TEXCOORD_0']).astype(float); F=I[m[I].all(1)]; F=F[np.linalg.norm(P[F]-P[F[:,[1,2,0]]],axis=2).max(1)<.016]; dark=np.median(A.reshape(-1,3)[(lum(A.reshape(-1,3).astype(np.float32))<45)][::50],0)
    r=np.linspace(0,1,14); w=np.array([(u,v,1-u-v) for u in r for v in r if u+v<=1.0001]); h,wd=A.shape[:2]; M=np.zeros((h,wd),bool)
    p=np.einsum('wk,fkc->fwc',w,uv[F]).reshape(-1,2); M[np.clip((p[:,1]%1)*h,0,h-1).astype(int),np.clip((p[:,0]%1)*wd,0,wd-1).astype(int)]=True
    M=binary_dilation(M,iterations=2)&(A.astype(np.float32)@np.array([.3,.59,.11],np.float32)>58); A[M]=(dark*.8+A[M]*.2).astype(np.uint8)
    o=io.BytesIO(); Image.fromarray(A).save(o,'JPEG' if g.j['images'][i]['mimeType']=='image/jpeg' else 'PNG'); z=o.getvalue(); g.b+=b'\0'*(-len(g.b)%4)
    bv=g.j['bufferViews'][g.j['images'][i]['bufferView']]; bv['byteOffset']=len(g.b); bv['byteLength']=len(z); g.b+=z; g.b+=b'\0'*(-len(g.b)%4); g.j['buffers'][0]['byteLength']=len(g.b)
    ac=g.j['accessors'][g.pr['attributes']['POSITION']]; bv=g.j['bufferViews'][ac['bufferView']]; o=bv.get('byteOffset',0)+ac.get('byteOffset',0)
    b=Q.astype('<f4').tobytes(); g.b[o:o+len(b)]=b
    g.j['asset'].setdefault('extras',{})['tail']=1; g.save(dst or f); print(f,'束',int(m.sum()),'点')
WHO=['natsuki','taiga','kiryu','dusk/natsuki','dusk/taiga','dusk/kiryu','dusk/makoto','dusk/mio']
if __name__=='__main__':
    R=os.path.join(os.path.dirname(os.path.abspath(__file__)),'..','godot','assets')
    out=[a[6:] for a in sys.argv if a.startswith('--out=')]
    for f in WHO:
        p=os.path.join(R,f+'.glb')
        if os.path.exists(p): fix(p,os.path.join(out[0],f.replace('/','_')+'.glb') if out else None)
        if f=='dusk/mio' and os.path.exists(p): q=os.path.join(out[0],'dusk_mio.glb') if out else p; tail(q)
    print('SKIN_OK')
