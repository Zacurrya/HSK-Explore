"""Original pixel art for the Pearl. Run with --write to rebuild the two atlases.
No image inputs. Each terrain is a 32px cell. Props stay intact in separate regions.
"""
from math import sin, cos, pi, sqrt
from pathlib import Path
import random
import sys

from PIL import Image, ImageDraw

ROOT = Path(__file__).resolve().parents[1] / "assets/art"
rng = random.Random(259)
ink = '#182b44'
navy = '#274464'
blue = '#3b6380'
brass = '#d29a54'
light = '#ffda88'
shine = '#ffebbb'
steel = '#7393a5'
silver = '#b5cbd0'
white = '#ecf4e7'
scarlet = '#ad3d5a'


def rgb(c):
    return tuple(bytes.fromhex(c[1:])) if type(c)==str else c


def mix(a,b,k):
    return tuple(round(x*(1-k)+y*k) for x,y in zip(rgb(a),rgb(b)))


def paper(w,h):
    global art,draw,ox,oy
    art = Image.new('RGBA',(w,h))
    draw = ImageDraw.Draw(art)
    ox=oy=0


def origin(x,y):
    global ox,oy
    ox,oy=x,y


def box(x,y,w,h,c):
    draw.rectangle((ox+x,oy+y,ox+x+w-1,oy+y+h-1),fill=c)


def poly(points,c):
    draw.polygon([(ox+x,oy+y) for x,y in points],fill=c)


def line(x,y,u,v,c,w=1):
    draw.line((ox+x,oy+y,ox+u,oy+v),fill=c,width=w)


def oval(x,y,rx,ry,c):
    draw.ellipse((ox+x-rx,oy+y-ry,ox+x+rx,oy+y+ry),fill=c)


def grad(x,y,w,h,a,b,vertical=True):
    n=h if vertical else w
    for i in range(n):
        c=mix(a,b,(i+.5)/n)
        if vertical: box(x,y+i,w,1,c)
        else: box(x+i,y,1,h,c)


def rim(x,y,w,h,c):
    draw.rectangle((ox+x,oy+y,ox+x+w-1,oy+y+h-1),outline=c)


def door(x,y):
    # Fluted metallic lift, reflected bands, floor indicator and call buttons.
    box(x,y,96,128,ink)
    for i in range(3):
        for j in range(8):
            a=x+j*12
            b=y+i*8
            box(a,b,12,8,scarf(i,j))
            poly([(a,b),(a+6,b+7),(a+11,b)],scarf(i,j+2))
            line(a,b,a+6,b+7,'#d79392')
            line(a+6,b+7,a+11,b,'#c38594')
    for j in (24,27,120,124):
        box(x,y+j,96,2,brass if j%2==0 else light)
    box(x+11,y+29,74,90,navy)
    rim(x+10,y+29,76,91,light)
    for dx in (0,86):
        grad(x+dx,y+29,10,91,steel,ink,False)
        box(x+dx+3,y+29,1,91,silver)
    for j in (0,1):
        left=x+15+j*34
        for i in range(32):
            k=max(0,min(1,.31+.2*sin((i+j*2)*.32)+.37*sin(i/12)))
            box(left+i,y+37,1,81,mix('#445979','#edf1e4',k))
        for k in (44,50,79,83):
            line(left,y+k+12,left+31,y+k,'#9daebb')
        box(left+30,y+37,1,81,'#536d88')
    box(x+37,y+27,22,8,ink)
    poly([(x+40,y+32),(x+43,y+28),(x+46,y+32)],light)
    for j in (50,54):
        box(x+j,y+29,2,4,'#ff9066')
    box(x+86,y+67,7,17,ink)
    box(x+88,y+70,3,3,'#7fcfbd')
    box(x+88,y+76,3,3,scarlet)
    box(x+2,y+120,92,2,silver)
    box(x+5,y+125,86,2,steel)


def scarf(i,j):
    return ('#6a355b','#a64266','#963858','#c65a69','#8c345e')[(i+j*3)%5]


def tiles():
    paper(256,320)
    for i in range(8):
        origin(i*32,0)
        a,b,c = ('#d4c1ad','#faf0d8','#b5a398') if i<4 else ('#99b3be','#dce5e1','#7994a9')
        box(0,0,32,32,mix(a,b,.26+i%4*.026))
        box(0,0,32,1,c)
        box(0,0,1,32,c)
        line(1,1,30,1,mix(a,b,.79))
        line(1,1,1,30,mix(a,b,.79))
        for _ in range(7):
            x,y=rng.randrange(2,23),rng.randrange(5,25)
            line(x,y,x+rng.randint(1,7),y-rng.randint(0,3),mix(a,b,.5))
        origin(i*32,32)
        box(0,0,32,32,ink)
        if i==0:
            box(0,0,32,32,'#983650')
            for k in range(0,32,4):
                for j in range(0,32,4):
                    box(k,j,2,1,'#a43c56')
        elif i==1:
            box(0,1,32,30,brass)
            rim(1,1,30,30,light)
        elif i==2:
            grad(0,0,32,32,'#7b96a8','#526b89',False)
            line(1,0,1,31,silver)
            line(31,0,31,31,navy)
        elif i==3:
            grad(0,0,32,32,'#c69b71','#906a60')
            for x in (2,6,24,28): box(x,0,1,32,'#d6aa7b')
            line(0,30,31,30,brass)
            line(0,31,31,31,ink)
        elif i==4:
            grad(0,0,32,32,'#243854','#405976')
            box(0,24,32,2,light)
            box(0,29,32,2,steel)
        elif i==5:
            glass(0)
        elif i==6:
            grad(0,0,32,32,'#d2b99b','#f2dabc',False)
            line(0,0,0,31,'#ab8c73')
            line(0,31,31,31,'#c7ab92')
            line(1,0,1,30,'#faecd4')
        else:
            grad(0,0,32,32,'#355674','#223d5d')
            line(0,0,31,0,steel)
            line(0,30,31,30,ink)
        origin(i*32,64)
        glass(i)
        origin(i*32,96)
        # All four open ends, straights and corners for a brass boundary.
        for k in [(0,2),(1,3),(0,1),(1,2),(2,3),(3,0),(0,),(2,)][i]:
            x,y=[(16,0),(31,16),(16,31),(0,16)][k]
            line(16,16,x,y,'#81604d',5)
            line(16,16,x,y,brass,3)
            line(16,16,x,y,light,1)
        if i >= 2:
            oval(16,16,3,3,brass)
            oval(16,16,1,1,shine)
    # 9-cell runner. Pairs of gilt rules bound a quieter jacquard field.
    for i in range(9):
        origin(i%3*32,(4+i//3)*32)
        box(0,0,32,32,'#9a324f')
        for x in range(4,32,8):
            for y in range(4,32,8):
                poly([(x-2,y),(x,y-2),(x+2,y),(x,y+2)],'#ae3d56')
        for k,c in [(0,'#692b45'),(2,brass),(3,light),(6,brass)]:
            if i%3==0: box(k,0,1,32,c)
            if i%3==2: box(31-k,0,1,32,c)
            if i//3==0: box(0,k,32,1,c)
            if i//3==2: box(0,31-k,32,1,c)
    # Repeatable projecting cornice, support piers, railing and sill.
    for idx in range(5):
        origin((idx+3)*32,128)
        if idx==0:
            grad(0,0,32,32,navy,ink)
            for y,c in [(1,steel),(5,brass),(6,light),(22,brass),(26,silver),(29,steel)]: box(0,y,32,1,c)
        elif idx==1:
            grad(0,0,32,32,navy,blue)
            for dx in (1,3,6,24,27,29): box(dx,0,1,32,silver if dx%2 else steel)
        elif idx==2:
            grad(0,0,32,32,navy,ink)
            for y in (7,12,17,22):
                box(2,y,28,2,steel)
        elif idx==3:
            box(0,5,32,24,(153,213,222,137))
            for y,c in [(3,brass),(4,light),(5,brass),(28,steel),(30,ink)]: box(0,y,32,2,c)
            box(0,4,3,25,navy)
            line(8,25,22,10,white)
        else:
            grad(0,0,32,32,steel,navy)
            box(0,1,32,2,white)
            box(0,7,32,2,light)
            box(0,30,32,2,ink)
    for i in range(8):
        origin(i*32,224)
        for y in range(4):
            for x in range(2):
                k=x+i*2
                box(x*16,y*8,16,8,scarf(y,k))
                poly([(x*16,y*8),(x*16+8,y*8+7),(x*16+15,y*8)],scarf(y+2,k))
                line(x*16,y*8,x*16+8,y*8+7,'#dc8b9c')
                line(x*16+8,y*8+7,x*16+15,y*8,'#d97d96')
        box(0,30,32,2,brass)
        origin(i*32,256)
        # Companion ceramic floor edges, flush corners, and return thresholds.
        box(0,0,32,32,navy)
        box(1,1,30,30,blue)
        for k in [(0,),(1,),(2,),(3,),(0,1),(1,2),(2,3),(3,0)][i]:
            for j,col in enumerate([ink,brass,light,navy,steel]):
                if k==0:box(0,j,32,1,col)
                if k==1:box(31-j,0,1,32,col)
                if k==2:box(0,31-j,32,1,col)
                if k==3:box(j,0,1,32,col)
    origin(0,0)
    return art.crop((0,0,256,288))


def glass(i):
    box(0,0,32,32,(72,176,219,71))
    for j,col in enumerate([ink,steel,silver]):
        rim(j,j,32-2*j,32-2*j,col)
    if i%3!=0:
        line(4,24+i%3,24+i%3,4,(193,233,250,91),2)
        line(10,27,27,10,(230,253,254,96))
    for x in (1,29):
        for y in (1,29):
            box(x,y,2,2,white)
            box(x+1,y+1,1,1,navy)


def ticket():
    grad(4,25,248,156,navy,ink)
    for i in range(3):
        x=11+i*79
        box(x,66,76,71,steel)
        grad(x+2,68,72,63,navy,'#3b6178')
        for k in range(3):
            line(x+8+k*12,109,x+44+k*12,73,'#527c96',2)
        box(x+4,72,28,24,ink)
        for j in range(4):
            box(x+6,74+j*5,18-j%2*4,2,light if j==0 else silver)
            box(x+26,74+j*5,4,2,brass)
        box(x+39,104,27,18,ink)
        box(x+41,106,23,13,blue)
        for j in range(3): box(x+44,109+j*3,11+j*2,1,'#95e4d4')
        box(x+49,122,6,8,ink)
        box(x+43,128,18,2,ink)
        box(x+9,122,19,7,white)
        box(x+11,123,15,3,steel)
        box(x+1,63,74,3,light)
        box(x+7,63,62,2,shine)
        box(x+1,47,74,14,navy)
        for n in range(i+1):
            box(x+35+5*n,50,3,8,light)
    for x in range(4,252,8):
        box(x,141,3,36,blue)
    grad(1,130,254,9,white,steel)
    box(1,139,254,4,brass)
    box(1,140,254,1,light)
    box(2,173,252,3,brass)
    grad(6,176,245,6,steel,ink)
    box(0,8,256,33,ink)
    grad(3,7,250,26,'#9a3b59','#5f2a51')
    for i in range(16):
        x=i*16
        line(x,8,x+8,30,'#e99d82')
        line(x+8,30,x+15,8,'#b76f70')
    box(0,6,256,2,brass)
    box(1,32,254,3,light)
    box(84,10,88,19,ink)
    rim(84,10,88,19,brass)


def miniature_tower(x,y):
    for dx in (-3,0,3):box(x+dx,y+27,2,57,shine)
    for s in (-1,1):
        line(x+s*3,y+67,x+s*15,y+84,silver,3)
        oval(x+s*13,y+81,2,2,white)
    line(x,y,x,y+28,scarlet,2)
    for k in range(5): box(x-3,y+35+k*6,7,2,'#d68293')
    for h,r in [(18,3),(28,6),(67,7)]:
        oval(x,y+h,r,r,steel)
        oval(x,y+h-1,r,r-1,scarlet)
        line(x-r,y+h,x+r,y+h,shine)
        box(x-2,y+h-3,2,2,white)


def diorama(tower):
    oval(80,103,79,12,(19,37,60,61))
    oval(80,94,78,16,ink)
    box(2,70,157,25,navy)
    oval(80,86,78,18,brass)
    box(2,70,157,16,navy)
    for x in range(8,155,6):line(x,85,x,89,steel)
    oval(80,74,78,21,light)
    oval(80,73,76,20,ink)
    oval(80,73,73,18,blue)
    for x in range(30,137,11):
        h=rng.randrange(10,30)
        box(x,78-h,9,h,steel)
        box(x,76-h,6,h,silver)
        for i in range(h//4):
            box(x,79-h+i*4,5,1,navy)
    if tower: miniature_tower(80,1)
    else:
        for x in (42,79,111):
            box(x,37,23,40,'#bb815e')
            box(x+2,41,18,35,shine)
            for j in range(3):
                for i in range(3):
                    box(x+3+i*6,46+j*10,3,6,navy)
            box(x-1,37,25,4,light)
            if x==79:
                box(x+4,17,14,21,brass)
                oval(x+11,26,5,5,shine)
                line(x+11,26,x+11,23,navy)
                line(x+11,26,x+14,26,navy)
                poly([(x,17),(x+11,5),(x+22,17)],'#497a73')
            else:
                oval(x+11,36,10,9,'#477571')
    box(49,93,64,11,brass)
    box(51,94,60,9,ink)
    for i in range(3): box(56,96+i*2,48-5*i,1,light)


def window():
    grad(0,0,128,96,'#6e98c7','#f6c289')
    for i in range(0,128,14):
        z=rng.randrange(40,74)
        box(i,z,13,96-z,steel)
        for y in range(z+3,90,5):box(i+1,y,9,2,silver)
    for i in range(16,116,12):
        h=rng.randrange(62,82)
        oval(i,h+9,16,17,'#23546a')
        oval(i,h+3,12,13,'#397668')
        oval(i-3,h-3,7,8,'#74a87a')
    for i in (0,42,83,124):
        box(i,0,4,96,navy)
        box(i+1,0,1,96,silver)
    for j in (0,24,91):
        box(0,j,128,4,navy)
        box(0,j+2,128,1,light)
    for x in (6,49,91):
        line(x,61,x+29,30,(196,226,232,160),2)


def streets():
    # Down view, not another horizontal skyline: ribbon of road, treetops, roofs.
    box(0,0,192,96,'#3b7d76')
    for _ in range(136):
        x,y=rng.randrange(4,187),rng.randrange(5,91)
        oval(x,y,3,3,rng.choice(('#418f85','#6a9d78','#356874')))
    for w,c in [(24,steel),(19,ink),(15,blue),(2,'#debc84')]:
        line(-10,15,202,87,c,w)
        line(38,110,141,-8,c,w)
    for x in range(1,178,19):
        box(x,23+round(x*.33),6,2,rng.choice((light,white,scarlet)))
    # White lane dividers, crosswalks, traffic, flat-roof plant and cooling fans.
    for x in range(0,180,13):
        a=int(18+x*.34)
        line(x,a-6,x+6,a-4,white)
        box(x+2,a+6,4,2,scarlet if x%2 else white)
    for i in range(5):
        line(77+i*2,34+i,73+i*2,46+i,silver)
    for x,y,s in [(14,54,19),(112,64,8),(140,6,15),(162,13,12),(42,4,9),(68,9,9)]:
        box(x+3,y+7,s,s,ink)
        box(x,y,s,s,steel)
        box(x,y,s-2,s-2,silver)
        box(x+3,y+3,s-6,s-6,navy)
        box(x+3,y+3,3,3,white)
        box(x+4,y+4,1,1,blue)


def floor_view():
    global art,draw,ox,oy
    saved = (art,draw,ox,oy)
    paper(192,96)
    streets()
    picture = art
    art,draw,ox,oy = saved
    return picture


def props():
    paper(512,608)
    ticket()
    origin(256,0);door(0,0)
    origin(352,0);window()
    origin(268,353);window()
    origin(0,490);window()
    origin(0,192);diorama(True)
    # A private canvas clips the descending roads at the edge of the glass bay.
    streets_image = floor_view()
    art.paste(streets_image,(320,192))
    origin(160,192);diorama(False)
    origin(0,320)
    # Accent bench, potted plant and brass stanchion.
    for x in (9,80):box(x,17,6,14,ink)
    box(1,2,94,18,ink)
    for j in (4,9,14):
        grad(3,j,90,4,'#eba660','#9e5b48')
    grad(0,18,96,8,'#f2bc77','#a46449')
    box(0,26,96,2,navy)
    for x in (1,47,91):box(x,10,4,14,navy)
    origin(96,320)
    box(4,18,24,12,navy)
    box(6,20,20,8,blue)
    box(3,17,26,2,light)
    for _ in range(15):
        x=rng.randrange(4,28)
        y=rng.randrange(5,17)
        oval(x,y,4,4,'#275658')
        oval(x-1,y-2,3,3,rng.choice(('#579d70','#89b97c','#337970')))
    origin(128,320)
    oval(9,27,8,3,ink)
    oval(9,26,7,2,brass)
    box(7,5,5,22,ink)
    box(8,5,2,21,light)
    oval(9,5,5,5,ink)
    oval(9,4,4,4,brass)
    oval(8,3,2,2,shine)
    origin(160,320)
    # Contactless ticket pedestal.
    box(6,2,44,75,ink)
    grad(9,37,38,37,steel,navy,False)
    box(8,6,40,35,silver)
    box(10,8,36,30,navy)
    box(13,10,30,5,scarlet)
    for j in range(3):
        box(14,19+j*6,17,2,light)
        box(36,19+j*6,5,3,white)
    box(6,42,44,3,brass)
    box(15,50,26,6,ink)
    box(17,52,21,1,'#8ddfd2')
    box(2,73,52,6,ink)
    origin(224,320)
    for n in range(2):
        # Curved window buttresses. Both halves turn towards the deck centre.
        for y in range(156):
            width=5+round(10*((y-80)/80)**2)
            x=0 if n==0 else 16-width
            box(x+n*16,y,width,1,ink)
            box(x+1+n*16,y,width-3,1,blue)
            box(x+2+n*16,y,1,1,silver)
    return art


def inlay():
    """Segmented elliptical brass arc (15 x 5 quarter), reflected by the editor."""
    paper(480,160)
    for x in range(480):
        for y in range(160):
            r=sqrt(((479.5-x)/468)**2+((159.5-y)/153)**2)
            if not (.94<r<1.003):
                continue
            c=brass if r>.992 or .971<r<.979 or r<.947 else light if r>.987 or r<.956 else '#3f6078'
            box(x,y,1,1,c)
    return art


def bund():
    """Stylised west-facing view: Puxi beyond the river, never the Pearl itself."""
    paper(936,136)
    grad(0,0,936,74,'#879dd0','#ffba8c')
    for _ in range(34):
        x,y=rng.randrange(936),rng.randint(6,44)
        for i in range(7):
            oval(x+i*7,y+rng.randint(-2,3),rng.randint(5,12),rng.randint(1,4),
                 mix('#ffa37b','#ffd8af',i*.14))
    oval(609,32,14,14,'#ffdc99')
    oval(609,32,11,11,'#ffefc3')
    for j in range(3):
        x=0
        while x<936:
            w=rng.randint(9,23)
            y=rng.randint(28+j*10,53+j*6)
            a=mix('#93899b','#3f516f',j*.35+rng.random()*.16)
            box(x,y,w,87-y,a)
            box(x,y,w//4,87-y,mix(a,'#ffad86',.42))
            box(x+2,y-3,w//2,4,a)
            for yy in range(y+3,70,4):
                for xx in range(x+2,x+w-3,4):
                    if rng.random()<.5:
                        box(xx,yy,2,1,rng.choice(('#ffd295','#c2a4a0','#8985a0')))
            x+=w
    box(0,66,936,25,'#353e5d')
    for i in range(26):
        x=36*i
        y=rng.randint(53,63)
        if i==10:
            y=52
            oval(x+18,y,12,12,'#4a716b')
            box(x+9,y-12,18,3,'#75a091')
            box(x+17,y-18,2,7,brass)
        if i==11:
            y=54
            box(x+9,27,18,30,'#e0ae82')
            box(x+10,28,3,28,'#9d6c60')
            oval(x+18,37,7,7,'#463d52')
            oval(x+18,37,6,6,shine)
            line(x+18,37,x+18,33,ink)
            line(x+18,37,x+21,37,ink)
            for j in range(3):
                box(x+7+j*2,28-j*3,22-j*4,3,'#de9864')
                box(x+7+j*2,28-j*3,22-j*4,1,light)
            line(x+18,21,x+18,13,ink)
        if i==17:
            y=48
            poly([(x+4,y),(x+18,y-19),(x+33,y)],'#285c63')
            poly([(x+4,y),(x+18,y-19),(x+14,y)],'#629585')
        stone=rng.choice(('#c89268','#dca47a','#ceb095','#bd8264'))
        box(x+1,y,34,85-y,stone)
        for j in range(x+3,x+33,6):
            box(j,y+4,2,78-y,shine)
            for yy in range(y+5,80,6): box(j+2,yy,3,4,'#714e56')
        if i%5 in (0,1):
            for j in range(5):
                box(x+4+j*6,y+4,2,77-y,stone)
                for yy in range(y+5,80,6):
                    box(x+4+j*6,yy,2,3,'#734c59')
                    box(x+4+j*6,yy,1,2,'#f0b777')
        if i%4==3:
            box(x+3,y+11,29,2,brass)
            box(x+3,y+12,29,1,light)
        if i%6==1:
            poly([(x+1,y),(x+18,y-7),(x+35,y)],'#f6c38c')
        if i in (3,9,15,19,22):
            for j in (1,26):
                box(x+j,y-6,9,86-y,'#9b675c')
                for k in range(y,79,5):
                    box(x+j+2,k,5,3,'#674959')
                    box(x+j+2,k,4,2,'#ffd193')
                oval(x+j+4,y-6,4,3,'#416674')
        box(x,y,36,3,light)
        box(x+2,y-3,32,3,stone)
        box(x+3,y-3,30,1,shine)
        box(x,79,36,2,light)
    for i in range(0,936,8):
        oval(i,86,6,4,'#2e5563')
        oval(i,84,4,3,'#44706c')
        box(i,89,4,1,light)
    box(0,91,936,2,brass)
    grad(0,93,936,43,'#915d78','#36547e')
    for _ in range(1350):
        x=rng.randrange(936)
        y=rng.randrange(93,136)
        fg=rng.choice(('#8a758b','#675880','#be836e','#fba567','#ffdb90'))
        if abs(x-610)>60 and rng.random()<.72:
            fg=rng.choice(('#556082','#444f7a','#66627e'))
        box(x,y,rng.randint(1,7),1,fg)
    for x,y in [(86,111),(300,119),(467,102),(725,122),(866,109)]:
        poly([(x,y),(x+25,y),(x+22,y+4),(x+5,y+4)],ink)
        box(x+5,y-3,16,3,white)
        box(x+10,y-5,5,2,steel)
        box(x-13,y+4,30,1,silver)
    return art


def write():
    if '--write' not in sys.argv:
        raise SystemExit('Pass --write to regenerate the original Pearl atlas and fixtures.')
    terrain=tiles()
    for y in range(9):
        for x in range(8):
            if y in (5,6) and x>=3: continue
            alpha=terrain.crop((32*x,32*y,32*x+32,32*y+32)).getchannel('A').getextrema()
            assert alpha[1]==255
            if y==0: assert alpha[0]==255
    terrain.save(ROOT/'tilesets/pearl_gallery.png')
    inlay().save(ROOT/'tilesets/pearl_annulus.png')
    bund().save(ROOT/'backgrounds/bund_from_pearl.png')
    props().save(ROOT/'props/shanghai/pearl_fixtures.png')


if __name__=='__main__':
    write()
