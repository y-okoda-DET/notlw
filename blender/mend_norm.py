"""服と手の黒いひび・小さな三角の影を消す（mend_neck.py のあと、Godot に取り込む前に、人物の .glb の面の向きを直す）：python3 blender/mend_norm.py
2026-12-23（独立の見直し「Tシャツの脇と背中に細い黒い切れ目」、ユーザー「服の裂けも直したい」「前からある形の不自然さ」）。穴でも、絵の汚れでも、凹凸の絵でもなく、
頂点の面の向き（法線）が、部品の縫い目や細い面のところで周りと食い違い、そこだけ光が当たらずに黒いひびに見えていた。手のひらの角ばった影も同じ。
  1 頂点の向きを、まわり 1cm（肌は 5mm）の面の向きの平均（大きく逆を向く面は数えない）にする。
  2 裏返しの小さな面（1体に 200〜600枚、ほとんどが 1mm四方）は、表に返す。そこだけ真っ黒な三角に見えていた。
形と重みと絵は変えない。
直した .glb には印（asset.extras.norm）を付け、二度は直さない。"""
import sys,os,numpy as np
from scipy.spatial import cKDTree
sys.path.insert(0,os.path.dirname(os.path.abspath(__file__)))
from mend_cloth import G,weld
from mend_neck import put
from mend_skin import tex,at,lum
un=lambda v:v/np.maximum(np.linalg.norm(v,axis=1,keepdims=True),1e-12)
def direct(p,T,r1,r2):   # what the surface itself says at each point, agreed with its neighbours
    m=len(p); fn=np.cross(p[T[:,1]]-p[T[:,0]],p[T[:,2]]-p[T[:,0]]); ar=np.linalg.norm(fn,axis=1); v=np.zeros((m,3)); w=np.zeros(m)
    for j in range(3): np.add.at(v,T[:,j],fn); np.add.at(w,T[:,j],ar)
    v0=un(v); D=cKDTree(p).sparse_distance_matrix(cKDTree(p),r1,output_type='coo_matrix'); i=np.r_[D.row,np.arange(m)]; k=np.r_[D.col,np.arange(m)]; d=np.r_[D.data,np.zeros(m)]; i,j=np.unique(np.stack([i,k],1),axis=0,return_index=True); k=i[:,1]; i=i[:,0]; d=d[j]
    ref=v0.copy()
    for r in (r1,r1,r2,r2):
        s=d<r; ii,kk=i[s],k[s]; c=(ref[ii]*v0[kk]).sum(1); q=np.clip(c,0,1)*(1-(d[s]/r)**2)*(w[kk]+1e-9); n=np.zeros((m,3)); np.add.at(n,ii,v0[kk]*q[:,None]); ref=np.where(np.linalg.norm(n,axis=1,keepdims=True)>1e-12,un(n),ref)
    return ref,w,i,k,d
def fix(f,dst=None):
    g=G(f)
    if g.j['asset'].get('extras',{}).get('norm'): print(f,'直し済み'); return
    P,J,W,I,*_=g.body('_body'); a=g.pr['attributes']; N=un(g.acc(a['NORMAL']).astype(float))
    _,im=tex(g,g.pr); c=at(np.asarray(im),g.acc(a['TEXCOORD_0']).astype(float)); sk=(c[:,0]>c[:,1]+6)&(c[:,1]>c[:,2])&(lum(c)>70)&(c[:,0]-c[:,2]>14)
    fi,inv=weld(P); p=P[fi]; m=len(p); T=inv[I]; skin=np.zeros(m,bool); np.logical_or.at(skin,inv,sk) if f.split('/')[-1].split('_')[-1][:4] not in('mio.','nats','mako') else None
    ref=direct(p,T,.012,.005)[0]; rb=.006 if 'kiryu' in f else .010; big=direct(p,T,rb+.004,rb)[0]; ref=np.where(skin[:,None],ref,big); new=ref[inv]   # rb: Kiryu's buttons and pocket keep their edges
    fn=np.cross(p[T[:,1]]-p[T[:,0]],p[T[:,2]]-p[T[:,0]]); back=(un(fn)*un(ref[T].sum(1))).sum(1)<-.2; I2=I.copy(); I2[back]=I2[back][:,::-1]
    # where the file's own direction was already right (within 12 degrees) it stays: fine folds keep their shape
    b=(N*new).sum(1); k=np.clip((np.cos(np.radians(8))-b)/(np.cos(np.radians(8))-np.cos(np.radians(20))),0,1)[:,None]; M=un(N*(1-k)+new*k)
    M=np.where((np.linalg.norm(N*(1-k)+new*k,axis=1,keepdims=True)>.05),M,new)
    ia=g.j['accessors'][g.pr['indices']]; ia.pop('min',None); ia.pop('max',None); put(g,g.pr['indices'],I2.astype({5123:'<u2',5125:'<u4'}[ia['componentType']]).reshape(-1,1)); put(g,a['NORMAL'],M.astype('<f4')); g.j['asset'].setdefault('extras',{})['norm']=1; g.save(dst or f); print(f,'点',len(P),'20度より大きく直した点 %d（%.1f%%）、60度より大きい %d、返した面 %d'%((b<.94).sum(),(b<.94).mean()*100,(b<.5).sum(),back.sum()))
WHO=['taiga','kiryu','natsuki','dusk/taiga','dusk/kiryu','dusk/natsuki','dusk/makoto','dusk/mio']
if __name__=='__main__':
    R=os.path.join(os.path.dirname(os.path.abspath(__file__)),'..','godot','assets'); out=[a[6:] for a in sys.argv if a.startswith('--out=')]
    for f in WHO:
        p=os.path.join(R,f+'.glb')
        if out: q=os.path.join(out[0],f.replace('/','_')+'.glb'); p=q if os.path.exists(q) else p
        if os.path.exists(p): fix(p,os.path.join(out[0],f.replace('/','_')+'.glb') if out else None)
    print('NORM_OK')
