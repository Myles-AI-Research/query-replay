"""Run in an existing mathlib workspace. Example: python3 check_lean.py lake env lean"""
from pathlib import Path
import re,subprocess,sys
root=Path(__file__).resolve().parent
command=sys.argv[1:] or ['lean']
def run(arg,text=''):
    q=subprocess.run(command+[arg],input=text,text=True,encoding='utf8',
                     stdout=subprocess.PIPE,stderr=subprocess.STDOUT)
    print(q.stdout,end='',flush=True)
    q.check_returncode()
    return q.stdout
assert '4.33.1' in run('--version')
total=0
for name in ['Paths.lean','Bounds.lean','Replay.lean']:
    source=(root/name).read_text(encoding='utf8')
    print(name,flush=True)
    assert not re.search(r'\b(sorry|admit|axiom|unsafe|native_decide)\b',source)
    out=run('--stdin',source)
    assert 'warning:' not in out and 'error:' not in out
    checks=re.findall(r"^'([^']+)' depends on axioms: \[(.*?)\]",out,re.M)
    assert len(checks)==source.count('#print axioms')>0
    for declaration,axioms in checks:
        assert set(axioms.split(', ')) <= {'propext','Classical.choice','Quot.sound'}
    total+=len(checks)
print('Checked',total,'declarations')
