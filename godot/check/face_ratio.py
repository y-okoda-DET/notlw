"""顔の縦横の比が、動かしたときに元の顔（休みの形）から変わっていないかを測る：python3 godot/check/face_ratio.py <snap の log.txt>
snaps の行に bones を足して撮ると、頭・首・胸の骨の動きが SNAPBONE に出る（snap.gd）。頭の網の重みで同じように動かし、
  縦＝眉間の上の点からあごの先まで、横＝ほおの左右の幅。元を 100 とした縦・横・比（縦/横）を出す。±2% を超えたら ×。"""
import sys,os,re,numpy as np
sys.path.insert(0,os.path.join(os.path.dirname(os.path.abspath(__file__)),'..','..','blender'))
from mend_cloth import G
A=os.path.join(os.path.dirname(os.path.abspath(__file__)),'..','assets')
def head(f):
    g=G(os.path.join(A,f)); V=[];J=[];W=[];N=None
    for n in g.j['nodes']:
        if 'skin' in n and n['name'].endswith('_head'):
            sk=g.j['skins'][n['skin']]; N=[g.j['nodes'][i]['name'] for i in sk['joints']]; IB=g.acc(sk['inverseBindMatrices']).reshape(-1,4,4).transpose(0,2,1)
            for q in g.j['meshes'][n['mesh']]['primitives']:
                t=q['attributes']; V.append(g.acc(t['POSITION']).astype(float)); J.append(g.acc(t['JOINTS_0']).astype(int)); W.append(g.acc(t['WEIGHTS_0']).astype(float))
    V,J,W=map(np.concatenate,(V,J,W)); hb=np.linalg.inv(IB[N.index('head')])[:3,3]; p=V-hb
    w=np.zeros((len(V),3))
    for k,b in enumerate(('head','neck_01','spine_03')): w[:,k]=(W*(J==N.index(b))).sum(1)
    w/=np.maximum(w.sum(1,keepdims=True),1e-9)
    # the bind poses face different ways: forward is away from the neck bone, which sits behind the head's
    nb=np.linalg.inv(IB[N.index('neck_01')])[:3,3]-hb; f=-nb*[1,0,1]; f/=np.linalg.norm(f); s=np.cross([0,1,0],f); q=np.c_[p@s,p[:,1],p@f]
    x0=np.median(q[np.abs(q[:,1]+.02)<.01][:,0]); mid=np.abs(q[:,0]-x0)<.01; front=lambda y:q[mid&(np.abs(q[:,1]-y)<.004),2].max(initial=-9)
    y=-.02
    while y>-.11 and front(y-.004)>front(y)-.014: y-=.004   # the chin: below it the front edge falls back under the jaw
    c=np.where(mid&(np.abs(q[:,1]-y)<.004)&(q[:,2]>front(y)-.008))[0]; b=np.where(mid&(np.abs(q[:,1]-.045)<.006)&(q[:,2]>front(.045)-.01))[0]
    k=np.where((np.abs(q[:,1]+.02)<.006)&(q[:,2]>front(-.02)-.075))[0]; k=k[np.argsort(q[k,0])]; n=max(3,len(k)//30); l,r=k[:n],k[-n:]
    return V,w,(c,b,l,r)
def size(V,ix): c,b,l,r=(V[i].mean(0) for i in ix); return np.linalg.norm(b-c),np.linalg.norm(l-r)
H={}; D={}
for L in open(sys.argv[1],errors='ignore'):
    m=re.match(r'SNAPBONE (\S+) (\S+) (\S+) (\S+) ?(\S*)',L)
    if m: D.setdefault((m[1],m[2],m[5] or 'dusk/%s.glb'%m[2]),{})[m[3]]=np.array([float(x) for x in m[4].split(',')]).reshape(4,3)
bad=0
for (s,who,f),B in D.items():
    if f not in H: H[f]=head(f)
    V,w,ix=H[f]; Q=sum(w[:,[k]]*(V@B[b][:3]+B[b][3]) for k,b in enumerate(('head','neck_01','spine_03')))
    h0,w0=size(V,ix); h1,w1=size(Q,ix); r=(h1/w1)/(h0/w0)*100; x=abs(r-100)>2; bad+=x
    print('%-9s %-8s 縦 %.1f 横 %.1f 比 %.1f %s'%(s,who,h1/h0*100,w1/w0*100,r,'×' if x else '○'))
print('顔の比 '+('×' if bad else '○'),len(D),'件')
