import json,statistics
from pathlib import Path
rows=list(map(json.loads,Path(__file__).with_name('learn.jsonl').read_text().splitlines()))
tests=[r for r in rows if 'kind' in r]
assert len(tests)==45
for k in ['fresh','mix','bad','anisotropic','long']:
    for s in [.02,.2,1.]:
        t=[r for r in tests if r['kind']==k and r['sigma']==s]
        print(k,s,'matched',round(statistics.mean(r['hybrid'][2] for r in t),4))
        for p in ['gram','table','hybrid','approx','same_weights','random','copy','exact','table_ls','hybrid_ls','full_ls']:
            v=[r[p][1] for r in t]
            print('%-13s'%p,'%.5g %.4f [%.4f %.4f]'%(statistics.mean(r[p][0] for r in t),statistics.mean(v),min(v),max(v)))
print('max rename discrepancy',max(r.get('rename_max',0) for r in tests))
for r in rows:
    if 'timing' in r: print(r['timing'],r['us'],r['p90'])
