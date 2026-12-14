"""Independent check of the edited gfx: simulate the display list of sprite 171 before/after; dump the new icons as svg."""
import struct,sys,json,html
def load(p):
    b=open(p,'rb').read(); assert struct.unpack_from('<I',b,4)[0]==len(b),'length field'; o=8+(5+4*(b[8]>>3)+7)//8+4
    return b,o
def tags(b,o,end):
    while o<end:
        h=struct.unpack_from('<H',b,o)[0];o+=2;c,n=h>>6,h&63
        if n==63:n=struct.unpack_from('<I',b,o)[0];o+=4
        yield c,b[o:o+n];o+=n
        if c==0: break
    tags.end=o
def sprite(b,o):
    other=[];fr=None;defs={}
    for c,d in tags(b,o,len(b)):
        if c==39 and struct.unpack_from('<H',d)[0]==171: spr=d;continue
        if c==2 and 3000<=struct.unpack_from('<H',d)[0]<3400: defs[struct.unpack_from('<H',d)[0]]=d;continue
        other.append((c,d))
    assert tags.end==len(b),('trailing',tags.end,len(b))
    live={};F=[]
    for c,d in tags(spr,4,len(spr)):
        if c==28: live.pop(struct.unpack_from('<H',d)[0],None)
        elif c==5: live.pop(struct.unpack_from('<H',d,2)[0],None)
        elif c==26: live[struct.unpack_from('<H',d,1)[0]]=d
        elif c==70: live[struct.unpack_from('<H',d,2)[0]]=d
        elif c==1: F.append(dict(live))
    return other,F,defs,struct.unpack_from('<H',spr,2)[0]
a=sprite(*load(sys.argv[1]));b=sprite(*load(sys.argv[2]));ic=json.load(open(sys.argv[3]));mine={v for r in ic for v in r.values()}
print('other tags identical',a[0]==b[0],'frames',len(a[1]),len(b[1]),a[3],b[3])
print('old frames changed',[i+1 for i in range(len(a[1])) if a[1][i]!=b[1][i] and i+1 not in mine],'mine filled over something',[f for f in mine if a[1][f-1]])
class B:
    def __init__(s,d):s.b=''.join(f'{x:08b}' for x in d);s.i=0
    def u(s,n):v=int(s.b[s.i:s.i+n] or '0',2);s.i+=n;return v
    def s(s,n):v=s.u(n);return v-(1<<n) if n and v>>(n-1) else v
def svg(d):
    r=B(d[2:]);n=r.u(5);R=[r.s(n) for _ in range(4)];k=2+(5+4*n+7)//8;assert d[k]==1 and d[k+1]==0 and d[k+5]==0;col=d[k+2:k+5];r=B(d[k+6:]);assert r.u(4)==1 and r.u(4)==0
    x=y=0;p='';pts=[]
    while 1:
        if r.u(1)==0:
            f=r.u(5)
            if f==0:break
            assert f==5;n=r.u(5);x,y=r.s(n),r.s(n);assert r.u(1)==1;p+=f'M{x/20} {y/20}'
        elif r.u(1):
            n=r.u(4)+2;assert r.u(1);x+=r.s(n);y+=r.s(n);p+=f'L{x/20} {y/20}'
        else:
            n=r.u(4)+2;cx,cy=x+r.s(n),y+r.s(n);x,y=cx+r.s(n),cy+r.s(n);p+=f'Q{cx/20} {cy/20} {x/20} {y/20}'
        pts+=[x,y]
    assert len(r.b)-r.i<8
    return f'<path fill="#{col.hex()}" d="{p}Z"/>'
def mat(d):
    q=B(d[5:]); k=1
    if q.u(1): n=q.u(5); k=q.s(n)/65536; assert q.s(n)/65536==k
    assert q.u(1)==0 and q.u(5)==0; return k
o='<body style="background:#8b8468;font:13px sans-serif">'; R=json.load(open(sys.argv[4],encoding='utf-8')); out=[]
for r,t in zip(R,ic):
    e={}
    for k,f in t.items(): e[k]=''.join(f'<g transform="scale({mat(b[1][f-1][q])})">'+svg(b[2][struct.unpack_from('<H',b[1][f-1][q],3)[0]])+'</g>' for q in sorted(b[1][f-1]))
    out.append(e); o+='<div>'+''.join(f'<svg width=76 height=76 viewBox="-57 -57 114 114">{v}</svg>' for v in e.values())+html.escape(r['cls'])+'</div>'
open(sys.argv[5],'w',encoding='utf-8').write('<!doctype html><meta charset=utf-8>'+o); json.dump(out,open(sys.argv[5]+'.json','w'))
