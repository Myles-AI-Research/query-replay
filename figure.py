from pathlib import Path
from reportlab.pdfgen import canvas
from reportlab.lib.colors import HexColor
import re
import reportlab
from reportlab.pdfbase import pdfmetrics
from reportlab.pdfbase.ttfonts import TTFont

fonts=Path(reportlab.__file__).parent/'fonts'
pdfmetrics.registerFont(TTFont('QRRegular',str(fonts/'Vera.ttf')))
pdfmetrics.registerFont(TTFont('QRBold',str(fonts/'VeraBd.ttf')))
base=Path(__file__).parent
a=(base/'comparisons.log').read_text()
def med(tag):
    v=re.findall('^'+tag+' med p90 hit ([0-9.e+-]+)',a,re.M)
    assert len(v)==2
    return sum(map(float,v))/2
c=canvas.Canvas(str(base/'contrast.pdf'),pagesize=(500,169),invariant=1,initialFontName="QRRegular")
c.setAuthor('')
c.setTitle('Matching, copying and numerical controls')
dark='#142840';green='#00685f';rust='#ae4924';light='#e1e8ec'
def label(x,y,s,f=dark,z=9,face='QRRegular'):
    c.setFillColor(HexColor(f));c.setFont(face,z);c.drawString(x,y,s)
def rect(x,y,w,h,f):
    c.setFillColor(HexColor(f));c.rect(x,y,w,h,fill=1,stroke=0)
label(2,151,'A    Finding a row and reusing its label',dark,10.4,'QRBold')
label(248,151,'B    Median error on a fresh question',dark,10.4,'QRBold')
label(2,132,'Correct match',green);label(88,132,'Scaled copy (%)',rust)
label(248,132,'64 dimensions    /    25,984-bit ceiling')
pilot=(base/'pilot.log').read_text(encoding='utf8')
hits=re.findall(r'\[4096 +(\d+) +(\d+) +\d+\]',pilot)
assert len(hits)==5 and hits[0]==('4096','4096') and all(a==b for a,b in hits)
hits=hits[1:]  # Exclude the exact duplicate at ratio zero.
for i,(k,y) in enumerate(zip(['0.5','1','2','4'],[int(a) for a,b in hits])):
    x=6+i*53
    rect(x,40,14,74,green);rect(x+15,40,14,74*y/4096,rust)
    label(x+16,44+74*y/4096,'%.1f'%(y*100/4096),rust,8)
    label(x+8,26,k)
label(8,8,'Innovation scale / tolerance')
for i,(s,t) in enumerate([('Wide counters','0_wide'),('Random 16','random16'),('Influence 16','influence16'),('Split ranges','0_split'),('Centered, tight','1_tight'),('Centered + 16','stat_G16')]):
    y=108-i*18
    label(248,y,s)
    rect(324,y,129,8,light);w=med(t)*850
    rect(324,y,w,8,rust if i in [1,2] else green)
    label(460,y,'%.3f'%med(t))
c.showPage();c.save()
