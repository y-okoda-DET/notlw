"""真琴の服の、袖と胴のつながりを直す（mend_norm.py のあと、Godot に取り込む前に）：python3 blender/mend_arm.py
2027-01-02（人物の体の一覧 21「真琴の肩の服が裂けて板のように立つ」、ユーザー「1,3,9,12,17,21,30をなおして」）。
もらった体は腕を下ろした形で作られていて、(1) 袖と脇腹の布がくっついた三角があり、腕を前へ出すと膜になって伸びた。(2) 腕の骨の効きが肩甲骨と脇の所で急に切れ、そこで布が裂けた。
  (1) ひじから先と胴を結ぶ三角をつぶす（描かれなくなる）。(2) 効きを、布の面に沿ってなだらかにする。服の形は変えない。
直した .glb には印（asset.extras.arm）を付け、二度は直さない。"""
import sys,os,numpy as np,scipy.sparse as sp
from scipy.sparse.csgraph import connected_components
from scipy.spatial import cKDTree
sys.path.insert(0,os.path.dirname(os.path.abspath(__file__)))
from mend_cloth import G,weld,edges
from mend_neck import put
FORE=('lowerarm','hand','thumb','index','middle','ring','pinky')
def fix(f,dst=None,cut=.18,end=.10,rings=14,rounds=60):
    g=G(f)
    if g.j['asset'].get('extras',{}).get('arm'): print(f,'直し済み'); return
    P,J,W,I,names,IB,_=g.body('_body'); a=g.pr['attributes']; I=I.copy(); nm=np.array(names); nb=len(nm)
    F=np.zeros((len(P),nb)); np.add.at(F,(np.repeat(np.arange(len(P)),4),J.ravel()),W.ravel())
    fi,inv=weld(P); pr=cKDTree(P[fi]).query_pairs(3e-4,output_type='ndarray'); _,l=connected_components(sp.coo_matrix((np.ones(len(pr)),pr.T),shape=(len(fi),)*2),directed=False); inv=l[inv]; m=l.max()+1   # (点の丸めで分かれた同じ点も1つに)
    H=np.zeros((m,nb)); np.add.at(H,inv,F); H/=H.sum(1,keepdims=True); T=inv[I]
    low=H[:,[k for k,n in enumerate(nm) if n.startswith(FORE)]].sum(1); arm=low+H[:,[k for k,n in enumerate(nm) if n.startswith('upperarm')]].sum(1)
    bad=(np.ptp(low[T],axis=1)>cut)&(arm[T].min(1)<.5); I[bad]=I[bad][:,:1]; T=T[~bad]
    hot=np.zeros(m,bool); hot[T[np.ptp(arm[T],axis=1)>end].ravel()]=1
    for _ in range(rings): hot[T[hot[T].any(1)].ravel()]=1
    E=np.unique(np.sort(np.r_[T[:,:2],T[:,1:],T[:,[0,2]]],axis=1),axis=0); E=E[E[:,0]!=E[:,1]]
    u,cn=edges(T); bv=np.unique(u[cn==1]); C=np.zeros((m,3)); C[inv]=P; near=cKDTree(C[bv]).query_pairs(.006,output_type='ndarray'); near=bv[near]; E=np.r_[E,np.repeat(near,3,0)]   # 切れ目の両側も、つながった布として動かす
    A=sp.coo_matrix((np.ones(len(E)*2),(np.r_[E[:,0],E[:,1]],np.r_[E[:,1],E[:,0]])),shape=(m,m)).tocsr(); A=sp.diags(1/np.maximum(np.asarray(A.sum(1)).ravel(),1))@A; z=np.asarray((A!=0).sum(1)).ravel()>0; h=hot&z
    for _ in range(rounds): Q=.4*H+.6*(A@H); H=np.where(h[:,None],Q,H)
    K=H[inv]; j4=np.argsort(-K,1)[:,:4]; w4=np.take_along_axis(K,j4,1); w4/=w4.sum(1,keepdims=True); ch=h[inv]; J2=J.copy(); W2=W.copy(); J2[ch]=j4[ch]; W2[ch]=w4[ch]
    put(g,a['JOINTS_0'],J2.astype('u1')); put(g,a['WEIGHTS_0'],W2.astype('<f4')); ia=g.j['accessors'][g.pr['indices']]; mm=(ia.pop('min',0),ia.pop('max',0)); put(g,g.pr['indices'],I.astype({5125:'<u4',5123:'<u2'}[ia['componentType']]).reshape(-1,1))
    g.j['asset'].setdefault('extras',{})['arm']=1; g.save(dst or f)
    print(f,'つぶした三角',int(bad.sum()),'、なだらかにした点',int(h.sum()),'、残る急な所 %.2f → %.2f'%(np.ptp(arm[T],axis=1).max(),np.ptp(H[:,[k for k,n in enumerate(nm) if n.startswith(FORE+('upperarm',))]].sum(1)[T],axis=1).max()))
WHO=['dusk/makoto']
if __name__=='__main__':
    R=os.path.join(os.path.dirname(os.path.abspath(__file__)),'..','godot','assets'); out=[a[6:] for a in sys.argv if a.startswith('--out=')]
    for f in WHO:
        p=os.path.join(R,f+'.glb')
        if os.path.exists(p): fix(p,out[0] if out else None)
    print('ARM_OK')
