"""夏希の乾いたセーターの重ね絵（godot/ui/natsuki_knit_dusk.png・_night.png）を作る（2026-12-28。使うのは scripts/knit.gd）。
  1) dump.gd（godot --headless --script）で体の形とテクスチャを /tmp/kn へ  2) pos.py（1画素ごとの体の上の位置）  3) make.py
布の濃さ D、編み目の深さ RIB、襟と袖口の帯の濃さ BAND。襟は首の肌から 3cm、袖口は布の端から 4.7cm。要 scipy"""
import numpy as np
from PIL import Image,ImageFilter
from scipy.spatial import cKDTree
from scipy import ndimage as nd
import sys
H={'dusk':((.358986,.809836,-.010705),(-.361587,.816064,-.033658)),'night':((.358148,.812473,-.017885),(-.361754,.816362,-.031541))}
E={'dusk':((.257742,.956297,-.00847),(-.258723,.960268,-.020127)),'night':((.257179,.957862,-.012066),(-.258809,.960359,-.019048))}
XF={'dusk':(np.array([[.82258,0,-.327167],[0,.885255,0],[.327167,0,.82258]]),np.array([1.074703,0,3.56439])),'night':(np.eye(3)*.885255,np.array([.655089,.159345,5.80727]))}
D={'dusk':.12,'night':.30}; RIB=5.; CAR=.09; LAMP=.065; BAND=.20
for k in ('dusk','night'):
    P=np.load(k+'_P.npy')@XF[k][0]+XF[k][1]; s=np.asarray(Image.open(f'{k}_0.png').convert('RGB').resize((1024,1024),Image.LANCZOS))/255.; V=~np.isnan(P[...,0])
    r,g,b=s[...,0],s[...,1],s[...,2]; hi=s.max(-1); base=np.percentile(hi[V&(P[...,1]>.7)],80); print(k,'base',base)
    rel=(r-g)/hi
    Y=np.nan_to_num(P[...,1]); den=(b>r*1.12)
    skin=V&(rel>.12)&(hi>.45*base)&(Y>.55); skin=nd.median_filter(skin.astype(np.uint8),5)>0
    m=V&(Y>.6)&~den&~(rel>.115)&(hi>.40*base); m=nd.median_filter(m.astype(np.uint8),3)>0; m|=V&(Y>.6)&~den&(rel<.09)&(hi>.45*base)
    # which side of the neckline and of the cuff: by the look of the nearest 40 points on the evening's body, both halves together
    near=V&((Y>1.06)&(np.hypot(P[...,0],P[...,2])<.13)); hand=np.zeros(V.shape,bool)
    for h,e in zip(H[k],E[k]):
        h=np.array(h);e=np.array(e);ax=(h-e)/np.linalg.norm(h-e); hand|=V&((np.nan_to_num(P)-h)@ax>.034)&(np.linalg.norm(np.nan_to_num(P)-h,axis=-1)<.25)
    if k=='dusk':
        q=near; X0=P[q]; sk=(rel[q]>.075).astype(float); X0=np.vstack([X0,X0*[-1,1,1]]); sk=np.r_[sk,sk]; TR=(cKDTree(X0),sk)
    vote=np.zeros(V.shape); vote[near]=TR[1][TR[0].query(P[near],k=40)[1]].mean(1); nk0=(vote>.5)&(Y>1.115)&(np.hypot(P[...,0],P[...,2])<.095)
    m&=~hand; m&=~nk0; m|=near&~nk0; m&=~(V&(Y>1.17)&(np.hypot(P[...,0],P[...,2])<.062))
    band=np.zeros(V.shape)
    for h,e in zip(H[k],E[k]):
        h=np.array(h);e=np.array(e);ax=(h-e)/np.linalg.norm(h-e)
        t=(np.nan_to_num(P)-h)@ax; d=np.linalg.norm(np.nan_to_num(P)-h-t[...,None]*ax,axis=-1)
        q=m&(d<.09)&(abs(t)<.15); end=np.percentile(t[q],98); print('cuff end along arm',end,q.sum(), np.percentile(t[skin&(d<.09)&(t>-.15)],[1,50]))
        band=np.maximum(band,q*np.clip((t-(end-.047))/.004,0,1))
    nk=nk0; q=m&(Y>1.0); dd=np.full(V.shape,9.); dd[q]=cKDTree(P[nk]).query(P[q])[0]; band=np.maximum(band,np.clip((.030-dd)/.004,0,1)*q); print('neck',nk.sum())
    top=P[m]; print('knit top y',np.percentile(top[:,1],[90,99,99.9]), 'skin near neck',(skin&(np.nan_to_num(P[...,1])>1.0)).sum())
    L=s.mean(-1); w=m.astype(float); G=lambda a,z:nd.gaussian_filter(a,z)
    lo=G(L*w,7)/np.maximum(G(w,7),1e-3); rib=np.clip((G(L*w,.6)/np.maximum(G(w,.6),1e-3)/np.maximum(lo,.05))**RIB,.40,1.5)
    ix=nd.distance_transform_edt(~V,return_distances=False,return_indices=True); far=nd.distance_transform_edt(~V)
    def pic(D,name):
        mul=D*rib*(1-band*(1-BAND)); out=np.where(m,mul,1.); f=out[ix[0],ix[1]]; out=np.clip(np.where(V,out,np.where(far<12,f,1.)),0,1)
        sr=np.where(out<=.0031308,out*12.92,1.055*out**(1/2.4)-.055); Image.fromarray((sr*255+.5).astype('uint8'),'L').save(f'knit_{name}.png',optimize=True); return out
    if k=='dusk': pic(CAR,'car'); pic(LAMP,'lamp')
    out=pic(D[k],k)
    lin=np.where(s<=.04045,s/12.92,((s+.055)/1.055)**2.4)*out[...,None]; c0=np.clip(np.where(lin<=.0031308,lin*12.92,1.055*lin**(1/2.4)-.055),0,1)
    out=[]
    pass
    for im0 in (s,c0):
        for sg in (1,-1):
            im=np.full((760,640,3),.5); q=V&(P[...,1]>.55); p=P[q];c=im0[q]; X=(320+sg*p[:,0]*760).astype(int);Y=(940-p[:,1]*760).astype(int);Z=p[:,2]*sg
            ok=(X>=1)&(X<639)&(Y>=1)&(Y<759); o=np.argsort(Z[ok])
            for dx,dy in ((1,1),(0,1),(1,0),(0,0)): im[Y[ok][o]+dy,X[ok][o]+dx]=c[ok][o]
            out.append(im)
    Image.fromarray((np.hstack(out)*255).astype('uint8')).save(k+'_v.png')
