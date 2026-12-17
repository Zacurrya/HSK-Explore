"""Original 1:1 scene parts for the pottery passage. Pillow; no scene writes.

Every cell is on the native 32 px grid. Coordinates in the index are pixels,
including transparent padding above the feet of tall, depth-sorted fixtures.
"""
from pathlib import Path
import json
from math import sin
from random import Random
from PIL import Image, ImageDraw

OUT = Path(__file__).resolve().parents[1] / 'assets/art/props/jingdezhen'
parts = {}
ink, dark, wine, clay, oak, sun = '#231e32','#392734','#633638','#975142','#c4774b','#f3ba6a'
ice, blue, cobalt, aqua, white = '#c2e6e5','#4d7bb3','#263976','#71b2bf','#fffae6'


def part(name, width, height):
    global img, d, rng
    rng = Random(name)
    img = Image.new('RGBA',(width,height))
    d = ImageDraw.Draw(img)
    parts[name] = img


def box(x,y,w,h,c,stroke=None):
    d.rectangle((x,y,x+w-1,y+h-1),c,stroke)


def line(points,c,width=1):
    d.line(points,c,width)


def oval(x,y,a,b,c,stroke=None):
    d.ellipse((x-a,y-b,x+a,y+b),c,stroke)


def timber(x,y,w,h,bright=False):
    box(x,y,w,h,wine,ink)
    box(x+1,y+1,w-2,h-3,oak if bright else clay)
    box(x+1,y+1,w-2,1,sun if bright else oak)
    for _ in range(w*h//42):
        box(rng.randrange(x+1,x+w-4),rng.randrange(y+1,y+h-1),3,1,clay if bright else wine)


def pine(x,y,c):
    # Distinct bent trunk, branched pads and small cobalt reflection.
    line([(x,y),(x-2,y-3),(x+1,y-7),(x-1,y-11),(x-5,y-13)],c,2)
    line([(x+1,y-6),(x+6,y-9),(x+9,y-8)],c)
    line([(x,y-6),(x-7,y-5),(x-9,y-7)],c)
    for a,b,n in [(-6,-14,5),(-2,-16,3),(-9,-8,4),(7,-10,5),(5,-12,2),(-5,0,7),(6,1,3)]:
        oval(x+a,y+b,n,1,c)
        box(x+a-1,y+b-2,3,1,c)


def vessel(x,y,s=1,finish='pine',kind='vase'):
    # Scanline profiles: rim to foot; the decoration follows the body.
    if kind=='vase':
        rows=[6,6,5,5,4,4,4,4,4,4,5,6,8,10,12,13,14,15,15,15,15,15,15,15,15,15,15,15,15,14,14,13,13,12,12,11,11,10,10,10,10,11,11]
    else:
        rows=[20,20,20,20,20,19,19,19,19,18,18,18,17,17,17,16,16,15,14,13,12,11,10,9,9,9,10,10]
    h=round(len(rows)*s)
    band=cobalt if finish=='pine' else {'clay':'#98513a','raw':'#9c7359','jade':'#276475','plain':'#8ba9c0'}[finish]
    tones={'clay':['#6c3832','#b65f40','#dc8855','#ffba70'],'raw':['#8a6557','#bd9b76','#e6c291','#ffdfac'],'jade':['#225366','#448386','#70bbac','#a2d2b8']}.get(finish,['#577692','#82abba',ice,white])
    oval(x,y,round(15*s),max(1,round(4*s)),'#2e192873')
    for j in range(h):
        i=int(j/s)
        r=round(rows[i]*s)
        yy=y-h+j
        box(x-r,yy,2*r+1,1,ink)
        if not j or j==h-1:
            continue
        for ratio,col in zip([1,.81,.56,.29],tones):
            start=x-r+1
            box(start,yy,max(1,round(2*r*ratio)-1),1,col)
        if i in [1,4,len(rows)-5,len(rows)-3] or (kind=='vase' and i in [12,14,15]):
            box(x-r+1,yy,2*r-1,1,band)
    rim=round(rows[0]*s)
    oval(x,y-h+1,rim,max(1,round(rim*.20)),tones[-1],ink)
    oval(x,y-h+1,max(1,rim-2),max(0,round(rim*.17)-1),tones[0])
    if finish=='pine':
        if s>=.96:
            pine(x,y-6,cobalt)
        else:
            for dx in [-.56,0,.56]:
                cx=x+round(dx*(15 if kind=='vase' else 20)*s)
                cy=y-round(s*(18 if kind=='vase' else 13))
                oval(cx,cy,max(1,round(3*s)),max(1,round(3*s)),blue)
                line([(cx-2,cy+2),(cx+1,cy-2)],cobalt)
                d.point((cx-1,cy),ice)
    line([(x-round(9*s),y-round(16*s)),(x-round(9*s),y-round(14*s))],tones[-1])


def food(x,y,steamer=False):
    oval(x,y,16,5,'#30192d77')
    if steamer:
        for i in range(2):
            oval(x,y-i*7,16,6,clay,ink)
            box(x-16,y-5-i*7,33,6,oak,ink)
            for a in [-13,-7,-5,7,11]:
                box(x+a,y-5-i*7,1,5,sun if a<0 else clay)
        oval(x,y-12,16,6,sun,ink)
        oval(x,y-12,13,5,wine)
        for a,b in [(-8,-13),(0,-14),(8,-13),(-4,-10),(5,-10)]:
            oval(x+a,y+b,4,2,'#cfa279',wine)
            oval(x+a,y+b-1,3,2,white)
            box(x+a-2,y+b,4,1,'#90ad67' if a<1 else '#eca458')
            d.point((x+a+1,y+b-2),'#cd8562')
        for a in [-6,5]:
            for i in range(14):
                box(x+a+int(1.8*sin(i/2)),y-16-i,2,1,'#fff5d6ad')
    else:
        vessel(x,y,.55,'pine','bowl')
        oval(x,y-14,9,2,oak)
        for a in range(6):
            box(rng.randrange(x-8,x+7),y-15+a%3,2,1,rng.choice(['#73a347','#e6422d',sun]))
        for a in [2,5]:
            line([(x+a,y-14),(x+a+7,y-27)],ink,2)
            line([(x+a+6,y-25),(x+a+7,y-27)],sun)


def table(x,y,w):
    oval(x+w//2,y-3,w//2,4,'#2a1b3077')
    for a in [x+4,x+w-12]:
        timber(a,y-27,8,28)
        box(a+1,y-8,6,3,sun)
    timber(x+5,y-20,w-10,6)
    timber(x,y-38,w,19,True)
    for v in [6,12]:
        box(x+1,y-38+v,w-2,1,clay)
    timber(x-1,y-22,w+2,6)
    for a in [x+4,x+w-7]:
        box(a,y-20,2,2,sun)


def foliage(x,y,r):
    # Alternating warm tops and cool lower clusters.
    cols = ['#1e3941','#25504c','#34725a','#59914f','#92b754','#caba65']
    for j in range(4):
        for _ in range(r*2):
            u=rng.randint(-r,r)
            v=rng.randint(-r//4,r//4)-int((r-abs(u))*.5)-j*r//5
            oval(x+u,y+v,max(2,r//4),max(1,r//6),cols[j])
            box(x+u-1,y+v-r//6,3,1,cols[j+1])
            if j>1 and rng.randrange(4)==0:
                box(x+u+1,y+v-r//6-1,2,2,rng.choice([sun,'#ef7957',cols[5]]))


def plant(x,y):
    vessel(x,y,.65,'jade','bowl')
    for a in [-6,1,5]:
        line([(x,y-17),(x-2,y-30),(x+a,y-34)],ink,2)
    foliage(x,y-29,12)


def lamp(x,y,red=False):
    c=['#92343b','#ea5140','#ff9251'] if red else ['#b46535','#f0ae4d','#ffe390']
    line([(x,y),(x,y+45)],ink)
    box(x-4,y+10,9,5,dark,ink)
    for a in [-6,0,6]:
        oval(x+a,y+22,6,10,c[0],ink)
    oval(x,y+22,10,10,c[1])
    for a in [-5,0,5]:
        oval(x+a,y+21,2,8,c[2])
    box(x-5,y+31,11,4,clay,ink)
    box(x-4,y+32,9,1,sun)
    box(x-1,y+36,3,8,'#c34331')
    box(x-1,y+38,3,1,sun)


def hero():
    part('PineStudy',96,96)
    table(3,94,90)
    box(15,58,62,18,cobalt,ink)
    box(16,59,60,1,aqua)
    box(16,73,60,1,aqua)
    vessel(45,64,1.3,'pine','bowl')
    vessel(76,69,.33,'jade','vase')
    vessel(13,70,.35,'pine','bowl')
    part('TowerSnapshot',64,64)
    # A framed photograph of the teacher and the green-clad traveller.
    timber(5,13,53,44)
    box(8,16,47,37,'#ffe1ac')
    box(10,18,43,31,'#90c5ce')
    box(10,39,43,10,'#729661')
    for j in range(4):
        x=32
        y=37-j*5
        box(x-6+j,y,13-2*j,4,clay)
        box(x-5+j,y,2,3,sun)
        line([(x-10+j,y-2),(x-6+j,y),(x+6-j,y),(x+10-j,y-2)],ink,2)
        box(x-6+j,y-1,13-j*2,1,sun)
    box(31,18,2,4,wine)
    for a,b,suit in [(19,38,'#d46e41'),(45,35,'#226350')]:
        oval(a,b+11,5,8,suit,ink)
        oval(a,b,5,5,ink)
        oval(a,b+1,4,3,'#f6bb73')
        line([(a-3,b),(a,b-2),(a+4,b-1)],ink)
        for k in [-2,2]:
            d.point((a+k,b+1),ink)
        box(a-1,b+6,2,6,ice)
    timber(2,50,59,6)
    vessel(6,58,.35,'pine','bowl')


def benches():
    for title in ['Bisque','Painted','Clay','Glaze','Dinner','Steam','Brushes','Wheel','Vases','Tea']:
        part(title,96,96)
        table(3,92,90)
        if title in ['Bisque','Glaze','Painted','Clay','Vases','Tea']:
            finish={'Bisque':'raw','Glaze':'jade','Clay':'clay'}.get(title,'pine')
            if title in ['Tea','Painted','Vases']:
                box(6,55,84,18,cobalt,ink)
                box(9,56,2,15,aqua)
                box(86,56,2,15,aqua)
            if title=='Tea':
                vessel(48,65,.67,'jade')
                for a in [14,28,68,82]:
                    vessel(a,68,.30,'pine','bowl')
            elif title=='Vases':
                for a,s in [(19,.75),(46,1.28),(77,.72)]:
                    vessel(a,65,s,finish)
            else:
                for i in range(4):
                    vessel(14+22*i,61,.57,finish,'bowl' if i%2 else 'vase')
                for i in range(3):
                    vessel(23+23*i,69,.4,finish,'bowl')
        if title in ['Dinner','Steam']:
            food(23,65,title=='Steam')
            food(70,65,True)
            vessel(44,69,.28,'jade','bowl')
        if title=='Brushes':
            box(25,55,46,17,ice,ink)
            for i in [10,14,18,21]:
                line([(15,58),(i,37)],ink,2)
                box(i-1,34,2,4,sun)
            vessel(15,65,.36,'jade')
            for i in range(2):
                vessel(80,60+i*10,.29,'pine','bowl')
            pine(46,69,cobalt)
            line([(60,70),(74,54)],dark,2)
        if title=='Wheel':
            for a in [21,68]:
                oval(a,65,19,7,dark,ink)
                oval(a,62,19,7,'#efa354',ink)
                oval(a,62,15,5,oak,wine)
                oval(a,62,10,3,clay,wine)
                vessel(a,61,.62,'raw' if a==21 else 'clay','vase' if a==21 else 'bowl')
    for title in ['Display','Drying','Larder','Packing','Market']:
        part(title,96,96)
        oval(48,91,47,4,'#2a1b3077')
        timber(4,16,88,77)
        box(8,20,80,66,dark)
        for row in range(2):
            y=47+row*36
            timber(3,y,90,6,True)
            if title=='Larder':
                food(30,y,True)
                food(66,y,row==0)
            elif title=='Packing':
                for i in [12,48]:
                    timber(i,y-19,34,19,True)
                    box(i+15,y-18,4,17,'#efe4b9')
                    box(i+4,y-7,7,4,white)
            else:
                for i in range(4):
                    finish='raw' if title=='Drying' else ['pine','jade','plain','pine'][(i+row)%4]
                    vessel(18+i*20,y-1,.51,finish,'bowl' if i==row else 'vase')
        if title in ['Display','Market','Larder']:
            c='#ae3436' if title=='Larder' else cobalt
            if title=='Market':
                c='#146067'
            for i in range(8):
                x=i*12
                box(x,3,12,14,c,ink)
                box(x+1,4,10,2,clay if title=='Larder' else blue)
                oval(x+6,16,6,4,c,ink)
                line([(x+2,16),(x+6,17),(x+10,16)],sun if title=='Larder' else ice)
        else:
            timber(2,12,92,5,True)
    part('Plant',32,64)
    plant(16,62)
    part('FloorVase',32,64)
    vessel(16,61,.98)
    part('FloorLamp',32,96)
    timber(5,87,22,8)
    timber(12,40,8,49)
    lamp(16,12,True)
    timber(1,17,30,5)
    part('TeaStool',32,32)
    for x in [4,22]:
        timber(x,12,6,16)
    timber(2,5,28,13,True)
    part('Stove',64,96)
    timber(2,51,60,41)
    box(8,65,48,20,ink)
    for i in range(26):
        box(rng.randint(8,53),rng.randint(72,82),3,2,rng.choice([clay,'#c83f32',sun]))
    timber(1,42,62,14,True)
    oval(32,46,26,7,dark,ink)
    food(32,45,True)
    part('Turntable',64,96)
    oval(32,90,29,6,'#2a1b3077')
    timber(19,59,26,32)
    oval(32,79,25,8,wine,ink)
    oval(32,76,25,7,oak,ink)
    timber(23,56,18,18)
    oval(32,58,27,10,wine,ink)
    oval(32,54,27,10,oak,ink)
    oval(32,54,20,7,sun,clay)
    vessel(32,53,.84,'raw')


def facade():
    for name in ['Industrial','Gallery','Kitchen','Pottery','Whitewall','Gateway']:
        part(name,96,64)
        brick=name in ['Industrial','Pottery','Gateway']
        box(0,0,96,64,dark)
        for y in range(0,60,6):
            for x in range(-8 if y%12 else 0,96,16):
                c=rng.choice([clay,'#823e36','#a55843']) if brick else rng.choice(['#cfad83','#e7c599','#e8ceaa'])
                box(x,y,15,5,c)
                box(x+1,y,6,1,oak if brick else '#f7dfb7')
        timber(0,55,96,9)
        for i in [1,87]:
            timber(i,0,8,61)
        if name=='Gateway':
            timber(13,8,70,56,True)
            box(18,9,60,55,ink)
            for m in range(4):
                box(21+m*3,51+m*3,54-m*6,3,['#714135','#ac6443','#d79158',sun][m])
            for x in [14,82]:
                lamp(x,3,True)
            for x in range(18,78,15):
                box(x,6,15,18,cobalt,ink)
                box(x+1,8,13,2,aqua)
                box(x+2,19,11,2,ice)
        elif name=='Whitewall':
            foliage(22,56,14)
            for x in [62,82]:
                foliage(x,57,12)
        else:
            timber(14,7,68,43)
            for i in range(6):
                for j in range(2):
                    x=18+i*10
                    y=11+17*j
                    box(x,y,10,17,ink)
                    if name in ['Industrial','Gallery']:
                        c=ice if name=='Gallery' else aqua
                        box(x+1,y+1,8,15,c)
                        box(x+1,y+1,8,4,blue)
                        line([(x+1,y+11),(x+8,y+4)],white if name=='Gallery' else ice,2)
                        line([(x+2,y+14),(x+8,y+8)],white if name=='Gallery' else ice)
                    else:
                        box(x+1,y+1,8,15,oak)
                        box(x+1,y+6,8,9,sun)
                        box(x+1,y+9,8,5,'#ffdb8e')
            timber(11,46,74,5,True)
            if name in ['Kitchen','Pottery']:
                lamp(48,-3,name=='Kitchen')
            if name=='Gallery':
                for i in [26,48,70]:
                    vessel(i,46,.50,'jade' if i==48 else 'pine')
        timber(0,0,96,6)
        for x in range(0,96,6):
            box(x,0,6,6,'#1d2837')
            box(x+1,0,4,5,'#395262')
            box(x+1,0,1,4,'#7b92a0')
    part('Returns',96,64)
    # Recessed south threshold; indigo runner, brass fret inlay.
    box(7,6,82,58,ink)
    box(10,7,76,57,cobalt)
    for x in [12,80]:
        box(x,9,4,54,blue)
        box(x+1,9,1,54,ice)
    for x in [28,44,60]:
        line([(x,28),(x,17),(x+10,17),(x+10,27),(x+5,27),(x+5,22)],sun,2)
    for y in [44,51,58]:
        timber(8,y,80,7)
    part('Runner',64,64)
    box(6,0,52,59,ink)
    box(8,0,48,57,'#9d3d38')
    for x in [10,50]:
        box(x,0,4,55,oak)
        box(x+1,0,1,55,sun)
    line([(24,34),(32,28),(40,34),(32,40),(24,34)],'#ffda9b',2)
    box(30,32,4,4,sun)
    box(11,53,42,2,sun)
    for x in range(8,56,4):
        box(x,58,2,4,oak)
    part('Planter',64,96)
    box(1,68,62,27,ink)
    box(3,73,58,18,wine)
    for x in range(4,52,11):
        box(x,75,10,13,clay)
    timber(0,65,64,9)
    for x in [15,39,47]:
        foliage(x,63,rng.choice([11,12,13]))
    part('Terrace',64,64)
    box(0,13,64,40,dark)
    for x in range(0,64,8):
        box(x,15,7,33,'#3b4f5d')
        box(x,15,2,33,'#708993')
        oval(x+3,48,4,4,'#394c5c',ink)
        box(x+1,47,4,1,'#748c91')
    timber(0,10,64,7)
    timber(0,53,64,5)
    part('Shelf',64,96)
    timber(3,4,58,90)
    for row in range(3):
        y=31+row*29
        box(7,y-24,50,25,dark)
        for i in range(3):
            vessel(16+16*i,y,.43,'jade' if (row+i)%3==0 else 'pine','bowl' if i==1 else 'vase')
        timber(3,y,58,4,True)
    part('Lattice',64,96)
    box(0,0,64,96,ink)
    for i in range(3):
        for j in range(4):
            x=6+18*i
            y=1+j*24
            box(x,y,16,22,wine)
            box(x+2,y+2,12,18,clay)
            box(x+3,y+3,10,16,dark)
            line([(x+3,y+10),(x+8,y+4),(x+13,y+10),(x+8,y+17),(x+3,y+10)],oak)
    for x in [0,58]:
        timber(x,0,6,96)
    part('Cart',96,96)
    table(3,87,90)
    for x in [18,77]:
        oval(x,84,10,10,dark,ink)
        oval(x,84,7,7,clay,oak)
        oval(x,84,3,3,sun,ink)
    for x,y in [(6,29),(51,29),(37,6)]:
        timber(x,y,39,23,True)
        box(x+16,y+1,5,20,'#ffe2ac')
        box(x+4,y+10,7,6,ice)


def approach():
    part('Valley',960,224)
    for y,c in [(0,'#80abad'),(35,'#97c0bd'),(64,'#b8d3c7'),(84,'#e6d9b4'),(113,'#ffdc9d')]:
        box(0,y,960,224-y,c)
    oval(674,81,33,33,'#fff0c3')
    for x,y in [(56,63),(285,29),(405,80),(759,37),(849,86),(608,96)]:
        for _ in range(15):
            oval(x+rng.randint(-59,59),y+rng.randrange(19),rng.randrange(11,44),rng.randrange(1,6),'#f8e0b5')
    for i,c in enumerate(['#98afb0','#69979a','#427a7d','#2c5d64']):
        k=0
        for x in range(960):
            k=max(-7,min(7,k+rng.randint(-1,1)))
            y=int(75+i*28+14*sin(x/27+i*2)+24*sin(x/83+i)+28*x/960+k)
            if y < 224:
                box(x,y,1,224-y,c)
    for x in range(0,960,16):
        foliage(x,209,20)
    part('Stack',64,192)
    d.polygon([(12,191),(22,8),(42,8),(52,191)],clay,ink)
    for y in range(9,190,5):
        w=int(9+y/20)
        box(33-w,y,w*2-1,1,wine)
        box(33-w,y+1,5,4,oak)
        box(29+w,y+1,5,4,wine)
        for x in range(40-w+(y%2)*6,28+w,11):
            box(x,y+1,1,4,wine)
    for y in [5,14,46,80,114,148]:
        w=int(13+y/20)
        timber(32-w,y,2*w,4)
    part('Works',192,96)
    for i in [0,96]:
        d.polygon([(i,32),(i+88,2),(i+95,2),(i+95,45),(i,45)],wine,ink)
        for x in range(i+9,i+89,8):
            y=37-(x-i)//3
            box(x,y,7,39-y,aqua,ink)
        line([(i,32),(i+91,1),(i+95,1)],ink,3)
        line([(i,31),(i+91,0),(i+95,0)],'#729292')
        img.alpha_composite(parts['Industrial'],(i,32))
    part('Railing',96,32)
    for x in [5,85]:
        timber(x,8,7,24)
    for y in [2,11]:
        box(0,y,96,6,ink)
        box(0,y+1,96,4,'#69919e')
        box(0,y+1,96,1,ice)
        for x in [7,87]:
            box(x,y+2,4,2,sun)
    part('Asphalt',96,128)
    box(0,0,96,128,'#53515c')
    for _ in range(430):
        box(rng.randrange(96),rng.randrange(128),rng.randrange(1,4),1,rng.choice(['#444453','#656065']))
    for y in [0,114]:
        box(0,y,96,14,dark)
        for x in range(0,96,32):
            box(x,y,31,12,'#a58b74')
            box(x,y,31,3,'#dcc697')
    for y in [19,106]:
        box(0,y,96,2,white)
    box(13,62,42,3,sun)
    part('Verge',96,96)
    box(0,0,96,96,'#204247')
    for y in [34,61,89]:
        for x in [4,47,88]:
            foliage(x,y,26)
    part('Tree',128,160)
    line([(64,154),(66,92),(41,54)],ink,11)
    line([(61,154),(63,92),(38,54)],wine,4)
    line([(65,120),(98,90)],dark,6)
    for x,y,r in [(31,98,24),(90,86,29),(59,75,38),(34,69,19),(84,54,24),(69,40,18)]:
        foliage(x,y,r)


def detail():
    part('BlueLandscape',384,96)
    timber(0,0,384,96)
    box(8,8,368,80,cobalt,ink)
    box(11,11,362,74,'#edeee1',blue)
    # A painted porcelain panel behind the bent-pine cup.
    oval(251,31,11,11,'#d38757')
    for i,c in enumerate(['#acd6d4','#72acbf',blue]):
        k=0
        for x in range(12,372):
            k=max(-4,min(4,k+rng.randint(-1,1)))
            y=min(67,int(36+i*9+6*sin(x/10+i)+7*sin(x/37+i)+k))
            box(x,y,1,68-y,c)
    for j in range(45):
        box(rng.randint(16,341),rng.randint(68,81),rng.randint(2,23),1,rng.choice([aqua,ice,blue]))
    for j in range(5):
        x=308
        y=61-j*5
        box(x-9+j,y,19-j*2,5,'#edead3')
        line([(x-13+j,y-2),(x-7+j,y),(x+7-j,y),(x+13-j,y-2)],cobalt,2)
        for a in [-3,0,3]:
            box(x+a,y+1,1,3,cobalt)
    for x in [26,54,86,103,148,281,344]:
        pine(x,66+rng.randint(-3,5),cobalt)
    line([(107,78),(143,73),(166,70),(160,55),(171,42),(158,29),(138,23)],cobalt,5)
    line([(167,45),(188,35),(201,39)],cobalt,3)
    line([(162,54),(135,49),(126,44)],cobalt,3)
    for x,y in [(137,22),(155,28),(123,43),(181,37),(200,39),(128,73),(162,71)]:
        for i in range(20):
            a=x+rng.randint(-17,17)
            b=y+rng.randint(-3,3)
            oval(a,b,4,2,cobalt)
            box(a-3,b-2,4,1,blue)
    for x in range(63,350,52):
        box(x,11,1,73,'#444b7042')
    for x in [5,375]:
        for y in [6,87]:
            box(x,y,3,3,sun)
    part('Eaves',192,32)
    for x in range(0,192,8):
        box(x,4,8,21,ink)
        box(x+1,5,6,17,'#395469')
        box(x+1,5,2,15,'#7b93a7')
        oval(x+4,23,4,4,'#324363',ink)
        box(x+2,21,4,1,aqua)
    timber(0,0,192,6)
    part('Counter',192,96)
    for x in range(0,192,32):
        timber(x,60,32,33)
        box(x+3,68,26,21,wine,ink)
        box(x+5,70,22,17,clay)
        box(x+6,71,20,1,oak)
        oval(x+16,80,4,4,sun,wine)
    timber(0,45,192,20,True)
    timber(0,62,192,7)
    food(26,57,True)
    for x in range(58,103,10):
        y=49+x%3*5
        oval(x,y,6,3,'#c87e44',wine)
        oval(x-1,y-1,5,2,'#ebd8aa')
        box(x-3,y,5,1,'#80a660')
    for x in [126,140,154]:
        vessel(x,57,.31,'pine','bowl')
    food(176,58,True)
    part('KitchenBanner',192,64)
    for x in range(0,192,24):
        box(x,5,24,42,'#a33838',wine)
        box(x+1,7,3,38,'#d4593d')
        box(x+3,39,18,2,sun)
        box(x+5,36,14,1,sun)
        if x%48:
            line([(x+4,21),(x+12,30),(x+20,21)],sun,2)
            box(x+4,21,16,2,sun)
            for a in [7,12,17]:
                line([(x+a,19),(x+a+2,16),(x+a,13)],'#ffeac5',1)
        else:
            oval(x+12,20,8,8,sun)
            oval(x+12,22,6,4,'#8e2b38')
            oval(x+11,21,5,3,'#ffcc6a')
    timber(0,0,192,7)
    part('Basket',64,32)
    oval(32,25,27,6,'#2a1b3077')
    oval(32,18,24,11,clay,wine)
    for i in range(3):
        oval(32,16-i*3,24,9,oak,wine)
    oval(32,9,22,8,wine)
    for j in range(13):
        oval(rng.randint(17,48),rng.randint(6,11),5,2,rng.choice([sun,'#80a65b','#e99044']))
    part('DryBoard',64,32)
    timber(2,17,60,13)
    for a in [11,25,39,53]:
        vessel(a,22,.28,'raw','bowl')
    part('GoldenCracks',96,64)
    for i in range(16):
        x=rng.randint(7,87)
        y=rng.randint(6,56)
        box(x,y,3,1,'#ffe8bf4d')
        box(x+3,y-1,2,1,'#4333476a')
    part('PavingPine',96,96)
    oval(48,48,46,46,'#4f4247')
    oval(48,48,44,44,'#ae9877')
    oval(48,48,42,42,'#7c8e91')
    oval(48,48,40,40,'#b9ada2')
    for x in [34,49,65]:
        pine(x,58,'#505e6c')
    for i in range(22):
        x=rng.randint(19,67)
        y=rng.randint(30,67)
        box(x,y,rng.randint(3,11),1,'#eedeb455')
    for y in range(17,88,16):
        for x in range(3,93):
            if (x-48)**2+(y-48)**2<41**2:
                d.point((x,y),'#42353d62')


def save():
    sheet=Image.new('RGBA',(1024,1024))
    index={}
    x=y=row=0
    for key,cell in sorted(parts.items(), key=lambda p:-p[1].height):
        if x+cell.width>sheet.width:
            y+=row
            x=row=0
        w,h=cell.size
        assert y+h<=sheet.height and w%32==0 and h%32==0
        sheet.paste(cell,(x,y))
        index[key]=[x,y,w,h]
        row=max(row,h)
        x+=w
    sheet.crop((0,0,1024,y+row)).save(OUT/'porcelain_passage.png')
    (OUT/'porcelain_passage.json').write_text(json.dumps(index,indent=2)+'\n')


if __name__=='__main__':
    hero()
    benches()
    facade()
    approach()
    detail()
    save()
