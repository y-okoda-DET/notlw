import numpy as np,sys
from PIL import Image
from scipy.spatial import cKDTree
def load(k):
    V=[];T=[];F=[]
    for l in open(f'{k}_0.obj'):
        a=l.split()
        if a[0]=='v':V.append(a[1:])
        elif a[0]=='t':T.append(a[1:])
        else:F.append(a[1:])
    return np.array(V,float),np.array(T,float),np.array(F,int)
def pos(k,N):
    """N x N map of rest-pose positions, from the UVs"""
    V,T,F=load(k); P=np.full((N,N,3),np.nan)
    uv=(T%1.0001)*N-0.5
    for f in F:
        t=uv[f]; lo=np.floor(t.min(0)).astype(int); hi=np.ceil(t.max(0)).astype(int)
        if (hi-lo).max()>200: continue
        lo=np.clip(lo,0,N-1);hi=np.clip(hi,0,N-1)
        x,y=np.meshgrid(np.arange(lo[0],hi[0]+1),np.arange(lo[1],hi[1]+1))
        a,b,c=t; d=(b[1]-c[1])*(a[0]-c[0])+(c[0]-b[0])*(a[1]-c[1])
        if abs(d)<1e-9: continue
        w0=((b[1]-c[1])*(x-c[0])+(c[0]-b[0])*(y-c[1]))/d; w1=((c[1]-a[1])*(x-c[0])+(a[0]-c[0])*(y-c[1]))/d; w2=1-w0-w1
        m=(w0>-.6)&(w1>-.6)&(w2>-.6)&((w0>=-.02)&(w1>=-.02)&(w2>=-.02)|np.isnan(P[y,x,0]))
        q=w0[...,None]*V[f[0]]+w1[...,None]*V[f[1]]+w2[...,None]*V[f[2]]
        P[y[m],x[m]]=q[m]
    return P
def cloth(s):
    hi=s.max(-1);lo=s.min(-1); f=lambda a,b,x:(lambda t:t*t*(3-2*t))(np.clip((x-a)/(b-a),0,1))
    return f(.115,.075,(hi-lo)/np.maximum(hi,.01))*f(.34,.46,hi)
if __name__=='__main__':
    for k in ('dusk','night'):
        P=pos(k,1024); np.save(k+'_P.npy',P)
        s=np.asarray(Image.open(f'{k}_0.png').convert('RGB').resize((1024,1024),Image.LANCZOS))/255.
        V=~np.isnan(P[...,0]); 
        # front and back orthographic view with texture, 0.8 mm a pixel
        out=[]
        for sg in (1,-1):
            im=np.full((1300,1000,3),.5); zb=np.full((1300,1000),-9.); 
            p=P[V];c=s[V]; X=(500+sg*p[:,0]*1100).astype(int);Y=(1350-p[:,1]*1000).astype(int); Z=p[:,2]*sg
            ok=(X>=0)&(X<1000)&(Y>=0)&(Y<1300); o=np.argsort(Z[ok])
            im[Y[ok][o],X[ok][o]]=c[ok][o]; im[np.minimum(Y[ok][o]+1,1299),X[ok][o]]=c[ok][o]; out.append(im)
        m=cloth(s)*V
        out.append(np.asarray(Image.fromarray((np.dstack([m]*3)*255).astype('uint8')).resize((1000,1000)))/255.) if 0 else None
        Image.fromarray((np.hstack(out)*255).astype('uint8')[100:]).save(k+'_view.png'); print(k,V.mean(),m.mean())
