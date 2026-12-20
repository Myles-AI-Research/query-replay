"""Finite two-dimensional decoder-side-information example. Diagnostic constants."""
import numpy as np
g=np.random.default_rng(23811)
p=2**31-1
def color(v,seed):
    a,b,c=seed
    return ((a*v[...,0]+b*v[...,1]+c)%p)%(2**22)
def rnd(v,h):
    return np.floor(v/h+g.random(v.shape)).astype(np.int64)
def encode(x,y,step,seed):
    coarse=rnd(np.column_stack([x,y]),.01)
    u=rnd(x,step); label=rnd(y,step)
    if np.max(np.abs(coarse))>=2048 or max(np.max(np.abs(u)),np.max(np.abs(label)))>=2**30:
        return None
    return coarse,color(u,seed),label
def predict(msg,q,sig,step,seed):
    coarse,bins,val=msg
    U,V=coarse[:,:2]*.01,coarse[:,2]*.01
    c=np.sqrt(1-sig**2)
    j=np.argmin(np.linalg.norm(U-q/c,axis=1))
    # Side box of radius 4 sigma per coordinate. No raw keys here.
    x0=q/c
    low=np.maximum(-2**30+1,np.ceil((x0-4*sig)/step)).astype(np.int64)
    high=np.minimum(2**30-1,np.floor((x0+4*sig)/step)).astype(np.int64)
    x,y=np.ogrid[low[0]:high[0]+1,low[1]:high[1]+1]
    a,b,f=seed
    ii,jj=np.nonzero(((a*x+b*y+f)%p)%(2**22)==bins[j])
    if len(ii)!=1:return j,len(ii),None
    fine=(low+[ii[0],jj[0]])*step
    fit=np.linalg.lstsq(U,V,rcond=None)[0]
    return j,1,c*val[j]*step+(q-c*fine)@fit

for sig in [1e-4,1e-6]:
    cnt=np.zeros(5,dtype=int);eps=sig/5;step=eps/4
    for _ in range(1000):
        x=g.normal(size=(8,2));s=g.normal(size=2);s/=np.linalg.norm(s)
        seed=g.integers(0,p,3)
        msg=encode(x,x@s,step,seed)
        if msg is None:cnt[0]+=1;continue
        j=g.integers(8);q=np.sqrt(1-sig**2)*x[j]+sig*g.normal(size=2)
        index,m,yhat=predict(msg,q,sig,step,seed)
        cnt[1]+=index!=j;cnt[2]+=m==0;cnt[3]+=m>1
        cnt[4]+=yhat is not None and abs(yhat-q@s)<=eps
    print('sigma',sig,'overflow wrong_index empty multiple hit',*cnt)
