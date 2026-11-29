import numpy as np, sys
from PIL import Image, ImageFilter
W,H=1920,1080
def fblur(a,sig):
    k=int(sig*3)+1; x=np.arange(-k,k+1); g=np.exp(-x**2/(2*sig*sig)); g/=g.sum()
    a=np.pad(a,k,mode='edge')
    a=np.apply_along_axis(lambda r:np.convolve(r,g,'valid'),1,a)
    return np.apply_along_axis(lambda c:np.convolve(c,g,'valid'),0,a).astype(np.float32)
rng=np.random.default_rng(7)

def noise(octaves, base):
    acc=np.zeros((H,W),np.float32); amp=1; tot=0
    for o in range(octaves):
        s=base*2**o
        small=rng.random((max(2,int(H/W*s)),s)).astype(np.float32)
        im=Image.fromarray((small*255).astype(np.uint8)).resize((W,H),Image.BICUBIC)
        acc+=np.asarray(im,np.float32)/255*amp; tot+=amp; amp*=0.5
    return acc/tot

# tlo: ciemny szary z miekkimi chmurami
bg=noise(5,4)
bg=Image.fromarray((bg*255).astype(np.uint8)).filter(ImageFilter.GaussianBlur(18))
bg=np.asarray(bg,np.float32)/255
yy,xx=np.mgrid[0:H,0:W].astype(np.float32)
vign=1-0.55*(((xx-W*0.55)/W)**2+((yy-H*0.4)/H)**2)*2.2
fine=noise(6,12); fine=fblur(fine,3)
light=np.exp(-(((xx-W*0.3)/(W*0.45))**2+((yy-H*0.15)/(H*0.6))**2))
base=(0.06+0.32*(bg-0.25).clip(0,1)**1.2+0.10*(fine-0.5)+0.16*light)*vign.clip(0.3,1)

# krzywe: (punkty kontrolne, promien min, max)
def catmull(pts,n,closed):
    P=np.array(pts,np.float32)
    if closed: P=np.vstack([P[-1],P,P[0],P[1]])
    else: P=np.vstack([P[0],P,P[-1]])
    out=[]
    for i in range(1,len(P)-2):
        p0,p1,p2,p3=P[i-1],P[i],P[i+1],P[i+2]
        t=np.linspace(0,1,n,endpoint=False)[:,None]
        out.append(0.5*((2*p1)+(-p0+p2)*t+(2*p0-5*p1+4*p2-p3)*t**2+(-p0+3*p1-3*p2+p3)*t**3))
    return np.vstack(out)

curves=[
 # dluga wstega z lewego dolu w prawy gore, z petla
 ([(-150,1150),(250,820),(620,700),(900,760),(1060,600),(880,430),(700,520),(820,700),(1150,640),(1500,380),(2100,120)],False,22,52),
 # pierscien przekrzywiony po prawej
 ([(1300,740),(1440,640),(1620,610),(1780,680),(1830,800),(1740,920),(1520,960),(1330,880)],True,14,30),
 # nitka falujaca przez gorny pasek (y 0-32) w kilku miejscach
 ([(-100,150),(220,12),(480,110),(760,8),(1040,120),(1320,14),(1600,95),(1820,10),(2050,60)],False,7,16),
 # jasna wstega przez dolny srodek (pod dockiem ok. 735-1185 x 990-1080)
 ([(380,1200),(620,1030),(860,1000),(1060,1050),(1280,1010),(1560,1140),(1700,1220)],False,18,40),
]
h=np.zeros((H,W),np.float32)
for pts,closed,rmin,rmax in curves:
    per=3 if closed else 2.5
    C=catmull(pts,90,closed)
    n=len(C); ph=rng.random()*6
    for i,(cx,cy) in enumerate(C):
        r=rmin+(rmax-rmin)*(0.5+0.5*np.sin(i/n*np.pi*2*per+ph))
        x0,x1=int(max(0,cx-r-2)),int(min(W,cx+r+3)); y0,y1=int(max(0,cy-r-2)),int(min(H,cy+r+3))
        if x0>=x1 or y0>=y1: continue
        d2=(xx[y0:y1,x0:x1]-cx)**2+(yy[y0:y1,x0:x1]-cy)**2
        v=np.sqrt(np.clip(r*r-d2,0,None))
        np.maximum(h[y0:y1,x0:x1],v,out=h[y0:y1,x0:x1])

mask=(h>0).astype(np.float32)
# miekkie krawedzie (antyaliasing): rozmyta maska
hs=fblur(h,2.0)
gy,gx=np.gradient(hs)
nz=1/np.sqrt(gx**2+gy**2+1); nx=-gx*nz; ny=-gy*nz
# chrom: odbicie otoczenia zalezne od kierunku normalnej (jasne niebo, ciemna ziemia, ostry horyzont)
ref_y=ny*0.9+nx*0.35
env=np.where(ref_y<-0.05, 0.92-0.5*(-ref_y), 0.08+0.25*ref_y)
env=env+0.5*np.exp(-((ref_y+0.02)/0.04)**2)          # cienka linia horyzontu
spec=np.clip(nz,0,1)**60*0.9 + np.exp(-((nx-0.45)**2+(ny+0.5)**2)/0.02)*0.8
chrome=np.clip(env*0.85+spec+0.08*nz,0,1)
cm=np.asarray(Image.fromarray((mask*255).astype(np.uint8)).filter(ImageFilter.GaussianBlur(0.8)),np.float32)/255
# lekkie przyciemnienie tla przy rurach (okluzja), nie cien
occ=np.asarray(Image.fromarray((mask*255).astype(np.uint8)).filter(ImageFilter.GaussianBlur(22)),np.float32)/255
img=base*(1-0.55*occ)
img=img*(1-cm)+chrome*cm
img+=rng.normal(0,0.012,(H,W)).astype(np.float32)   # ziarno
out=Image.fromarray((np.clip(img,0,1)**1.05*255).astype(np.uint8),'L')
out.save(sys.argv[1],quality=92,optimize=True)
