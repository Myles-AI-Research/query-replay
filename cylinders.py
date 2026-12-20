"""Exhaustive three-bit test. All deterministic depth <= 2 plans, binary outputs."""
from itertools import product

def plans(depth):
    yield 0
    yield 1
    if depth:
        for j, p, q in product(range(3), *[list(plans(depth-1))]*2):
            yield (j,p,q)

def run(p,x):
    path = ()
    while isinstance(p,tuple):
        j = p[0]
        path += (j,)
        p = p[1+x[j]]
    return p,path

xs=list(product(range(2),repeat=3))
checks=0
for i,p in enumerate(plans(2)):
    ys=[run(p,x) for x in xs]
    for x,(a,path) in zip(xs,ys):
        I=set(path)
        for y,r in zip(xs,ys):
            if all(x[j]==y[j] for j in I):
                assert r==(a,path)
                checks+=1
print(i+1,"plans,",checks,"ordered comparisons passed")
# Forbidden free lookahead. The chosen index alone leaks a hidden bit.
def leak(x):
    return x[2],(x[2],)
assert xs[0][:2]==xs[1][:2] and leak(xs[0])!=leak(xs[1])
print("Without the visibility restriction",xs[0],xs[1],leak(xs[0]),leak(xs[1]))
