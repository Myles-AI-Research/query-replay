"""Check the intermediate regime with real finite codes and raw projection."""
import os
for name in ['OPENBLAS_NUM_THREADS','MKL_NUM_THREADS','OMP_NUM_THREADS']:os.environ[name]='1'
from statistics import NormalDist
import numpy as np, math
g=np.random.default_rng(33271)
for d in (32,128,256):
    n=2*d;sig=.02;c=math.sqrt(1-sig*sig);N=1000
    step=1/(d*d);levels=6*d*d+1
    for k in (1,d//2+1):
        h=k-1;H=min(d,math.ceil(6*math.log2(n)))
        est=math.sqrt((1-h/d)*math.exp(-(n-h)/d))
        ratios=np.array([2.,3.,4.])
        win=np.zeros(len(ratios));err=0.;matched=0;overflow=0
        for chunk in range(N//20):
            x=g.standard_normal((20,n,d));s=g.standard_normal((20,d))
            s/=np.linalg.norm(s,axis=1)[:,None]
            y=np.einsum('bnd,bd->bn',x,s)
            a=np.zeros_like(s);bad=np.zeros(20,dtype=bool)
            for i in range(h,n):
                row=x[:,i]
                f=(y[:,i]-(a*row).sum(1))/(row*row).sum(1)
                a+=f[:,None]*row
                a=step*np.rint(a/step)
                bad|=np.any(abs(a)>3,axis=1)
            if h:
                Q,R=np.linalg.qr(x[:,:h].transpose(0,2,1))
                a+= (Q@np.linalg.solve(R.transpose(0,2,1),
                      y[:,:h,None]-x[:,:h]@a[:,:,None]))[:,:,0]
            j=g.integers(n,size=20);ix=np.arange(20)
            q=c*x[ix,j]+sig*g.normal(size=s.shape)
            loc=((q[:,None,:H]>0)!=(x[:,:,:H]>0)).sum(2).argmin(1)
            pred=c*y[ix,loc]+((q-c*x[ix,loc])*a).sum(1)
            e=abs(pred-(q*s).sum(1))/sig
            win+=((e[:,None]*ratios<=1)&(~bad[:,None])).sum(0)
            matched+=(loc==j).sum()
            overflow+=bad.sum();err+=np.linalg.norm(a-s,axis=1).sum()
        limit=[2*NormalDist().cdf(1/(r*est))-1 for r in ratios]
        print('d k bits incl index',d,k,d*(levels-1).bit_length()+n*H+1,
              'match/overflow',matched,overflow,'mean norm vs limit',round(err/N,4),round(est,4),
              'hit vs limit',win/N,np.round(limit,4))

