"""One CPU thread. Simulate bit budgets, not the resident size of numpy."""
import os
for name in ['OPENBLAS_NUM_THREADS','MKL_NUM_THREADS','OMP_NUM_THREADS']: os.environ[name]='1'
import numpy as np
from time import perf_counter_ns
from math import erf,sqrt
from collections import defaultdict
from statistics import median

def fixed(d=64,rep=512):
    n=2*d
    for seed in (812509,812510):
        rng=np.random.default_rng(seed)
        E=defaultdict(list)
        clips=defaultdict(int)
        def log(label,h):
            E[label].append(abs(float(q@(s-h))))
        for i in range(rep):
            X=rng.normal(size=(n,d))
            s=rng.normal(size=d);s/=np.linalg.norm(s)
            y=X@s;q=rng.normal(size=d);rd=rng.permutation(n)
            log('full_ols',np.linalg.lstsq(X,y,rcond=None)[0])
            log('d_exact',np.linalg.solve(X[:d],y[:d]))
            v=np.column_stack((X,y))
            idx=np.triu_indices(d,0,d+1)
            inc=X[:,idx[0]]*v[:,idx[1]]
            diag=(idx[0]==idx[1])
            def correct(h,t,m=None):
                Z=X[t]; A=Z.T if m is None else m@Z.T
                return h+A@np.linalg.solve(Z@A,y[t]-Z@h)
            for center in (0,1):
                for width in ('wide','tight','split'):
                    if center and width=='split':continue
                    lim=4*n if width=='wide' else 8*sqrt(n)
                    if width=='split':lim=np.where(diag,4*n,lim)
                    u=lim/2047
                    a=np.rint((inc-center*diag)/u).astype(np.int64)
                    total=np.cumsum(a,axis=0)
                    key=str(center)+'_'+width
                    if np.max(np.abs(total))>2047:
                        clips[key]+=1
                        H=np.zeros(len(diag),dtype=np.int64)
                        for row in a: H=np.clip(H+row,-2047,2047)
                    else:H=total[-1]
                    M=np.zeros((d,d+1));M[idx]=H*u+center*n*diag
                    G=M[:,:d];G+=np.triu(G,1).T
                    h=np.linalg.solve(G,M[:,d]);log(key,h)
                    if key=='1_tight':
                        for k in [16,48]:
                            log('stat_rd'+str(k),correct(h,rd[:k]))
                            log('stat_G'+str(k),correct(h,rd[:k],np.linalg.inv(G)))
            def quant(a,b,w):
                m=2**b-1
                return (2*np.rint(np.clip((a/w+1)/2,0,1)*m)/m-1)*w
            U=quant(X,3,2.4);V=quant(y,11,7)
            A=np.linalg.inv(U.T@U)
            h=A@(U.T@V)
            log('table',h)
            for k in [16,48]:
                for label,order in [('random',rd),('influence',np.argsort(-abs(U@(A@q))))]:
                    log(label+str(k),correct(h,order[:k],A))
        print('seed',seed,'N',rep,'clips by context',dict(clips))
        for name,err in E.items():
            print(name,'med p90 hit',*['%.7g'%z for z in [median(err),np.quantile(err,.9),np.mean(np.array(err)<=.01)]])
        for name in ['random16','1_tight','stat_rd16','stat_G16']:
            print('influence16 beats',name,sum(np.array(E['influence16'])<E[name]))
        diff=np.array(E['1_wide'])-E['0_wide']
        print('wide center-only max change',abs(diff).max())

def edges():
    # The exact residual under fixed replay is sqrt(Beta(r/2,k/2)) times N(0,1).
    rng=np.random.default_rng(1914);N=100000
    for d in (64,256,1024):
        for r in (1,2,4,d//4,d):
            R=np.sqrt(rng.beta(r/2,(d-r)/2,N)) if r<d else np.ones(N)
            e=abs(R*rng.normal(size=N))
            print('zero bits d r hit(.1) hit(sqrt(r/d))',d,r,round(np.mean(e<=.1),5),round(np.mean(e<=sqrt(r/d)),5))
    # Independent check with actual matrices. A one-dimensional residual is two points.
    d=24
    for r in [1,2,6]:
        err=[];flip=[]
        for _ in range(3000):
            s=rng.normal(size=d);s/=np.linalg.norm(s)
            X=rng.normal(size=(d-r,d));q=rng.normal(size=d)
            h=np.linalg.lstsq(X,X@s,rcond=None)[0]
            err.append(q@(s-h))
            if r==1:
                v=np.linalg.svd(X,full_matrices=True)[2][-1]
                flip.append(q@(s-h-v*np.sqrt(max(0.,1-h@h))))
        print('matrix residual mse d r empirical predicted',d,r,np.mean(np.square(err)),r/d)
        if flip: print('two-point hit guessed vs midpoint at .01',np.mean(np.abs(flip)<=.01),np.mean(np.abs(err)<=.01))
    for ratio in [.5,1,2,4]: print('copy limit',ratio,erf(1/(sqrt(2)*ratio)))

if __name__=='__main__':
    fixed()
    edges()
