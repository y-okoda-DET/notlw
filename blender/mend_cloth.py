"""服の裂けを直す（書き出したあと、Godot に取り込む前に、人物の .glb そのものを直す）：python3 blender/mend_cloth.py
2026-12-22（ユーザー「服の裂けも直したい」）。形は変えず、頂点の重みと、数ミリの縫い目の位置だけを直す。詳しくは NOTES.md の同じ日の項。
  1 縫い目：Tripo の体は、部品の縫い目ごとに面のふちが離れている（すき間 平均 0.5mm、広い所で 1cm）。曲げると向こうが透ける。ふちどうしを重ね、
    両側の重みを同じにする（seams, even）
  2 夏希と桐生の脇：袖の下側が脇から肘の近くまで胴の骨に付いていて、腕を上げると袖の一部が胴に残り、板になって背中へ突き出た。袖は腕の骨だけ、
    胴は胴の骨だけにして、脇の下の 7cm をなめらかにつなぐ（armpit）
  3 真琴の首：頭の側にセーターの襟の切れ端が付いていて、振り向くと襟から青い刃のように飛び出した。その面を消す（shards）
  4 真琴の襟ぐり：襟の内側の肌が、首から離れて紙の切れ端のように立っていた。首の面に沿わせる（collar）
直した .glb には印（asset.extras.cloth）を付け、二度は直さない。"""
import sys,os,io,struct,json,numpy as np
import scipy.sparse as sp, scipy.sparse.linalg as sl
from scipy.sparse.csgraph import connected_components
from scipy.spatial import cKDTree
CT={5120:'i1',5121:'u1',5122:'<i2',5123:'<u2',5125:'<u4',5126:'<f4'}; NC={'SCALAR':1,'VEC2':2,'VEC3':3,'VEC4':4,'MAT4':16}
class G:
    def __init__(s,p):
        b=open(p,'rb').read(); n=struct.unpack('<I',b[12:16])[0]; s.j=json.loads(b[20:20+n]); s.b=bytearray(b[28+n:])
    def acc(s,i):
        a=s.j['accessors'][i]; v=s.j['bufferViews'][a['bufferView']]; dt=np.dtype(CT[a['componentType']]); c=NC[a['type']]
        o=v.get('byteOffset',0)+a.get('byteOffset',0); st=v.get('byteStride',dt.itemsize*c)
        assert st==dt.itemsize*c
        x=np.frombuffer(s.b,dt,a['count']*c,o).reshape(a['count'],c)
        return x
    def save(s,dst):
        js=json.dumps(s.j,separators=(',',':')).encode(); js+=b' '*(-len(js)%4); bb=bytes(s.b)
        open(dst,'wb').write(b'glTF'+struct.pack('<II',2,28+len(js)+len(bb))+struct.pack('<II',len(js),0x4E4F534A)+js+struct.pack('<II',len(bb),0x004E4942)+bb)
    def body(s,suffix='_body'):
        for ni,n in enumerate(s.j['nodes']):
            if 'skin' in n and n['name'].endswith(suffix): break
        s.node=n; pr=s.j['meshes'][n['mesh']]['primitives'][0]; s.pr=pr; at=pr['attributes']
        P=s.acc(at['POSITION']).astype(float); J=s.acc(at['JOINTS_0']).astype(int); W=s.acc(at['WEIGHTS_0']).astype(float)
        I=s.acc(pr['indices']).reshape(-1,3).astype(int); sk=s.j['skins'][n['skin']]; names=[s.j['nodes'][k]['name'] for k in sk['joints']]
        IB=s.acc(sk['inverseBindMatrices']).reshape(-1,4,4).transpose(0,2,1).astype(float)
        return P,J,W,I,names,IB,sk['joints']
FING=('hand','thumb','index','middle','ring','pinky')
def weld(P):
    k=np.round(P*20000).astype(np.int64); _,fi,inv=np.unique(k,axis=0,return_index=True,return_inverse=True); return fi,inv.ravel()
def edges(T):
    E=np.sort(np.r_[T[:,[0,1]],T[:,[1,2]],T[:,[2,0]]],1); E=E[E[:,0]!=E[:,1]]; return np.unique(E,axis=0,return_counts=True)
def seams(p,T,reach=.0035,its=3):
    """the open edges that lie on each other are laid on each other: no light between them"""
    p=p.copy(); u,c=edges(T); B=u[c==1]; bv=np.unique(B)
    for it in range(its):
        a,b=p[B[:,0]],p[B[:,1]]; L=np.linalg.norm(b-a,axis=1); n=np.maximum(2,(L/.001).astype(int)+1)
        ei=np.repeat(np.arange(len(B)),n); o=np.concatenate([np.linspace(0,1,k) for k in n]); s=a[ei]+(b-a)[ei]*o[:,None]
        d,i=cKDTree(s).query(p[bv],k=24,distance_upper_bound=reach)
        ok=np.isfinite(d); ii=np.where(ok,i,0); e=ei[ii]; own=(B[e][:,:,0]==bv[:,None])|(B[e][:,:,1]==bv[:,None])
        good=ok&~own; has=good.any(1); j=good.argmax(1); t=s[ii[np.arange(len(bv)),j]]
        mv=bv[has]; D=t[has]-p[mv]; p[mv]+=D*(.5 if it<its-1 else 1.0); 
        if it==0: print('  open verts',len(bv),'with a partner',has.sum(),'mean gap mm',round(np.linalg.norm(D,axis=1).mean()*1000,2),'max',round(np.linalg.norm(D,axis=1).max()*1000,2))
    return p,bv
def even(p,F,bv,nrm,r=.004,its=3):
    """the seam's two sides carry the same weights"""
    t=cKDTree(p); pr=t.query_pairs(r,output_type='ndarray'); isb=np.zeros(len(p),bool); isb[bv]=1
    pr=pr[(isb[pr[:,0]]|isb[pr[:,1]])&((nrm[pr[:,0]]*nrm[pr[:,1]]).sum(1)>.2)]
    n=len(p); M=sp.coo_matrix((np.ones(2*len(pr)),(np.r_[pr[:,0],pr[:,1]],np.r_[pr[:,1],pr[:,0]])),(n,n)).tocsr()+sp.eye(n).tocsr()
    M=sp.diags(1/np.asarray(M.sum(1)).ravel())@M
    for _ in range(its): F=M@F
    return F
def armpit(p,T,F,nm,B):
    n=len(p); pos=lambda q:B[nm.index(q)]
    E,_=edges(T); L=np.linalg.norm(p[E[:,0]]-p[E[:,1]],axis=1)
    pr=cKDTree(p).query_pairs(.002,output_type='ndarray'); E=np.r_[E,pr]; L=np.r_[L,np.full(len(pr),1e-4)]
    lat=pos('upperarm_l')-pos('upperarm_r'); lat[1]=0; lat/=np.linalg.norm(lat); mid=(pos('upperarm_l')+pos('upperarm_r'))/2
    fre=np.zeros(n,bool); top=np.zeros(n); A0=F.copy(); F=F.copy()
    for s,sg in (('l',1),('r',-1)):
        ar=np.array([x.startswith(('upperarm','lowerarm')+FING) and x.endswith('_'+s) for x in nm])
        S=pos('upperarm_'+s); ax=pos('lowerarm_'+s)-S; LL=np.linalg.norm(ax); ax/=LL
        x=(p-mid)@lat*sg; y=p[:,1]; u=(p-S)@ax; r=np.linalg.norm((p-S)-np.outer(u,ax),axis=1); xs=abs((S-mid)@lat); cr=None
        for h in np.arange(S[1]-.02,S[1]-.30,-.004):
            q=np.sort(x[(abs(y-h)<.010)&(x>xs-.10)]); d=np.diff(q)
            if len(d) and d.max()>.018 and q[d.argmax()]<xs+.10: cr=(q[d.argmax()]+d.max()/2,h); break
        if cr is None: print('  ',s,'no armpit'); continue
        cu=((mid+lat*sg*cr[0]+np.array([0,cr[1]-mid[1],0]))-S)@ax
        sleeve=(u>cu+.065)&(r<.16)&((x>cr[0])|(y>=cr[1]+.005)); body=(x<cr[0])&(y<cr[1]-.02)
        o=F[sleeve]*ar; t=o.sum(1); o[t<.05]=0; o[t<.05,nm.index('upperarm_'+s)]=1; F[sleeve]=o/o.sum(1,keepdims=True)
        b=F[body]*~ar; t=b.sum(1); b[t<.05,nm.index('spine_03')]=1; F[body]=b/b.sum(1,keepdims=True)
        fre|=(~sleeve)&(~body)&(x>xs-.13)&(y>cr[1]-.03)&(u<cu+.09)&(r<.2)
        z=np.clip((y-(S[1]-.06))/.09,0,1); z=z*z*(3-2*z); q=np.clip((np.hypot(x-cr[0],y-cr[1])-.10)/.06,0,1); q=q*q*(3-2*q); top=np.maximum(top,np.maximum(z,q)*(x>0))
        print('  armpit',s,np.round(cr,3),'free',fre.sum())
    w=1/np.maximum(L,5e-5); M=sp.coo_matrix((np.r_[w,w],(np.r_[E[:,0],E[:,1]],np.r_[E[:,1],E[:,0]])),(n,n)).tocsr(); Lp=sp.diags(np.asarray(M.sum(1)).ravel())-M
    f=np.where(fre)[0]; k=np.where(~fre)[0]
    X=np.clip(sl.splu((Lp[f][:,f]+1e-9*sp.eye(len(f))).tocsc()).solve(-(Lp[f][:,k]@F[k])),0,None); q=X.sum(1)<.5; X[q]=F[f][q]; F[f]=X
    F=F*(1-top[:,None])+A0*top[:,None]; return F/F.sum(1,keepdims=True)
def mend(src,dst,pit=False,reach=.0035):
    g=G(src); P,J,W,I,nm,IB,jo=g.body(); B=np.linalg.inv(IB)[:,:3,3]; print(src.split('assets/')[-1])
    fi,inv=weld(P); p=P[fi].copy(); T=inv[I]; n=len(p); at=g.pr['attributes']
    N=g.acc(at['NORMAL']).astype(float); F=np.zeros((n,len(nm)))
    for k in range(4): np.add.at(F,(np.arange(n),J[fi][:,k]),W[fi][:,k])
    F/=F.sum(1,keepdims=True); out={}
    if reach:
        p2,bv=seams(p,T,reach); F=even(p2,F,bv,N[fi],max(.004,reach))
        P2=P+(p2-p)[inv]; p=p2; out['P']=P2
    if pit: F=armpit(p,T,F,nm,B)
    o=np.argsort(-F,1)[:,:4]; v=np.take_along_axis(F,o,1); v/=v.sum(1,keepdims=True)
    def put(i,x):
        a=g.j['accessors'][i]; bv=g.j['bufferViews'][a['bufferView']]; dt=np.dtype(CT[a['componentType']]); q=x.astype(dt).tobytes(); o0=bv.get('byteOffset',0)+a.get('byteOffset',0); g.b[o0:o0+len(q)]=q
        if 'min' in a: a['min']=x.astype(dt).min(0).tolist(); a['max']=x.astype(dt).max(0).tolist()
    put(at['JOINTS_0'],o[inv]); put(at['WEIGHTS_0'],v[inv])
    if 'P' in out: put(at['POSITION'],out['P'])
    if 'I' in out: put(g.pr['indices'],out['I'].reshape(-1,1))
    g.save(dst)
def shards(src,dst):
    """the head came with bits of the sweater's collar on its neck; they stay with the head when it turns, and stand out of the
    collar as blades: the head's cloth-coloured (blue) faces under the chin go"""
    from PIL import Image
    g=G(src); P,J,W,I,nm,IB,jo=g.body('_head'); nk=np.linalg.inv(IB)[nm.index('neck_01')][:3,3]; at=g.pr['attributes']; uv=g.acc(at['TEXCOORD_0'])
    m=g.j['materials'][g.pr['material']]; im=g.j['images'][g.j['textures'][m['pbrMetallicRoughness']['baseColorTexture']['index']]['source']]; bv=g.j['bufferViews'][im['bufferView']]; o=bv.get('byteOffset',0)
    A=np.asarray(Image.open(io.BytesIO(bytes(g.b[o:o+bv['byteLength']]))).convert('RGB')).astype(int); h,w=A.shape[:2]
    c=uv[I].mean(1)%1; q=A[np.minimum((c[:,1]*h).astype(int),h-1),np.minimum((c[:,0]*w).astype(int),w-1)]
    y=P[I][:,:,1].min(1)-nk[1]; r=np.linalg.norm((P[I].mean(1)-nk)[:,[0,2]],axis=1)
    kill=(y<.02)&(q[:,2]>q[:,0]+6)&(q.sum(1)>150); kill|=(y<-.02)&(r>.075); print('  head: blades',kill.sum(),'of',(y<.02).sum())
    X=I.copy(); X[kill]=X[kill][:,:1]; a=g.j['accessors'][g.pr['indices']]; bv=g.j['bufferViews'][a['bufferView']]; o=bv.get('byteOffset',0)+a.get('byteOffset',0); b=X.reshape(-1).astype(CT[a['componentType']]).tobytes(); g.b[o:o+len(b)]=b; g.save(dst)
def skin_of(g,suf):
    """faces of a part and the colour each one shows"""
    from PIL import Image
    P,J,W,I,nm,IB,jo=g.body(suf); uv=g.acc(g.pr['attributes']['TEXCOORD_0'])
    m=g.j['materials'][g.pr['material']]; im=g.j['images'][g.j['textures'][m['pbrMetallicRoughness']['baseColorTexture']['index']]['source']]; bv=g.j['bufferViews'][im['bufferView']]; o=bv.get('byteOffset',0)
    A=np.asarray(Image.open(io.BytesIO(bytes(g.b[o:o+bv['byteLength']]))).convert('RGB')).astype(int); h,w=A.shape[:2]; c=uv[I].mean(1)%1
    return P,I,nm,IB,A[np.minimum((c[:,1]*h).astype(int),h-1),np.minimum((c[:,0]*w).astype(int),w-1)]
def collar(src,dst):
    """the skin inside the sweater's neck stood off the neck with a torn edge, like paper: it is laid on the neck"""
    g=G(src)
    P,I,nm,IB,q=skin_of(g,'_body'); pr=g.pr; nk=np.linalg.inv(IB)[nm.index('neck_01')][:3,3]
    C=P[I].mean(1)-nk; r=np.hypot(C[:,0],C[:,2]); skin=(q[:,0]>q[:,2]+15)&(abs(C[:,1])<.12)&(r<.16)
    Ph,Ih,_,_,qh=skin_of(g,'_head'); Ch=Ph[Ih].mean(1)-nk; hs=(qh[:,0]>qh[:,2]+15)&(qh.sum(1)>330)&(Ch[:,1]<.02)&(np.hypot(Ch[:,0],Ch[:,2])<.09)
    H=np.unique(Ih[hs]); fi,inv=weld(P); p=P[fi].copy(); T=inv[I]
    sv=np.unique(T[skin]); y=p[sv][:,1]-nk[1]; w=np.clip((y+.046)/.020,0,1); w=w*w*(3-2*w)
    d,i=cKDTree(Ph[H]).query(p[sv]); t=Ph[H][i]
    cen=Ph[H].mean(0); inn=np.c_[cen[0]-t[:,0],0*y,cen[2]-t[:,2]]; inn/=np.linalg.norm(inn,axis=1)[:,None]
    t=t+inn*.002; print('  collar: flap verts',len(sv),'moved',(w>.01).sum(),'mean mm',(d*w).mean()*1000,'max',d.max()*1000)
    p[sv]+=(t-p[sv])*w[:,None]
    # keep the flap smooth
    E,_=edges(T[skin]); idx=-np.ones(len(p),int); idx[sv]=np.arange(len(sv)); e=idx[E]
    A=sp.coo_matrix((np.ones(2*len(e)),(np.r_[e[:,0],e[:,1]],np.r_[e[:,1],e[:,0]])),(len(sv),)*2).tocsr(); A=sp.diags(1/np.maximum(np.asarray(A.sum(1)).ravel(),1))@A
    free=(w>.05)&(w<.95)
    for _ in range(12): x=A@p[sv]; p[sv[free]]=x[free]
    tn=np.cross(p[T[:,1]]-p[T[:,0]],p[T[:,2]]-p[T[:,0]]); N=np.zeros_like(p)
    for k in range(3): np.add.at(N,T[:,k],tn)
    N/=np.maximum(np.linalg.norm(N,axis=1)[:,None],1e-12)
    g.body('_body'); at=g.pr['attributes']; NN=g.acc(at['NORMAL']).astype(float).copy(); mv=np.zeros(len(p),bool); mv[sv[w>.01]]=1; NN[mv[inv]]=N[inv][mv[inv]]
    def put(i,x):
        a=g.j['accessors'][i]; bv=g.j['bufferViews'][a['bufferView']]; b=x.astype(CT[a['componentType']]).tobytes(); o=bv.get('byteOffset',0)+a.get('byteOffset',0); g.b[o:o+len(b)]=b
        if 'min' in a: a['min']=x.astype('f4').min(0).tolist(); a['max']=x.astype('f4').max(0).tolist()
    put(at['POSITION'],p[inv]); put(at['NORMAL'],NN)
    g.save(dst)
WHO=[('natsuki',.0035),('taiga',.0035),('kiryu',.0035),('dusk/natsuki',.0035),('dusk/taiga',.0035),('dusk/kiryu',.0035),('dusk/makoto',.012),('dusk/mio',.0035)]
if __name__=='__main__':
    A=os.path.join(os.path.dirname(os.path.abspath(__file__)),'..','godot','assets')
    for f,r in WHO:
        d=os.path.join(A,f+'.glb')
        if not os.path.exists(d): print(f,'なし'); continue
        g=G(d)
        done=g.j['asset'].get('extras',{}).get('cloth',0)
        if done>=(2 if 'makoto' in f else 1): print(f,'直し済み'); continue
        if not done:
            mend(d,d,pit='natsuki' in f or 'kiryu' in f,reach=r)
            if 'makoto' in f: shards(d,d)
        if 'makoto' in f: collar(d,d)
        g=G(d); g.j['asset'].setdefault('extras',{})['cloth']=2 if 'makoto' in f else 1; g.save(d)
    print('CLOTH_OK')
