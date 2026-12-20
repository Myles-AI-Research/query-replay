"""Unseen mixed pricing coefficients. Canonicalization by header order only."""
import json,torch as t
from pathlib import Path
from learn import write,features,read
names="width depth height steel wood labor miles days rush tax power units".split()
alias="span reach rise metal timber work haul term express levy energy count".split()
# Columns are consistently renamed, then re-sorted. Models only see numbers.
def rows_with_header(x,keys):
    ix=[keys.index(k) for k in sorted(keys)]
    return x[...,ix]
t.set_num_threads(1)
for r in map(json.loads,Path(__file__).with_name('learn.jsonl').read_text().splitlines()):
    if 'train' not in r:continue
    seed=r['train']
    t.manual_seed(90700+seed)
    B=1024
    s=t.zeros(B,12)
    # A mix of costs and discounts on both sets of fields.
    for start in [0,6]:
        idx=start+t.rand(B,6).argsort(1)[:,:2]
        s.scatter_(1,idx,t.tensor([[1.,-.5]]).expand(B,-1)*(.2+t.rand(B,2)))
    s/=s.norm(dim=1,keepdim=True)
    x=t.randn(B,24,12);y=(x*s[:,None]).sum(2)
    j=t.randint(24,(B,))
    c=t.full((B,),.9996).sqrt()
    q=c[:,None]*x[t.arange(B),j]+.02*t.randn(B,12)
    target=(q*s).sum(1)
    out=[]
    for keys in [names, alias]:
        X=rows_with_header(x,keys);Q=rows_with_header(q,keys)
        f=features(write(X,y,'hybrid'),Q,c,24,'hybrid',(X,y))
        pred=read(f,t.tensor(r['weights']['hybrid']))
        out.append(pred)
        print(seed,keys[0],'match',int((f[-1]==j).sum()),'hit',int(((pred-target).abs()<=.01).sum()),'of',B)
    print('maximum change',float((out[1]-out[0]).abs().max()))
