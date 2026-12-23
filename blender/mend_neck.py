"""首の継ぎ目を閉じる（mend_skin.py のあと、Godot に取り込む前に、人物の .glb の形を直す）：python3 blender/mend_neck.py
2026-12-23（独立の見直し「大河のあごの下に赤い段と隙間」、ユーザー、試作349「前からある形の不自然さをはじめ、仕上げで直すものもここで直したい」）。
体の側の首は、頭の側の首より太い筒のまま切れていて（すき間 7〜26mm）、頭を筒に差した人形に見え、横からは向こうが透けた。
  体の首の切り口（ふち）を頭の側の面に付くまで寄せ、下へ 4cm でなめらかに元の形へ戻す。重みもふちでは頭の側と同じにする（振り向いても離れない）。
直した .glb には印（asset.extras.neck）を付け、二度は直さない。"""
import sys,os,numpy as np
from scipy.spatial import cKDTree
sys.path.insert(0,os.path.dirname(os.path.abspath(__file__)))
from mend_cloth import G,weld,edges
from mend_skin import tex,at,lum
def put(g,i,x):
    a=g.j['accessors'][i]; v=g.j['bufferViews'][a['bufferView']]; o=v.get('byteOffset',0)+a.get('byteOffset',0); b=x.tobytes(); g.b[o:o+len(b)]=b
    if 'min' in a: a['min']=[float(q) for q in x.min(0)]; a['max']=[float(q) for q in x.max(0)]
def sample(V,T,step=.0012):   # points all over the head's lower faces, with the corner they are nearest to
    A,B,C=V[T[:,0]],V[T[:,1]],V[T[:,2]]; L=np.linalg.norm(np.stack([B-A,C-B,A-C]),axis=2).max(0); S=[V];K=[np.arange(len(V))]
    for n in (2,4,8):
        m=(L>step*n/2)&(L<=step*n if n<8 else True)
        for a in range(n+1):
            for b in range(n+1-a):
                w=np.array([a,b,n-a-b])/n; S.append(A[m]*w[0]+B[m]*w[1]+C[m]*w[2]); K.append(T[m][:,w.argmax()])
    return np.concatenate(S),np.concatenate(K)
def fix(f,dst=None,reach=.034,band=.042,sink=.0015):
    g=G(f)
    if g.j['asset'].get('extras',{}).get('neck'): print(f,'直し済み'); return
    P,J,W,I,names,IB,_=g.body('_body'); a=g.pr['attributes']; N=g.acc(a['NORMAL']).astype(float)
    _,im=tex(g,g.pr); c=at(np.asarray(im),g.acc(a['TEXCOORD_0']).astype(float)); sk=(c[:,0]>c[:,1]+6)&(c[:,1]>c[:,2])&(lum(c)>70)&(c[:,0]-c[:,2]>14)
    HV=[];HN=[];HJ=[];HW=[];HT=[];o=0
    for n in g.j['nodes']:
        if 'skin' in n and not n['name'].endswith('_body'):
            assert g.j['skins'][n['skin']]['joints']==g.j['skins'][g.node['skin']]['joints']
            for q in g.j['meshes'][n['mesh']]['primitives']:
                t=q['attributes']; HV.append(g.acc(t['POSITION']).astype(float)); HN.append(g.acc(t['NORMAL']).astype(float)); HJ.append(g.acc(t['JOINTS_0']).astype(int)); HW.append(g.acc(t['WEIGHTS_0']).astype(float))
                HT.append(g.acc(q['indices']).reshape(-1,3).astype(int)+o); o+=len(HV[-1])
    HV,HN,HJ,HW,HT=map(np.concatenate,(HV,HN,HJ,HW,HT)); hb=np.linalg.inv(IB[names.index('head')])[:3,3]
    low=(HV[HT][:,:,1].min(1)<hb[1]+.03); S,K=sample(HV,HT[low]); ht=cKDTree(S)
    fi,inv=weld(P); T=inv[I]; p=P[fi]; m=len(p); s=np.zeros(m,bool); np.logical_or.at(s,inv,sk)
    u,cn=edges(T); bv=np.unique(u[cn==1]); d,_=ht.query(p[bv]); ax=np.linalg.norm((p[bv]-hb)[:,[0,2]],axis=1)
    rim=bv[(d<reach)&(ax<.10)&s[bv]&(p[bv,1]>hb[1]-.16)]
    # only the top of the neck: a rim point with the neck's own skin close above it is a hole's edge
    if len(rim)<12: print(f,'首のふちが見つからない',len(rim)); return
    top=np.array([p[rim][np.linalg.norm((p[rim]-q)[:,[0,2]],axis=1)<.03][:,1].max() for q in p[rim]]); rim=rim[p[rim,1]>top-.022]
    D0,i0=ht.query(p[rim]); goal=S[i0]-HN[K[i0]]*sink; rt=cKDTree(p[rim])
    dd,ii=rt.query(p,k=min(10,len(rim)),distance_upper_bound=band*1.6); ok=np.isfinite(dd); ii=np.where(ok,ii,0)
    w=np.where(ok,1/(dd+.0015)**2,0); w/=np.maximum(w.sum(1,keepdims=True),1e-9); mv=((goal-p[rim])[ii]*w[...,None]).sum(1)
    t=np.clip(1-dd[:,0]/band,0,1); t=np.where(np.isfinite(t),t,0); t=t*t*(3-2*t)*s
    E=u; k=np.bincount(E.ravel(),minlength=m); r=np.zeros(m,bool); r[rim]=1
    for _ in range(8): q=np.bincount(E[:,0],t[E[:,1]],m)+np.bincount(E[:,1],t[E[:,0]],m); t=np.where(r,1,np.where(t>0,.5*t+.5*q/np.maximum(k,1),0))
    Q=p+mv*t[:,None]; Q[rim]=goal
    X=Q[inv]; tt=t[inv]
    fn=np.cross(Q[T[:,1]]-Q[T[:,0]],Q[T[:,2]]-Q[T[:,0]]); f0=np.cross(p[T[:,1]]-p[T[:,0]],p[T[:,2]]-p[T[:,0]]); n1=np.zeros((m,3)); n0=np.zeros((m,3))
    for j in range(3): np.add.at(n1,T[:,j],fn); np.add.at(n0,T[:,j],f0)
    un=lambda v:v/np.maximum(np.linalg.norm(v,axis=1,keepdims=True),1e-12); hn=np.zeros((m,3)); _,ih=ht.query(Q); hn=HN[K[ih]]; e=(np.clip((t-.6)/.4,0,1)*((un(n1)*hn).sum(1)>.2))[:,None]
    M=np.where(tt[:,None]>.01,un(un(N+(un(n1)-un(n0))[inv])*(1-e[inv])+hn[inv]*e[inv]),N)
    F=np.zeros((len(P),len(names))); np.add.at(F,(np.repeat(np.arange(len(P)),4),J.ravel()),W.ravel()); H=np.zeros((m,len(names))); np.add.at(H,(np.repeat(np.arange(m),4),HJ[K[ih]].ravel()),HW[K[ih]].ravel())
    F=F*(1-tt[:,None])+H[inv]*tt[:,None]; j4=np.argsort(-F,1)[:,:4]; w4=np.take_along_axis(F,j4,1); w4/=w4.sum(1,keepdims=True); ch=tt>.001
    J2=J.copy();W2=W.copy();J2[ch]=j4[ch];W2[ch]=w4[ch]
    put(g,a['POSITION'],X.astype('<f4')); put(g,a['NORMAL'],M.astype('<f4')); put(g,a['JOINTS_0'],J2.astype('u1')); put(g,a['WEIGHTS_0'],W2.astype('<f4'))
    g.j['asset'].setdefault('extras',{})['neck']=1; g.save(dst or f)
    print(f,'ふち',len(rim),'点、すき間 mm 中央 %.1f 最大 %.1f →'%(np.median(D0)*1000,D0.max()*1000),'%.1f'%(ht.query(Q[rim])[0].max()*1000),'動いた点',int((t>.01).sum()))
WHO=['taiga','natsuki','dusk/taiga','dusk/natsuki']
if __name__=='__main__':
    R=os.path.join(os.path.dirname(os.path.abspath(__file__)),'..','godot','assets'); out=[a[6:] for a in sys.argv if a.startswith('--out=')]
    for f in WHO:
        p=os.path.join(R,f+'.glb')
        if os.path.exists(p): fix(p,os.path.join(out[0],f.replace('/','_')+'.glb') if out else None)
    print('NECK_OK')
