"""Fetch the pinned JMLR style on request. Never replace a local copy."""
import hashlib
from pathlib import Path
from urllib.request import urlopen
from build import STYLE_SHA, STYLE_URL, verify_style

def obtain(folder):
    out=Path(folder)/'jmlr2e.sty'
    if not out.exists():
        with urlopen(STYLE_URL,timeout=45) as res:
            data=res.read()
        if hashlib.sha256(data).hexdigest()!=STYLE_SHA:
            raise SystemExit("Unexpected upstream style. No file saved.")
        with out.open('xb') as f:
            f.write(data)
    verify_style(out.parent)
    print("Verified jmlr2e.sty",STYLE_SHA)

if __name__=='__main__':
    obtain(Path(__file__).resolve().parent)
