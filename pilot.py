import os
for var in ['OPENBLAS_NUM_THREADS','MKL_NUM_THREADS','OMP_NUM_THREADS']:os.environ[var]='1'
import numpy as np
def paired(d=64, repeats=2048, seed=20261220):
    rng=np.random.default_rng(seed)
    n=2*d; h=min(d,int(np.ceil(4*np.log2(n))))
    rs=np.array([0.,.5,1.,2.,4.,16.,100.])
    e=.01
    a=e*rs; c=np.sqrt(1-a*a)
    results=np.zeros((len(a),4),dtype=np.int64)
    for i in range(repeats):
        x=rng.normal(size=(n,d));s=rng.normal(size=d);s/=np.linalg.norm(s)
        j=rng.integers(n);z=rng.normal(size=d)
        qs=c[:,None]*x[j]+a[:,None]*z
        y=qs@s
        win=np.argmin(((x[None,:,:h]>0)!=(qs[:,None,:h]>0)).sum(axis=2),axis=1)
        pred=c*(x[win]@s)
        exact=c*(x[j]@s)
        results[:,0]+=(win==j)
        results[:,1]+=(abs(y-pred)<=e)
        results[:,2]+=(abs(y-exact)<=e)
        results[:,3]+=(abs(y)<=e)
    return results
p=paired();q=paired(seed=8024);print(p);print(q);print(p+q)


import numpy as np
def qnt(z,b,lim):
    m=2**b-1
    return lim*(2*np.rint(np.clip((z/lim+1)*0.5,0,1)*m)/m-1)
def trial(d,b,rep,seed):
    n=d*2
    rng=np.random.default_rng(seed)
    C=(d*(d+3))//2
    bits=n*(d*b+b+8)
    g=bits//C
    errors={};fail=0;trim=0
    def log(a,hat):
        errors.setdefault(a,[]).append(abs(float(q@(hat-s))))
    for _ in range(rep):
        s=rng.normal(size=d); s/=np.linalg.norm(s)
        x=rng.normal(size=(n,d));y=x@s
        q=rng.normal(size=d)
        u=qnt(x,b,2.4 if b==3 else 3.2)
        v=qnt(y,b+8,7)
        G=np.linalg.inv(u.T@u)
        a=G@(u.T@v)
        log('sketch',a)
        # Quantize every row's increment to integer units. No overflows allowed.
        unit=4*n/(2**(g-1)-1)
        parts=np.rint(x[:,:,None]*np.column_stack([x,y])[:,None,:]/unit)
        U=parts.cumsum(axis=0)
        if np.max(abs(U))>=2**(g-1):fail+=1;raise ArithmeticError()
        H=U[-1,:,:d];r=U[-1,:,d]
        z=np.linalg.solve(H,r)
        log('gram',z)
        # Center the expected diagonal drift. Only d(d+3)/2 upper-triangular+cumulative fields.
        cf=8*np.sqrt(n)/(2**(g-1)-1)
        pieces=np.rint((x[:,:,None]*np.column_stack([x,y])[:,None,:]-np.eye(d,d+1))/cf)
        integ=np.cumsum(pieces,axis=0)
        if np.max(abs(integ))>=2**(g-1):
            trim+=1
            V=np.zeros_like(integ[0])
            for p in pieces: V=np.clip(V+p,-2**(g-1)+1,2**(g-1)-1)
        else: V=integ[-1]
        V=V*cf+n*np.eye(d,d+1)
        zc=np.linalg.solve(V[:,:d],V[:,d])
        log('centered',zc)
        v0=G@q
        rd=rng.permutation(n)
        for k in (d//4,3*d//4):
            X=x[rd[:k]];PP=np.linalg.solve(H,X.T)
            log('gram+random'+str(k),z+PP@np.linalg.solve(X@PP,y[rd[:k]]-X@z))
            log('gram+plain'+str(k),z+X.T@np.linalg.solve(X@X.T,y[rd[:k]]-X@z))
            log('center+plain'+str(k),zc+X.T@np.linalg.solve(X@X.T,y[rd[:k]]-X@zc))
            for name,ind in [('random',rd[:k]),('dot',np.argsort(-np.abs(u@q)/np.linalg.norm(u,axis=1))[:k]),('influence',np.argsort(-np.abs(u@v0))[:k])]:
                X=x[ind];P=G@X.T
                h=a+P@np.linalg.solve(X@P,y[ind]-X@a)
                log(name+str(k),h)
        log('d_reads',np.linalg.solve(x[:d],y[:d]))
    print(f'd={d}, n={n}, b={b}, N={rep}, total={bits}, Gram_bits={g}, overflow={fail}, clipped_center={trim}')
    for tag,err in errors.items():
        print('%-16s median=%.6g q90=%.6g hit_0.01=%d'%(tag,np.median(err),np.quantile(err,.9),sum(a<=.01 for a in err)))
    print('influence beats random at k=d/4:',sum(np.array(errors['influence'+str(d//4)])<errors['random'+str(d//4)]))
    for k in (d//4,3*d//4):
        print('wins vs Gram / Gram+plain / centered / center+plain / dot / random:',k,*(sum(np.array(errors['influence'+str(k)])<errors[tag]) for tag in ('gram','gram+plain'+str(k),'centered','center+plain'+str(k),'dot'+str(k),'random'+str(k))))
for d in (16,32,64):
    for b in (3,5):trial(d,b,256,41290+d)
for b in (3,5):trial(64,b,256,73900)


