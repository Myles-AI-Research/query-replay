"""Matched examples and development budgets. Small learned iterative predictors.
No optimization over test data. All rows and query coordinates are generated here.
"""
import os
for k in ['OMP_NUM_THREADS','MKL_NUM_THREADS','OPENBLAS_NUM_THREADS']: os.environ[k]='1'
import torch as t, math, time, json, statistics
t.set_num_threads(1)
D=12
a,b=t.triu_indices(D,D+1)
def data(B,kind,sigma):
    n=48 if kind=='long' else 24
    s=t.randn(B,D)
    if kind=='train':
        side=t.randint(0,2,(B,1))
        s[:B//2]*=(t.arange(D)//6==side[:B//2])
    if kind=='mix':
        # Simultaneous two-block sparse rule, zero probability in training.
        mask=t.zeros_like(s)
        for start in [0,6]:
            mask.scatter_(1,start+t.rand(B,6).argsort(1)[:,:2],1.)
        s*=mask
    s/=s.norm(dim=1,keepdim=True)
    x=t.randn(B,n,D)
    if kind=='anisotropic':x*=t.linspace(.2,2.,D)
    y=(x*s[:,None]).sum(2)
    if kind=='bad':y+=t.randn(B,n)*(t.rand(B,n)<.1)
    j=t.randint(n,(B,))
    z=t.randn(B,D)
    if kind=='anisotropic':z*=t.linspace(.2,2.,D)
    if sigma is None:sigma=t.tensor([.02,.2,1.])[t.randint(3,(B,))]
    else:sigma=t.full((B,),float(sigma))
    c=(1-sigma.square()).sqrt()
    q=c[:,None]*x[t.arange(B),j]+sigma[:,None]*z
    return x,y,q,c,(s*q).sum(1),j

def write(x,y,mode):
    if mode=='gram':
        # Sequential row additions, packed upper triangle on state boundaries.
        h=x.new_zeros(len(x),len(a))
        xy=t.cat([x,y[:,:,None]],2)
        for i in range(x.shape[1]):
            h+=x[:,i,a]*xy[:,i,b]
        return (h,)
    if mode=='exact':return x,y
    scale=(x.abs().amax(2)*32).ceil().clamp(1,255).byte()
    u=(x*(127*32)/scale[:,:,None]).round().clamp(-127,127).to(t.int8)
    return u,y.half(),scale

def table(h):
    if len(h)==2:return h
    u,v,l=h
    return u.float()*(l.float()[:,:,None]/(127*32)),v.float()

def features(h,q,c,n,mode,archive):
    if mode=='gram':
        g=q.new_zeros(len(q),D,D+1)
        g[:,a,b]=h[0]
        G=g[:,:,:D]; G=G+G.triu(1).transpose(1,2)
        r=g[:,:,D]
        return G/n,r/n,q,q[:,0]*0,None
    u,v=table(h)
    ut=u.transpose(1,2)
    G=ut@u;r=(ut@v.unsqueeze(2)).squeeze(2)
    p=None;offset=q[:,0]*0
    if mode in ('hybrid','exact','copy','approx','random'):
        p=(q[:,None]-c[:,None,None]*u).square().sum(2).argmin(1)
        if mode=='random':p=t.zeros_like(p) # fixed first row, exchangeable
        rows,labels=(u,v) if mode=='approx' else archive
        idx=t.arange(len(q))
        if mode=='random':c=(q*rows[idx,p]).sum(1)/rows[idx,p].square().sum(1)
        q=q-c[:,None]*rows[idx,p]
        offset=c*labels[idx,p]
    return G/n,r/n,q,offset,p

# Eight learned scalar steps, a shared equivariant linear recurrence.
def read(f,theta):
    G,r,q,o,_=f
    scale=G.diagonal(dim1=1,dim2=2).mean(1).clamp_min(.01)
    G=G/scale[:,None,None];r=r/scale[:,None]
    h=t.zeros_like(r)
    for u in theta:
        h=h+u*(r-(G@h.unsqueeze(2)).squeeze(2))
    return o+(h*q).sum(1)

def train(seed):
    t.manual_seed(seed)
    modes=['gram','table','hybrid','approx']
    params={m:t.nn.Parameter(t.linspace(.18,.62,8)) for m in modes}
    opt=t.optim.Adam(list(params.values()),lr=.012)
    for _ in range(400):
        x,y,q,c,tar,j=data(96,'train',None)
        opt.zero_grad()
        for mode in modes:
            f=features(write(x,y,mode),q,c,x.shape[1],mode,(x,y))
            ((read(f,params[mode])-tar)**2).mean().backward()
        opt.step()
    return {k:v.detach() for k,v in params.items()}

def evaluate(seed,params):
    t.manual_seed(seed+300)
    for kind in ['fresh','mix','bad','anisotropic','long']:
        for sig in [.02,.2,1.]:
            x,y,q,c,tar,j=data(1024,kind,sig)
            use=['gram','table','hybrid','approx','random','copy','exact']
            out={}
            for mode in use:
                h=write(x,y,mode)
                f=features(h,q,c,x.shape[1],mode,(x,y))
                theta=params.get(mode,params['hybrid'])
                pred=f[3] if mode=='copy' else read(f,theta)
                err=(pred-tar).abs()
                out[mode]=[float(err.median()),float((err<=.01).float().mean()),
                           float((f[-1]==j).float().mean()) if f[-1] is not None else None]
                if mode=='approx':
                    e=(read(f,params['hybrid'])-tar).abs()
                    out['same_weights']=[float(e.median()),float((e<=.01).float().mean()),None]
                if mode=='hybrid':
                    worst=int(err.argmax())
                    out['worst']=[worst,float(err[worst]),int(j[worst]),int(f[-1][worst])]
                    if kind=='mix':
                        # Consistent renaming of all 12 numeric fields.
                        perm=t.tensor([8,6,4,1,5,0,2,3,11,9,10,7])
                        xp=x[:,:,perm]
                        alt=features(write(xp,y,mode),q[:,perm],c,x.shape[1],mode,(xp,y))
                        out['rename_max']=float((read(alt,theta)-pred).abs().max())
            # Strong analytic solver on just the 360-byte table.
            u,v=table(write(x,y,'table'))
            estimate=t.linalg.lstsq(u,v.unsqueeze(2)).solution.squeeze(2)
            for tag in ['table_ls','hybrid_ls']:
                f=features(write(x,y,'table'),q,c,x.shape[1],tag[:-3],(x,y))
                e=(f[3]+(estimate*f[2]).sum(1)-tar).abs()
                out[tag]=[float(e.median()),float((e<=.01).float().mean()),None]
            ls=t.linalg.lstsq(x,y.unsqueeze(2)).solution.squeeze(2)
            e=((ls*q).sum(1)-tar).abs()
            out['full_ls']=[float(e.median()),float((e<=.01).float().mean()),None]
            print(json.dumps(dict(seed=seed,kind=kind,sigma=sig,**out)))

def timing(params):
    x,y,q,c,_,_=data(1,'fresh',.2)
    for m in ['gram','table','hybrid','approx','random','exact','hybrid_ls','table_ls','full_ls']:
        def run():
            if m=='full_ls':
                return (q*t.linalg.lstsq(x,y.unsqueeze(2)).solution.squeeze(2)).sum()
            if m.endswith('_ls'):
                packed=write(x,y,'table')
                u,v=table(packed)
                est=t.linalg.lstsq(u,v.unsqueeze(2)).solution.squeeze(2)
                residual=q;offset=0
                if m=='hybrid_ls':
                    p=(q[:,None]-c[:,None,None]*u).square().sum(2).argmin(1)
                    residual=q-c[:,None]*x[0,p];offset=c*y[0,p]
                return offset+(residual*est).sum(1)
            return read(features(write(x,y,m),q,c,24,m,(x,y)),params.get(m,params['hybrid']))
        for _ in range(10):run()
        times=[]
        for _ in range(51):
            start=time.perf_counter_ns();run()
            times.append((time.perf_counter_ns()-start)/1e3)
        print(json.dumps(dict(timing=m,us=statistics.median(times),p90=sorted(times)[45])))
if __name__=='__main__':
    for seed in [140,141,142]:
        params=train(seed)
        print(json.dumps(dict(train=seed,weights={k:v.tolist() for k,v in params.items()})))
        with t.no_grad(): evaluate(seed,params)
    timing(params)

