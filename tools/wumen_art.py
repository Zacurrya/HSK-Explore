"""Panmen editor art recipe for generate_wumen_bridge.py (not used at runtime).

Ground and shores occupy a 4-column grid of 32px tiles. The other atlas stores
individually movable props with transparent margins, not a scene composite.
"""
from pathlib import Path
from random import Random
from math import cos, pi, sin, sqrt
from PIL import Image, ImageDraw
import panmen_sunset

ART = Path(__file__).resolve().parents[1] / "assets/art"
INK, SHADE, JOINT = "#211932", "#392943", "#624458"
JADE, CURRENT, DEEP = "#775572", "#544664", "#362e51"
STONE = ["#8d6367", "#a7756d", "#b67c6f", "#c68c72", "#d59975", "#e6a97a"]
SLATE = ["#2a213d", "#382942", "#503452", "#6e445c", "#926574", "#f19964"]
LEAVES = ["#1e2239", "#2a3a44", "#3a5144", "#647043", "#a68a3d", "#df9f3e", "#ffd366"]
WOOD = ["#2e1931", "#4b2132", "#792f30", "#9e4433", "#ce6338", "#e79343"]
rand = Random(306)
pick, rr = rand.choice, rand.randrange


def chips(d, x, y, w, h, colors, n):
    for _ in range(n):
        a, b = x+rr(w), y+rr(h)
        d.line((a, b, min(a+rr(4), x+w-1), b), pick(colors))


def wet_wall(d, x, y, n, moss):
    d.rectangle((x, y, x+31, y+31), fill="#3f3051")
    for i, base in enumerate(["#83515f", "#65405a", "#473455", "#42304e"]):
        a, b = x, y+i*8
        for w in ([14,18] if (i+n)%2 else [32]):
            d.rectangle((a, b, a+w-2, b+6), fill=base)
            d.line((a+1,b,a+w-3,b), "#b87968" if not i else "#835460")
            chips(d, a+1,b+1,w-3,6,["#97535a","#714359","#47335a",base],5)
            a += w
    if moss:
        for _ in range(38):
            a, b = x+rr(1,21), y+rr(12,31)
            d.line((a,b,a+rr(1,6),b), pick(LEAVES[1:4]+["#886340"]), width=rr(1,3))
    d.line((x,y+31,x+31,y+31), fill=DEEP)


def balustrade(d, n):
    # Lower edge of the openings is transparent so the ground remains visible.
    d.rectangle((0,24,31,31),fill=SHADE)
    d.rectangle((0,25,31,28),fill="#935a64")
    d.line((0,25,31,25),fill="#ffbd7a")
    if n!=3:
        for x in (6,17,29):
            d.rectangle((x-2,12,x+2,24),fill=JOINT)
            d.rectangle((x-1,13,x+1,23),fill="#cc8a6c")
        d.rectangle((0,9,31,15),fill=SHADE)
        d.rectangle((0,10,31,13),fill="#a8655c")
        d.line((0,10,31,10),fill="#ffd390")
    if n not in (0,3):
        a=0 if n==1 else 20
        d.rectangle((a+1,5,a+10,28),fill=SHADE)
        d.rectangle((a+2,6,a+9,26),fill="#88515d")
        d.rectangle((a+2,6,a+7,25),fill="#ca806c")
        d.rectangle((a,2,a+11,9),fill=SHADE)
        d.rectangle((a+1,3,a+10,7),fill="#b57365")
        d.rectangle((a+1,3,a+9,5),fill="#ffb970")


def tiles():
    out = Image.new("RGBA", (128, 256))
    for i in range(32):
        p = Image.new("RGBA",(32,32))
        d = ImageDraw.Draw(p)
        if i<4 or i in (12,13) or 28<=i:
            base = JADE if i<4 else CURRENT if i in (12,13,28,29) else DEEP
            d.rectangle((0,0,31,31),fill=base)
            colors = ["#6a516f","#91627a","#855d76","#735273",JADE] if i<4 else [base,"#55405d","#725270"]
            for _ in range(18):
                a,b=rr(32),rr(32)
                d.line((a,b,min(31,a+rr(2,14)),b),pick(colors))
            if i in (12,13):
                a=0 if i==12 else 31
                sign = 1 if i==12 else -1
                for b in range(32):
                    d.line((a,b,a+sign*rr(4,12),b),pick([DEEP,"#433551"]))
                    if rr(4)==0:
                        d.line((a+sign*6,b,a+sign*rr(9,21),b),pick(["#ad6b75","#d88775"]))
        elif i in (4,5,6,9,10):
            d.rectangle((0,0,31,31),fill="#845369")
            for row,y in enumerate((0,16)):
                # Staggered slab courses match the neighbouring Pingjiang quay.
                seam=[0,9,19,0,25][[4,5,6,9,10].index(i)] if row else [17,23,0,7,14][[4,5,6,9,10].index(i)]
                for a,b in [(0,seam),(seam,32)]:
                    if a==b: continue
                    tone=pick(STONE[1:]) if i!=10 else pick(STONE[:3])
                    d.rectangle((a+1,y+1,b-1,y+15),fill=tone)
                    d.line((a+1,y+1,b-2,y+1),fill="#f3b87e")
                    chips(d,a+2,y+3,b-a-3,12,["#9e635f","#dc976c",tone],(b-a)//5)
                    d.point((b-1,y+15),fill="#845065")
        elif i in (7,18,19):
            wet_wall(d,0,0,i%2,i!=18)
        elif i in (8,11):
            d.rectangle((0,0,31,31),fill=LEAVES[2] if i==8 else LEAVES[1])
            chips(d,0,0,32,32,LEAVES[1:4],66)
        elif i in (14,15,20,21):
            d.rectangle((0,0,31,31),fill="#483856")
            for x in (0,11,23):
                w=9 if x==23 else 11
                for y in ([0,17] if x==11 else [0]):
                    h=15 if y==17 else 17 if x==11 else 32
                    d.rectangle((x,y,x+w-2,y+h-2),fill=["#ac6b65","#825262","#513e5b"][x//11])
                    d.line((x,y,x,y+h-3),fill=["#f89c70","#ba7e68","#8d6162"][x//11])
                    chips(d,x,y,w-1,h-1,["#875366","#c98a6e","#a86368"],13)
            if i>=20: chips(d,16,4,14,24,LEAVES[1:4],21)
            if i%2: p=p.transpose(Image.Transpose.FLIP_LEFT_RIGHT)
        elif i in (16,17):
            wet_wall(d,0,0,i%2,i==17)
            d.rectangle((0,0,31,9),fill=SHADE)
            d.rectangle((0,1,30,7),fill="#ab6c64")
            d.line((0,1,29,1),fill="#ffb970")
            chips(d,0,3,28,4,STONE[:3],10)
        elif i in (22,23):
            d.rectangle((0,0,31,31),fill=DEEP)
            wet_wall(d,0,0,i%2,True)
            d.rectangle((0,0,31,8),fill=JOINT)
            d.rectangle((0,1,30,6),fill="#b87c6e")
            d.line((0,1,29,1),fill="#fbbb82")
            d.line((29,0,29,25),fill="#6f475c",width=4)
            if i==23: p=p.transpose(Image.Transpose.FLIP_LEFT_RIGHT)
        else:
            balustrade(d,i-24)
        if i not in range(24,28): assert p.getextrema()[3] == (255,255)
        out.paste(p,(32*(i%4),32*(i//4)))
    out.save(ART/"tilesets/wumen_moat.png")


def roof(d, x, y, w, h, upsweep=7, hip=12):
    """Draw curved grey tiles in courses; the outer roof lines turn upwards."""
    def curl(a):
        return round(upsweep*(abs(2*a/(w-1)-1)**4))
    r = x+w-1
    d.polygon([(x,y+h-upsweep-3),(x+hip,y+5),(r-hip,y+5),(r,y+h-upsweep-3),
               (r,y+h-upsweep+3),(r-hip,y+h+1),(x+hip,y+h+1),(x,y+h-upsweep+3)],fill=INK)
    for i in range(4,w-3,5):
        # Fan into the corners. Consecutive tiles have a shared direction, but
        # slightly different glazes and a darker roll just above the gutter.
        a=x+hip+round((w-hip*2-1)*i/(w-1))
        b=x+i
        base=pick([1,1,1,2,2])
        drop=h-curl(i)-6
        for j in range(5,drop+5):
            px=round(a+(b-a)*(j-5)/(drop-1))
            first=base+int(j<h*.55)-int(j>h*.8)
            d.line((px-2,j+y,px+1,j+y),fill=SLATE[first])
            d.point((px-1,j+y),fill=SLATE[first+int(j%6!=0)+1])
    for i in range(w):
        a=x+i
        b=y+h-curl(i)
        d.line((a,b-2,a,b+3),fill=INK)
        d.point((a,b-1),fill=SLATE[3])
        d.point((a,b+1),fill=SLATE[2] if i%5 else SLATE[4])
    d.rectangle((x+hip-3,y+1,r-hip+3,y+5),fill=INK)
    d.rectangle((x+hip-3,y+2,r-hip+3,y+3),fill=SLATE[4])
    for a,s in [(x,1),(r,-1)]:
        d.line((a,y+h-upsweep-4,a+s*hip,y+3),fill=INK,width=4)
        d.line((a,y+h-upsweep-5,a+s*hip,y+2),fill=SLATE[4],width=2)
        d.line((a,y+h-upsweep-4,a+s*hip,y+3),fill=SLATE[1])
        for j in range(3):
            d.line((a+s*j,y+h-upsweep-7+j,a+s*j,y+h-upsweep),fill=INK)
            d.point((a+s*j,y+h-upsweep-7+j),fill=SLATE[4])


def timber(d,x,y,w,h,shade=0):
    d.rectangle((x,y,x+w-1,y+h-1),fill=WOOD[0])
    d.rectangle((x+1,y+1,x+w-3,y+h-2),fill=WOOD[3-shade])
    d.line((x+1,y+1,x+1,y+h-2),fill=WOOD[4-shade])


def windows(d,x,y,w,h,warm):
    d.rectangle((x-3,y-3,x+w+2,y+h+2),fill=WOOD[1])
    d.rectangle((x-1,y-1,x+w,y+h),fill=INK)
    for ix in range(0,w-4,6):
        for iy in range(0,h-4,6):
            color=("#f5d793" if iy>=6 else "#db9b60") if warm else ("#738a87" if iy>=6 else "#455761")
            d.rectangle((x+ix,y+iy,x+ix+4,y+iy+4),fill=color)
            d.line((x+ix,y+iy,x+ix+4,y+iy),fill="#b46642" if warm else "#384853")
            d.line((x+ix,y+iy+5,x+ix+4,y+iy+5),fill=WOOD[2])
    d.rectangle((x-4,y+h+1,x+w+3,y+h+3),fill=WOOD[0])
    d.line((x-4,y+h+1,x+w+3,y+h+1),fill=WOOD[4])


def lantern(d,x,y):
    d.line((x,y,x,y+26),fill=WOOD[0])
    d.ellipse((x-7,y+5,x+7,y+23),fill="#9d3733",outline=WOOD[0])
    d.ellipse((x-5,y+6,x+4,y+21),fill="#f55017")
    d.ellipse((x-4,y+8,x,y+18),fill="#ffbe30")
    d.ellipse((x-3,y+10,x+2,y+18),fill="#fff387")
    for i in (9,14,19): d.line((x-5,y+i,x+5,y+i),fill="#ea5225")
    for i in (4,22): d.rectangle((x-3,y+i,x+3,y+i+2),fill=WOOD[0])
    d.line((x-2,y+24,x+2,y+24),fill="#fff27c")
    d.rectangle((x-1,y+26,x+1,y+30),fill="#b24733")


def home(d,shop):
    # 60px doors read at traveller scale, shaded plaster reveals are visible
    # between the dark hinge posts. The two shops have different elevations.
    left,right=13,208
    d.rectangle((left,39,right,185),fill="#e7ae8c",outline=INK,width=2)
    d.rectangle((left+2,43,right-1,55),fill="#be725e")
    d.rectangle((left+2,109,right-1,119),fill="#b16755")
    d.rectangle((left+2,120,right-1,124),fill="#d6806a")
    d.rectangle((left+1,169,right-1,184),fill=SHADE)
    for i in (170,177):
        for a in range(left+1,right-1,23):
            d.rectangle((a,i,min(a+21,right-1),i+5),fill=pick(STONE[:3]))
    for a in (20,66,148,194):
        timber(d,a,40,7,137,1)
    for a in (33,83,119,158):
        windows(d,a,59,30 if a in (33,158) else 24,24,shop and a<100)
    if shop:
        for a in range(18,202,8):
            timber(d,a,80,5,18)
        for i in (80,93): timber(d,12,i,196,5)
    for a in (33,158):
        windows(d,a,131,30,24,shop or a==158)
        if not shop:
            d.rectangle((a,159,a+28,167),fill=WOOD[2])
    door=88 if shop else 82
    timber(d,door-6,116,8,63)
    timber(d,218-door-2,116,8,63)
    d.rectangle((door+1,116,217-door,179),fill=INK)
    for i in range(door+3,214-door,9):
        timber(d,i,122,9,56,1)
        d.rectangle((i+2,125,i+5,147),fill=WOOD[1])
        d.rectangle((i+2,152,i+5,173),fill=WOOD[1])
    for a in (104,114): d.rectangle((a,149,a+2,151),fill="#c6a260")
    for i,w in enumerate((56,64,70)):
        d.rectangle((109-w//2,177+4*i,109+w//2,181+4*i),fill=SHADE)
        d.rectangle((110-w//2,177+4*i,108+w//2,179+4*i),fill=STONE[-1])
    if shop:
        for a in range(77,143,13):
            d.rectangle((a,112,a+12,134),fill=INK)
            d.rectangle((a+1,114,a+11,132),fill="#224450")
            d.line((a+1,129,a+11,129),fill="#d3c18e")
    if shop:
        roof(d,4,95,213,17,4,9)
        lantern(d,64,110);lantern(d,154,110)
    else:
        timber(d,14,94,193,11)
        roof(d,68,98,83,16,4,6)
        lantern(d,145,115)
    roof(d,2,6,217,39,6,13)
    for a in (12,203):
        d.rectangle((a,4,a+5,10),fill=INK)
        d.line((a,4,a+5,4),fill=SLATE[5])


def rampart(d):
    for a in range(0,128,32):
        d.rectangle((a,5,a+18,25),fill=INK)
        d.rectangle((a+1,7,a+17,25),fill="#70485a")
        d.rectangle((a,5,a+18,8),fill="#e7906a")
        d.rectangle((a+6,13,a+11,20),fill=SHADE)
        d.line((a+6,20,a+11,20),fill="#a46e67")
    d.rectangle((0,23,127,97),fill=SHADE)
    for i in range(10):
        y=25+i*7
        for a in range(-8 if i%2 else 0,127,16):
            x=max(a,0); b=min(127,a+14)
            color=pick(["#6a4458","#724858","#805565","#623d55","#593b52"]) if i<8 else "#473451"
            d.rectangle((x,y,b,y+5),fill=color)
            d.line((x,y,b,y),fill="#976060" if i<8 else "#8f5d5d")
            d.line((x,y+6,b,y+6),fill="#473252")
    for y in (23,81):
        d.line((0,y,127,y),fill="#f79866")
        d.line((0,y+1,127,y+1),fill="#6d3e4d",width=2)
    for a in (18,68,103): chips(d,a,75,24,20,LEAVES[1:3]+["#51563b"],22)


def portal(d,water):
    # Recessed concentric cut-stone rings. Water gate has its own water reach;
    # a pair of massive closed doors keeps the land portal out of the route.
    for w,color in ((44,INK),(42,"#c68063"),(38,"#815263"),(34,JOINT),(32,INK)):
        d.pieslice((48-w,47-w,48+w,47+w),180,360,fill=color)
        d.rectangle((48-w,47,48+w,87),fill=color)
    for i in range(13):
        a=i*pi/12
        d.line((48+round(34*cos(a)),47-round(34*sin(a)),48+round(42*cos(a)),47-round(42*sin(a))),fill=JOINT)
    for y in range(50,86,10):
        for a in (6,81):
            d.line((a,y,a+9,y),fill=JOINT)
            d.line((a,y+1,a+9,y+1),fill="#d7916e")
    if water:
        d.rectangle((16,77,80,88),fill=DEEP)
        chips(d,16,79,64,9,[CURRENT,JADE,"#e07d6e"],17)
        d.arc((25,27,77,79),180,310,fill="#66516a",width=3)
        d.line((26,53,26,75),fill="#56475f",width=3)
    else:
        for a in range(22,76,6):
            y=51-round(sqrt(27**2-(a-48)**2))
            d.rectangle((a,y,a+4,84),fill=WOOD[1] if a<48 else "#623c3a")
        for y in range(40,80,12):
            for a in range(28,71,8):
                d.rectangle((a,y,a+1,y+1),fill="#c9975f")
        d.line((48,27,48,85),fill=INK,width=2)
        for a in (40,56): d.ellipse((a-3,59,a+3,67),outline="#c3965c",width=2)
        for y in (84,88,92):
            d.rectangle((1,y,95,y+3),fill=SHADE)
            d.line((2,y,94,y),fill="#ffc476")
            d.line((2,y+1,94,y+1),fill="#b77d74")


def tower(d):
    # Panmen's broad low pavilion has a high ridged roof and a second set
    # of flared eaves around the balcony. A dark dougong band sits underneath.
    for w,y,h in ((158,50,61),(192,112,50)):
        a=128-w//2
        d.rectangle((a,y,a+w,y+h),fill=WOOD[1],outline=INK)
        for x in range(a+4,a+w-4,6):
            d.line((x,y+8,x,y+h-7),fill="#a65a40",width=2)
            d.line((x+1,y+9,x+1,y+h-7),fill="#692f30")
        for x in range(a,a+w+1,w//4):
            timber(d,x-4,y,8,h)
            d.line((x-2,y+3,x-2,y+h-3),fill="#c06542")
            d.rectangle((x-5,y+h-5,x+4,y+h-1),fill=SLATE[3],outline=INK)
        timber(d,a-4,y+3,w+8,6)
        for x in range(a,a+w-4,8):
            d.rectangle((x,y+2,x+4,y+6),fill="#9b593e")
            d.line((x,y+2,x+4,y+2),fill="#efbb6c")
    for a in range(45,212,9):
        timber(d,a,80,5,18)
    timber(d,36,78,184,5)
    d.rectangle((102,60,153,78),fill=WOOD[0],outline="#cd9962",width=2)
    d.polygon([(119,69),(128,64),(137,69),(128,74)],fill="#d9ae6d")
    for a in (37,219): lantern(d,a,120)
    roof(d,3,96,251,25,12,29)
    roof(d,15,10,227,45,13,44)
    for a,s in ((59,-1),(196,1)):
        d.line((a,13,a+5*s,4,a+9*s,2),fill=INK,width=4)
        d.line((a,11,a+5*s,3),fill="#c47455",width=2)
        for i in range(2,6):d.rectangle((a+s*i*6,6+i*5,a+s*i*6+3,11+i*5),fill=INK)


def foliage(d,x,y,w,h,tones=LEAVES,bright=0):
    # Irregular volumes, shaded low and right, with sparse lit seed clusters.
    clusters=[]
    d.ellipse((x-w,y-h,x+w,y+h),fill=tones[1])
    for _ in range(w*h//12):
        a,b=rr(-w,w+1),rr(-h,h+1)
        if (a/w)**2+(b/h)**2>1: continue
        clusters.append((x+a,y+b,rr(5,11),rr(4,8),bright+int(b<0)+int(a<0 and b<h*.6)))
    for a,b,r,v,c in clusters:
        d.ellipse((a-r,b-v,a+r,b+v),fill=tones[0])
    for a,b,r,v,c in sorted(clusters,key=lambda z:z[4]):
        d.ellipse((a-r+1,b-v+1,a+r-1,b+v-2),fill=tones[1+c])
        for _ in range(9):
            dx,dy=rr(-r+1,r),rr(-v,1)
            if (dx/r)**2+(dy/v)**2>1: continue
            d.line((a+dx-1,b+dy,a+dx+rr(1,4),b+dy),fill=tones[min(6,c+pick([1,2,2,3]))])


def willow(d,lean):
    # Branches start in, not beneath, the crown and sweep back toward the river.
    d.ellipse((42,151,129,165),fill="#23314186")
    bends=[(80,152),(92,125),(96,93),(82,54)] if lean else [(105,153),(89,125),(82,90),(86,61)]
    for i,w in enumerate((16,12,9)):
        a,b=bends[i:i+2]
        for j,color in enumerate([INK,WOOD[1],WOOD[2],"#9a7551"]):
            d.line((a[0]-j,a[1],b[0]-j,b[1]),fill=color,width=max(1,w-j*5))
    for a,b in ((36,41),(60,32),(145,54),(119,36)):
        d.line((bends[2],((a+86)//2,b+31),(a,b)),fill=INK,width=7)
        d.line((bends[2],((a+86)//2,b+31),(a,b)),fill=WOOD[2],width=3)
    clumps=[(33,53,20,15),(71,42,46,22),(104,53,34,21),(136,52,27,13),(98,28,33,15)]
    for x,y,w,h in clumps:
        for _ in range(w):
            a=x+rr(-w,w)
            end=y+rr(29,65)+int(abs(a-88)*.25)
            k=rr(0,10)
            for b in range(y,end):
                t=(b-y)/(end-y)
                px=a+round((1 if lean else -1)*(k*t+sin(t*pi)*3))
                d.point((px,b),fill=LEAVES[1])
                if rr(5)>0:
                    d.line((px+1,b,px+1+rr(2),b),fill=LEAVES[pick([2,3,4,4,5])])
    for x,y,w,h in clumps: foliage(d,x,y,w,h)
    foliage(d,81,46,23,15,bright=1)


def ferry(d,small):
    w=118 if small else 180
    d.ellipse((10,57,w-5,67),fill="#173b4bd0")
    for i in range(34):
        x,y=rr(5,w-23),rr(62,73)
        d.line((x,y,x+rr(4,18),y),fill=pick([CURRENT,DEEP,"#d8867c"]))
    d.polygon([(4,36),(36,41),(w-26,41),(w-2,34),(w-13,55),(w-30,62),(31,62),(14,54)],fill=WOOD[1],outline=INK,width=2)
    for i in (41,47,53):
        d.line((i-30,i-2,35,i+2,w-24,i+2,w-10,i-3),fill=WOOD[4] if i==41 else WOOD[2])
    for a in (23,w-26):
        d.line((a,42,a+4,56),fill=INK,width=2)
    for a in range(34,w-30,20):
        d.rectangle((a,20,a+3,41),fill=WOOD[3],outline=INK)
    if small:
        d.polygon([(22,29),(32,15),(82,15),(94,29)],fill=WOOD[4],outline=INK)
        for y in range(18,28,3):d.line((32,y,84,y),fill=WOOD[2])
    else:
        d.rectangle((39,21,136,41),fill=WOOD[2],outline=INK)
        for a in range(41,127,14):
            d.rectangle((a,23,a+11,37),fill="#9a4935",outline=INK)
            d.rectangle((a+2,24,a+9,33),fill="#f5c77b")
            d.line((a+5,24,a+5,33),fill=WOOD[1])
        roof(d,26,5,123,16,5,12)
        d.line((125,34,174,63),fill=INK,width=3)
        d.line((125,34,174,63),fill=WOOD[4])


def props():
    sheet=Image.new("RGBA",(1152,1664))
    regions={}
    def start(name,x,y,w,h):
        nonlocal part
        part = Image.new("RGBA",(w,h))
        regions[name]=(x,y,w,h)
        return ImageDraw.Draw(part)
    def pack():
        name=list(regions)[-1]
        x,y,w,h=regions[name]
        assert sheet.crop((x,y,x+w,y+h)).getbbox() is None, name
        sheet.paste(part,(x,y))
    part=None
    for i in range(2):
        home(start("home"+str(i),i*224,0,224,192),bool(i));pack()
        willow(start("willow"+str(i),448+i*192,0,192,176),bool(i));pack()
        portal(start("portal"+str(i),256+i*96,192,96,96),bool(i));pack()
        ferry(start("ferry"+str(i),i*192,384,192,80),bool(i));pack()
    tower(start("tower",0,192,256,176));pack()
    rampart(start("wall",448,192,128,100));pack()
    for i in range(3):
        d=start("grove"+str(i),i*224,480,224,144)
        tones=[LEAVES,["#282440","#2c3442","#474641","#685940","#a87633","#bf853d","#edbb4e"],
               ["#201e34","#2b3142","#334146","#494a46","#826045","#b37f49","#e1904b"]][i]
        for x,y,w,h in [(49,87,38,39),(97,62,52,47),(166,78,45,37),(121,97,61,34)]:
            foliage(d,x,y+rr(-9,8),w,h,tones)
        pack()
        d=start("shrub"+str(i),i*112,624,112,48)
        d.ellipse((6,30,106,46),fill="#21314088")
        for a in [28,54,84]: foliage(d,a,28,18,rr(9,16),tones,1)
        if i==1:
            for k in range(22):
                x,y=rr(25,89),rr(20,34)
                d.line((x,y,x+2,y),fill=pick(["#f4d48b","#ee8855","#d64f3b"]),width=2)
        pack()
    d=start("deck",672,480,144,60)
    d.rectangle((0,0,143,57),fill=INK)
    for y in range(0,43,7):
        d.rectangle((1,y+1,141,y+6),fill=pick(WOOD[2:4]))
        d.line((2,y+1,140,y+1),fill=WOOD[5])
        chips(d,2,y+2,139,4,WOOD[1:5],30)
    for y in (44,51):
        d.rectangle((2,y,141,y+4),fill=WOOD[1])
        d.line((2,y,141,y),fill=WOOD[3])
    for a in (3,131):
        timber(d,a,13,9,44)
        d.rectangle((a,12,a+8,17),fill=WOOD[5],outline=INK)
        for y in (32,34,36): d.line((a,y,a+9,y),fill="#ceae74")
    pack()
    d=start("lamp",832,0,64,104)
    timber(d,28,16,8,79)
    timber(d,4,8,53,7)
    d.rectangle((22,88,41,99),fill="#815359",outline=INK,width=2)
    d.line((23,91,39,91),fill="#ed9f66")
    lantern(d,12,14);lantern(d,50,14)
    pack()
    # Modular cast shadows share a light direction with the 3D stairs.
    d=start("cast",672,560,224,48)
    d.polygon([(0,0),(201,0),(222,26),(27,26)],fill="#25293c55")
    d.polygon([(0,0),(201,0),(212,12),(12,12)],fill="#25293c4a")
    pack()
    d=start("dapple",672,624,224,64)
    for _ in range(180):
        x,y=rr(6,212),rr(2,56)
        if ((x-106)/99)**2+((y-26)/23)**2<1:
            d.ellipse((x,y,x+rr(6,29),y+rr(2,8)),fill=pick(["#23344339","#26343949","#26343946"]))
    pack()
    d=start("bridge_shadow",0,688,496,88)
    d.polygon([(0,0),(475,0),(493,24),(402,26),(383,48),(93,48),(60,24),(12,24)],fill="#241c3970")
    for _ in range(420):
        x,y=rr(4,468),rr(2,69)
        d.line((x,y,x+rr(5,26),y),fill=pick(["#2e203e55","#62395355","#b9666266","#f4926755"] if y<38 else ["#c6716835","#4b304e33"]))
    pack()
    d=start("shine",0,784,112,32)
    for i in range(32):
        a,b=rr(7,84),rr(2,28)
        d.line((a,b,a+rr(2,16),b),fill=pick(["#ffcb7764","#fea06e58","#ffb963ab","#e6786788"]))
    pack()
    d=start("reeds",112,784,80,48)
    for _ in range(50):
        x=rr(12,68); h=rr(10,34)
        d.line((x,40,x+rr(-11,10),40-h),fill=pick(LEAVES[1:6]),width=rr(1,3))
    chips(d,8,37,64,7,[DEEP,CURRENT,"#a2775b"],32)
    pack()
    panmen_sunset.details(start, pack, roof, lantern, timber, foliage)
    sheet.save(ART/"props/panmen/wumen_moat_props.png")
    return regions
