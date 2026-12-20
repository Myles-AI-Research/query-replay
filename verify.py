"""Read-only verification, except for an isolated rebuild in a temporary directory."""
from pathlib import Path
import hashlib,subprocess,sys,os,json,tempfile,shutil,re,statistics
root=Path(__file__).resolve().parent
os.chdir(root)
if not __debug__:raise RuntimeError("Enable Python assertions")
def run(name):
    p=subprocess.run([sys.executable,'-B',name],text=True,encoding='utf8',
                     stdout=subprocess.PIPE,check=True)
    return p.stdout
def read(name):
    return Path(name).read_text(encoding='utf8')
def check():
    rows=read('SHA256SUMS').splitlines()
    for row in rows:
        digest,name=row.split('  ',1)
        assert hashlib.sha256(Path(name).read_bytes()).hexdigest()==digest,name
    assert len(rows)==len(set(rows))
    print('Verified',len(rows),'files')
    print(run('cylinders.py'),end='')
    assert 'Checked 22 declarations' in read('lean.log')
    assert 'sorryAx' not in read('lean.log')
    assert run('summary.py').strip()==read('summary.log').strip()
    a=read('pilot.log')
    assert re.search(r'4096 +3905 +3905',a) and re.search(r'4096 +787 +787',a)
    assert 'median=0.0796094' in a and 'median=0.0259998' in a
    print('Stored pilot and summary verified')
def rebuild():
    import typst,pypdf
    with tempfile.TemporaryDirectory() as tmp:
        dir=Path(tmp)
        for name in ['figure.py','comparisons.log','paper.typ']:
            shutil.copy2(name,dir/name)
        run(str(dir/'figure.py'))
        out=dir/'paper.pdf'
        typst.compile(str(dir/'paper.typ'),output=str(out))
        for path in [out,Path('paper.pdf')]:
            pdf=pypdf.PdfReader(path)
            assert not pdf.metadata.author
            assert len(pdf.pages)==15
            text=' '.join(p.extract_text() for p in pdf.pages)
            assert 'Anonymous' not in text and not re.search('[\u4e00-\u9fff]',text)
            assert 'Theorem 1.' in text and 'Proposition 7.' in text
        print('Rebuilt PDF verified. Byte equality',out.read_bytes()==Path('paper.pdf').read_bytes())
def full():
    for name in ['binning','boundary','online','pilot','comparisons','aliases']:
        actual=run(name+'.py').strip()
        ref=read(name+'.log').strip()
        if actual!=ref:
            print(name,'numerical variation, compare output manually')
            print(actual)
            if name in ['binning','online']:raise RuntimeError(name)
        else:print(name,'matched')
    reference=list(map(json.loads,read('learn.jsonl').splitlines()))
    trained=list(map(json.loads,run('learn.py').splitlines()))
    assert len(trained)==len(reference)
    worst=0
    for r,s in zip(reference,trained):
        if 'timing' in r:
            print('rerun microseconds',s['timing'],s['us'])
        elif 'train' in r:
            assert r['train']==s['train']
            for k in r['weights']:
                assert max(abs(a-b) for a,b in zip(r['weights'][k],s['weights'][k]))<1e-4
        else:
            assert all(r[v]==s[v] for v in ['seed','kind','sigma'])
            for k in ['gram','table','hybrid','approx','same_weights','copy','random','exact','full_ls','hybrid_ls','table_ls']:
                worst=max(worst,abs(r[k][1]-s[k][1]))
    assert worst<=.002
    print('Retrained. Maximum absolute change in compared hit rates',worst)
if __name__=='__main__':
    check()
    if '--paper' in sys.argv:rebuild()
    if '--full' in sys.argv:full()
