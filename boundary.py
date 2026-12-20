"""Direct simulators separate from the proof. Only small dimensions."""
import os
for k in ['OMP_NUM_THREADS','MKL_NUM_THREADS','OPENBLAS_NUM_THREADS']:os.environ[k]='1'
import math, numpy as np
from collections import defaultdict

def null_est(x,y,k):
    if not k:return np.zeros(x.shape[1]), np.eye(x.shape[1])
    Q,R=np.linalg.qr(x[:k].T,mode='complete')
    return Q[:,:k]@np.linalg.solve(R[:k].T,y[:k]),Q[:,k:]

def optimum(a,r,e):
    if a<=e:return 1.
    if r==1:return .5
    if r==2:return np.arccos(1-2*e/a)/np.pi
    raise ValueError()

def zero():
    # Fresh coordinates and data for every context. A decision at a row
    # depends on the preceding labels, current question and previous indices.
    g=np.random.default_rng(471)
    d=12;n=24;N=6000;e=.12
    for r in [1,2,6]:
        for sigma in [0.,.2,1.]:
            k=d-r
            h=np.zeros(4)
            for _ in range(N):
                x=g.normal(size=(n,d));s=g.normal(size=d);s/=np.linalg.norm(s)
                y=x@s;j=g.integers(n);q=math.sqrt(1-sigma**2)*x[j]+sigma*g.normal(size=d)
                ids=list(range(n)); ix=[]
                for i in range(k):
                    ix.append(ids.pop(int((q[i]+(y[ix[-1]] if i else 0))*1000)%len(ids)))
                for t,o in enumerate([np.arange(k),ix]):
                    v,U=null_est(x[o],y[o],k)
                    A=np.linalg.norm(U.T@q)*math.sqrt(max(0,1-v@v))
                    shift=max(0,A-e) if r<3 else 0
                    h[t]+=abs(q@(s-v)-shift)<=e+1e-12
                R=np.sqrt(g.beta(r/2,k/2))
                for t,scale in enumerate([sigma,1.]):
                    a=R*scale
                    h[2+t]+=optimum(a*math.sqrt(g.chisquare(r)),r,e) if r<3 else abs(a*g.normal())<=e
            h/=N
            theory=(k*h[2]+(n-k)*h[3])/n
            print('zero r sigma fixed adaptive mixture',r,sigma,*np.round([*h[:2],theory],4))
            assert max(abs(h[:2]-theory))<.04

def round_grid(x,h,g):
    return h*np.floor(x/h+g.random(x.shape))

def precision():
    d=32;n=64;N=750;g=np.random.default_rng(812)
    hits=defaultdict(int)
    for i in range(N):
        x=g.normal(size=(n,d));s=g.normal(size=d);s/=np.linalg.norm(s)
        y=x@s;z=g.normal(size=d);j=g.integers(n)
        u=g.normal(size=n)
        for r in [1,4,16]:
            k=d-r;v,U=null_est(x,y,k)
            X=round_grid(x[k:k+2*r],.001,g);Y=round_grid(y[k:k+2*r],.001,g)
            est=v+U@np.linalg.lstsq(X@U,Y-X@v,rcond=None)[0]
            hits['r'+str(r)]+=abs(z@(s-est))<=.01
            if r==1:
                R=math.sqrt(max(0,1-v@v));f=U[:,0]*R
                h=v+f*(1 if f@(est-v)>0 else -1)
                hits['sign_1e-8']+=abs(z@(s-h))<1e-8
        for sig in [.002,.1,1]:
            q=math.sqrt(1-sig*sig)*x[j]+sig*z
            for xi in [0,.002,.02,.2]:
                fit=np.linalg.lstsq(x,y+xi*u,rcond=None)[0]
                hits['noise_sigma%s_xi%s'%(sig,xi)]+=abs(q@(s-fit))<=.01
        # Emulate the successful bin decode with the uncompressed fine grid.
        # The size and collision argument is mathematical, not benchmarked.
        for sig in [.01,1.e-6]:
            e=sig/10;c=math.sqrt(1-sig*sig);q=c*x[j]+sig*z
            U=round_grid(x,.01,g);V=round_grid(y,.01,g)
            a=np.linalg.lstsq(U,V,rcond=None)[0]
            ix=np.argmin(np.sum((U-q/c)**2,axis=1))
            fine=round_grid(x[ix],e/8,g);label=round_grid(y[ix],e/8,g)
            hits['fine_grid_%g'%sig]+=abs(c*label+(q-c*fine)@a-q@s)<=e
            hits['one_read_%g'%sig]+=abs(c*y[ix]+(q-c*x[ix])@a-q@s)<=e
    for key,v in hits.items():print(key,v,'/',N)
if __name__=='__main__':
    zero()
    precision()
