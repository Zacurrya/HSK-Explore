"""Original pixel clusters for Hangzhou. No input bitmaps, resizing or antialiasing.
Run explicitly with --replace to redraw the atlas; otherwise creates missing outputs only.
"""
import json
import random
import sys
from pathlib import Path
from PIL import Image, ImageDraw

ROOT = Path(__file__).resolve().parents[1]
ART = ROOT / "assets/art/tilesets/hangzhou_courtyard"
COLS = 16
cells = {}
ink, dark, black = "#222631", "#343245", "#171d26"
walnut, cedar, ash, gold, sun = "#643838", "#99503b", "#bd7849", "#e6ae5b", "#f6d68a"
slate, mist, ivory = "#536172", "#8b9c9b", "#f3e1b5"
tea, leaf, lime = "#36604a", "#6a9242", "#b4bd57"
rng = random.Random(8103)

def canvas(name, w=1, h=1):
    global d, im
    im = Image.new("RGBA",(32*w,32*h))
    cells[name]=im
    d=ImageDraw.Draw(im)

def r(x,y,w,h,c):
    d.rectangle((x,y,x+w-1,y+h-1),c)

def l(x,y,u,v,c,th=1):
    d.line((x,y,u,v),c,th)

def oval(x,y,w,h,c):
    d.ellipse((x,y,x+w-1,y+h-1),c)

def stones(pal, height=8, width=16):
    r(0,0,32,32,pal[0])
    for y in range(0,32,height):
        for x in range(-width//2 if (y//height)%2 else 0,32,width):
            r(x,y,width-1,height-1,rng.choice(pal[2:]))
            r(x,y,width-1,1,pal[1])
            for _ in range(3):
                r(x+rng.randrange(width-5), y+rng.randrange(2,height-1),rng.randrange(1,5),1,rng.choice([pal[1],pal[2]]))

def bough(x,y,n,pal, blossoms=False):
    for j in range(n):
        u,v=x+rng.randrange(-6,7),y+rng.randrange(-4,5)
        shade=min(2,max(0,(y+5-v)//3))
        r(u,v,6,3,pal[shade])
        r(u+2,v-1,3,2,pal[shade+1])
        if blossoms and rng.randrange(7)==0:
            r(u,v,3,2,"#dd6951");r(u+1,v,1,1,ivory)

jade=["#183c39","#2a5943","#508044","#89a847"]
tips=["#34533a","#598440","#8da845","#cccd5e"]
for i in range(4):
    canvas(f"limestone{i}");stones(["#8d897b","#c8be9f","#b9ac94","#b7ae94","#b5a78d"],16,32)
    canvas(f"slate{i}");stones(["#596369","#91988c","#788686","#828e89","#7e8a89"])
    canvas(f"floor{i}");stones(["#6d4137","#be8152","#ad6a44","#a96442","#a86847"],8,32)
    canvas(f"cedar{i}");stones(["#573437","#996141","#88503b","#8a533b","#87513c"],8,32)
    canvas(f"grass{i}");r(0,0,32,32,"#507249")
    for _ in range(21):
        x,y=rng.randrange(31),rng.randrange(30)
        r(x,y,3,2,"#476b46");r(x+1,y-1,2,2,rng.choice(["#66874f","#5d7d46"]))
    canvas(f"tea{i}");r(0,0,32,32,"#3c5336")
    for y in (24,9):
        for x in range(0,36,6): bough(x,y,9,tips if y==9 else jade)
    canvas(f"crushed{i}");r(0,0,32,32,"#bda176")
    for _ in range(30):
        x,y=rng.randrange(32),rng.randrange(32)
        r(x,y,rng.randrange(1,5),1,rng.choice(["#dac296","#ac8f66","#c6b180"]))
    canvas(f"canal{i}");r(0,0,32,32,"#346f75")
    for _ in range(18):
        x,y=rng.randrange(30),rng.randrange(32)
        r(x,y,rng.randrange(2,13),rng.choice([1,1,2]),rng.choice(["#408088","#31656e","#37767b","#498c8b"]))
    canvas(f"road{i}");r(0,0,32,32,"#5b5660")
    for _ in range(18):
        r(rng.randrange(32),rng.randrange(32),rng.randrange(1,6),1,rng.choice(["#514e59","#635e62"]))
    canvas(f"forest{i}");r(0,0,32,32,"#1b3935")
    for y in range(26,-6,-7):
        for x in range(-1,35,6): bough(x,y,7,jade, i==2)
    canvas(f"stones{i}");stones(["#474f56","#7e8a82","#69736e","#606e6a","#64736e"])
    for x in range(0,32,6): bough(x,0,5,jade)
    canvas(f"fern{i}")
    oval(1,13,29,16,"#213d38")
    for y in (21,15,10):bough(12,y,26,jade if y>10 else tips,i==1)
    canvas(f"lily{i}")
    for _ in range(6):
        x,y=rng.randrange(22),rng.randrange(24)
        oval(x,y+2,10,6,"#265e5f");oval(x,y,10,5,"#527a49");r(x+1,y+1,6,1,"#92a85a")
    if i==0:
        oval(10,9,12,7,"#e77c79");oval(13,7,6,6,"#ffd8b3");r(14,10,4,2,sun)
    canvas(f"sandy{i}");r(0,0,32,32,"#93856e")
    for x in range(1,32,11):
        for y in range(0,32,6):
            r(x+rng.randrange(3),y,rng.randrange(2,9),3,rng.choice(["#756c62","#aa9f83","#ccc095"]))

for mask in range(1,16):
    canvas(f"trim{mask}")
    for k in range(4):
        if not mask&(1<<k): continue
        for j,c in enumerate([ink,slate,"#b5b39b",ivory,"#a79f87","#797976"]):
            if k%2: r(31-j if k==1 else j,0,1,32,c)
            else: r(0,31-j if k==2 else j,32,1,c)

for style in ["beam","glass","store","shelf","paper","slats","door","doorL","doorR","doorOpen"]:
    canvas(style,1,3)
    r(0,0,32,96,walnut)
    r(0,9,32,80,ink)
    if style in ("glass","paper","store"):
        r(2,15,28,65,"#d6b878" if style=="glass" else "#d2ccb3")
        if style=="glass":
            for i in range(3):
                l(5,45+i*4,27,20+i*4,"#e8cb86",3)
        for x in [0,5,15,25,30]:r(x,13,2,54,walnut)
        for y in [14,19,30,47,55,63]:r(0,y,32,2,walnut)
        for x in (9,21):r(x,20,2,11,walnut);r(x,49,2,7,walnut)
        r(0,64,32,4,cedar);r(0,64,32,1,gold)
        for x in (2,17):
            r(x,69,13,17,cedar);r(x+2,71,9,13,walnut)
    elif style=="shelf":
        for j,y in enumerate([22,40,58,76]):
            r(0,y,32,4,cedar);r(0,y,32,1,ash)
            for i in range(3):
                x=i*9+3
                r(x,y-11,7,11,["#326456",cedar,"#876545"][(i+j)%3])
                r(x,y-10,1,8,"#9eac85");r(x,y-11,7,2,gold);r(x+2,y-7,3,4,ivory)
        r(0,0,2,90,walnut)
    elif style=="slats":
        for x in range(0,32,4):r(x,11,2,75,cedar)
        for y in (28,70):r(0,y,32,3,walnut)
    elif style=="beam":
        r(0,14,32,75,"#dbcba9")
        for i in range(13):r(rng.randint(0,30),rng.randint(15,89),3,1,"#c8b99b")
    elif style=="doorOpen":
        r(0,0,32,90,black);r(0,60,32,22,"#42343b")
        r(0,73,32,18,walnut);r(0,80,32,3,ash)
    else:
        r(1,6,30,77,cedar)
        for y in [14,38,57]:
            r(3,y,26,18,walnut);r(5,y+1,22,15,"#864238");r(5,y+1,22,2,"#733636")
        x=24 if style=="doorL" else 7
        oval(x-4,42,8,8,ink);oval(x-3,42,6,6,gold);oval(x-2,43,4,4,walnut)
    for y,c in ((1,ink),(3,cedar),(5,ash),(7,walnut),(9,dark),(11,walnut),(86,ink),(88,ash),(90,walnut),(92,slate),(94,mist)):
        r(0,y,32,2,c)
    r(0,13,32,6,"#342a2d")

for end in ["left","mid","right"]:
    canvas("eave"+end,1,2)
    for x in range(32):
        xx=31-x if end=="right" else x
        h=0 if end=="mid" else int(13*((32-xx)/32)**2)
        y=17-h
        r(x,y,1,41,ink)
        r(x,y+2,1,2,mist);r(x,y+4,1,1,slate)
        r(x,y+7,1,27,["#283447","#4e6070","#6c8187","#516171","#404f60","#36475a","#303c50","#303c50"][x%8])
        r(x,y+29,1,1,"#43576a");r(x,y+32,1,1,slate)
        r(x,y+34,1,1,mist);r(x,y+37,1,2,walnut)
        if x%8==2:oval(x-2,y+33,5,4,ink);r(x-1,y+33,3,2,mist)
    r(0,58,32,3,walnut);r(0,58,32,1,ash)
    for x in (3,19):r(x,58,10,5,ink);r(x+2,59,6,3,ash)
canvas("pillar",1,3)
r(9,0,14,89,ink);r(11,0,10,88,walnut);r(11,0,6,88,cedar);r(12,0,2,88,ash)
for y in (4,78):
    r(8,y,16,5,ink);r(9,y+1,14,2,gold)
r(5,84,22,12,ink);r(7,85,18,8,slate);r(7,85,18,2,mist);r(10,89,12,2,mist)
canvas("lantern",1,2)
r(15,0,2,15,ink)
oval(5,11,22,26,ink);oval(6,12,20,23,"#b13c2c");oval(8,13,15,20,"#ec5733")
for x in (10,15,20): r(x,14,1,18,"#cf422b")
r(11,16,3,12,"#ff9050")
for y in (10,33):r(8,y,16,5,ink);r(9,y+1,14,2,gold)
r(14,38,4,5,cedar);r(13,42,6,10,"#c3402d");r(15,42,2,9,"#ef7346")
canvas("sill")
r(0,0,32,32,walnut)
for y,c in enumerate([ink,ash,cedar,"#6c3d30",ink,ink,cedar,ash,cedar,walnut,dark,ink,ink,cedar,ash,walnut]):
    r(0,y*2,32,2,c)
canvas("rail")
for y in (9,19):
    r(0,y,32,5,ink);r(0,y+1,32,2,"#aaab95")
for x in (0,16):
    r(x,7,7,23,slate);r(x,6,6,21,"#afac95");r(x,6,2,19,"#d7cfb0")
    r(x,5,8,4,"#d7cfb0");r(x,8,8,1,"#808880")
canvas("steps")
for i in range(4):
    r(0,i*8,32,8,slate);r(0,i*8,32,5,"#b8ac8e");r(0,i*8,32,1,ivory);r(0,i*8+5,32,1,"#91856f")
canvas("podium")
for x in range(0,32,8):
    r(x,0,8,32,walnut);r(x,0,7,32,cedar);r(x+1,0,1,32,ash)
canvas("screen",2,2)
for x in (0,31):
    r(x,1,32,58,ink);r(x+2,3,28,51,cedar);r(x+4,5,24,39,ivory)
    r(x+4,34,24,10,tea);r(x+4,38,24,6,leaf)
    for i in range(5):l(x+6+i*4,40,x+12+i*3,12+i*2,tea,2);l(x+9+i*4,29,x+6+i*4,25,leaf,2)
    for u in (1,24):r(x+u,57,6,6,ink)
canvas("railstop");r(10,2,12,30,ink);r(11,3,9,24,slate);r(12,5,3,23,mist)
r(8,3,16,6,"#c3b69b");r(9,3,14,2,ivory)
for name in ("teaboard","breakfast","tea_tray","keys","tins"):
    canvas(name,3,2)
    oval(0,23,96,41,"#442f31")
    for x in (4,80):r(x,27,11,32,ink);r(x+1,35,8,21,walnut);r(x+2,38,3,18,ash)
    r(1,15,94,34,ink);r(3,16,90,30,walnut)
    r(2,15,92,20,"#bf7d49");r(2,15,92,2,"#e3a85b");r(2,33,92,2,"#de9755")
    r(4,37,88,2,cedar)
    for x in (8,36,64):
        r(x,39,23,6,cedar);r(x,39,23,1,ash);r(x+9,41,5,2,gold)
    if name=="teaboard":
        for x in [6,50]:
            oval(x,11,39,20,walnut);oval(x,10,39,18,gold);oval(x+2,11,35,14,"#95543c")
            for i in range(60):
                r(x+rng.randrange(5,32),rng.randrange(14,23),rng.randrange(1,5),2,rng.choice(tips))
    elif name=="keys":
        for x in (8,24,40): r(x,10,12,16,walnut);r(x+1,8,10,16,ivory);r(x+3,11,5,2,cedar)
        oval(67,19,16,6,walnut);oval(69,11,12,10,gold);r(73,8,4,4,sun)
    elif name=="tins":
        for x in range(8,81,16):
            r(x,7,13,20,ink);r(x+1,7,11,18,tea);r(x+1,7,11,3,gold);r(x+4,13,5,9,ivory)
    else:
        r(24,16,48,14,walnut)
        oval(37,6,20,17,ink);oval(38,7,18,14,tea);oval(39,6,15,5,leaf);r(45,3,5,4,sun)
        l(39,17,31,10,tea,4);oval(54,8,10,12,tea);oval(56,10,6,7,walnut)
        for x in (12,66,76):
            oval(x-2,22,14,6,walnut);oval(x,16,10,10,"#c4c7b0");oval(x,15,10,5,ivory);oval(x+2,16,6,3,ash)
        if name=="breakfast":
            oval(24,9,45,20,cedar);oval(24,6,45,20,gold)
            for x in (31,42,53):oval(x,7,10,13,ivory)
canvas("chair")
r(4,6,24,25,ink);r(6,7,20,21,cedar);r(6,6,20,15,ash);r(8,8,16,11,"#d39960")
for x in [10,16,22]:r(x,7,1,13,"#b87945")
canvas("woven")
r(0,0,32,32,"#9a4739")
for x in range(-8,33,16):
    for y in range(0,33,16):
        d.polygon([(x,y-7),(x+7,y),(x,y+7),(x-7,y)],outline="#bf7747")
        r(x-1,y-1,3,3,"#cf8c4b")
canvas("pot",1,2)
oval(0,49,32,15,"#3e3732");r(7,39,18,19,ink);r(9,41,14,15,cedar);r(9,41,5,14,ash)
r(4,37,24,6,ink);r(6,38,20,3,gold)
for x in (0,5,19,28,30):l(15,38,x,18+x%3*4,tea,3)
for x,y in [(5,16),(21,19),(12,11),(13,26)]:bough(x-2,y,13,jade,True)
for i in range(3):
    canvas("willow"+str(i),3,4)
    oval(19,110,62,14,"#26443c")
    for x,y in ((14,44),(75,28),(55,40),(46,23)):
        l(45,116,48,67,ink,12);l(48,70,x,y,ink,8)
        l(43,113,46,66,"#75503b",6);l(46,70,x,y,"#75503b",4)
    for x in range(12,86,5):
        y=int(19+((x-48)/9)**2)
        for v in range(y,y+rng.randrange(33,76),3):
            r(x,v,2,4,tea);r(x+1,v,2,2,leaf);r(x+2,v,1,1,lime)
    for y,w in ((45,75),(36,82),(25,64),(15,45),(10,23)):
        for x in range(43-w//2,45+w//2,5):
            bough(x,y+rng.randrange(-4,7),10,jade if y>26 else tips)
canvas("skiff",4,2)
for y in (42,51,59):r(20,y,86,2,"#2a5563")
d.polygon([(2,25),(124,25),(112,43),(17,43)],ink)
d.polygon([(8,27),(120,27),(109,40),(20,40)],walnut)
r(18,31,93,2,ash);r(22,35,84,1,gold)
for x in (34,58,84):r(x,12,4,16,cedar)
d.polygon([(23,14),(34,3),(89,3),(99,14)],ink)
d.polygon([(27,12),(35,5),(87,5),(94,12)],"#7e6145")
r(22,13,79,3,gold);l(89,26,124,53,ash,3)
canvas("stripe");r(6,18,20,2,"#e0c891")
canvas("sky");r(0,0,32,32,"#c4d7c5")
canvas("shore");r(0,0,32,32,"#738663");r(0,20,32,12,"#c5af83");r(0,24,32,2,"#8e947b")
for i in range(3):
    canvas("ridge"+str(i),4,3)
    for y,c in [(48,"#88aba0"),(68,"#608c81"),(90,"#34635b")]:
        a,b=rng.randrange(21,59),rng.randrange(61,106)
        d.polygon([(0,y),(a//3,y-6),(a,y-rng.randrange(12,37)),(b,y-10),(118,y-4),(128,y),(128,96),(0,96)],c)
    for x in range(0,128,6):bough(x,90,7,jade)
canvas("roofline",4,2)
for x,y in [(2,25),(32,10),(60,19),(94,25)]:
    r(x,y+8,31,27,"#dbcfaf")
    d.polygon([(x-3,y+10),(x+3,y),(x+27,y),(x+35,y+10)],slate)
    r(x-3,y+10,38,3,ink)
    for u in (5,15,22):r(x+u,y+17,5,8,walnut)
for x in range(0,128,6):bough(x,55,10,jade)

# Brass floor inlays quietly distinguish midway return thresholds.
canvas("return")
for size,c in ((15,ink),(13,ash),(12,walnut),(10,"#544947")):
    d.polygon([(16-size,16),(16,16-size),(16+size,16),(16,16+size)],c)
# Plum blossom inlay; the live exit cue owns wayfinding.
for u,v in ((16,11),(11,15),(21,15),(13,20),(19,20)):
    oval(u-2,v-2,4,4,sun)
r(15,15,3,3,sun)
canvas("corner")
for i in range(3):
    oval(3+8*i,17,10,6,"#335144"); oval(3+8*i,16,9,5,"#799b47")
    r(4+8*i,16,5,1,"#bcc95b")
for x,y in [(10,14),(19,17)]:
    oval(x-3,y,8,5,"#e87551");r(x-2,y,5,2,"#ffb963")
canvas("tea_edge")
for j in range(3):
    for x in range(-1,34,6):
        bough(x,12-j*6,7,jade if j==0 else tips)
canvas("reed")
for x in [6,12,21,26]:
    l(x,24,x-2,7+x%5,tea,2);l(x,17,x+4,9,leaf,2)
    r(x-3,4+x%5,3,9,ash);r(x-3,4+x%5,2,3,sun)
for x in [0,8,24]:r(x,24+x%3,6,1,"#a6c2a0")
canvas("koi")
for x,y in [(4,14),(16,10)]:
    oval(x,y,12,7,"#2e666c");oval(x,y-1,11,5,"#d56343");oval(x+2,y-1,4,4,"#ffe7ba")
    d.polygon([(x+9,y+1),(x+14,y-2),(x+13,y+3)],"#f38b4d")
    r(x+1,y+1,1,1,ink)
    r(x-1,y+7,7,1,"#88b2a0")
canvas("runner")
r(0,0,32,32,"#994734")
for c,y in [(gold,2),(walnut,4),(ash,6),(gold,29),(walnut,27),(ash,25)]:
    r(0,y,32,1,c)
for x in [0,16,32]:
    d.polygon([(x-8,16),(x,8),(x+8,16),(x,24)],outline=ash)
    r(x-1,15,3,3,gold)
canvas("silk",2,3)
r(8,2,48,87,ink); r(10,4,44,82,tea); r(13,6,38,78,"#dabe81"); r(15,10,34,61,"#ecdaae")
for x in [0,2]:
    r(4,2+x,56,3,walnut if x==0 else cedar)
    r(4,85+x,56,3,walnut if x==0 else cedar)
oval(34,19,7,7,"#db6446")
for y,z,c in [(54,23,"#9aab8c"),(60,34,"#678473"),(67,22,"#44604f")]:
    d.polygon([(15,y),(z,y-17),(z+8,y-7),(45,y-14),(48,y)],c)
for y in (54,58,64):r(16,y,16,1,ivory)
r(18,12,2,9,walnut);r(18,23,2,4,walnut);r(18,29,3,3,"#b44535")
for variant in (0,1):
    canvas("basket"+str(variant),2,2)
    oval(6,43,52,18,"#443b2e"); oval(7,25,49,32,ink);oval(9,24,45,30,"#925834")
    for y in (31,35,40,45,49):
        r(12,y,39,2,"#c28745")
        for i in range(4):r(14+i*9,y,2,3,walnut)
    oval(5,17,54,22,walnut);oval(7,19,50,18,"#d89b4c");oval(10,20,44,13,"#5e402f")
    if variant:
        for x in [17,25,32,39]: bough(x,24,7,jade,True)
        for x in [23,29,36]: bough(x,18,7,tips)
    d.arc((12,3,50,42),180,350,ink,4)
    d.arc((13,4,49,42),180,350,gold,2)
canvas("drum")
for y in (16,23):
    oval(1,y,30,9,walnut)
r(1,7,29,19,walnut);r(5,7,4,19,cedar);r(13,7,9,19,"#783f31")
oval(1,4,29,9,gold);oval(3,5,25,6,ash);r(1,23,29,2,gold)
canvas("cypress",3,4)
oval(13,110,68,16,"#284637")
l(44,116,55,40,ink,12);l(43,116,54,40,walnut,7)
for x,y in [(31,79),(14,63),(60,73),(72,49),(33,38),(55,25)]:
    l(47,90,x,y,ink,7);l(46,91,x,y,walnut,4)
    for j in range(4):
        for i in range(-2,3):bough(max(6,min(83,x+i*6)),y-j*5,8,[jade,jade,jade,tips][j])
canvas("mound",3,2)
for i in range(3):
    x,y=i*26+17,48-i%2*12
    oval(x-16,y-12,36,25,ink);oval(x-15,y-11,34,22,slate);oval(x-13,y-10,29,14,"#758580")
    r(x-8,y-9,13,2,"#9ca78a");bough(x-2,y-11,11,jade,True)
for x in range(4,92,8): bough(x,54,8,jade,True)

def save():
    placement={}
    x=y=h=0
    for name,im in cells.items():
        w,t=im.width//32,im.height//32
        if x+w>COLS:
            x=0;y+=h;h=0
        placement[name]=[x,y,w,t]
        x+=w;h=max(h,t)
    out=Image.new("RGBA",(COLS*32,(y+h)*32))
    src=['[gd_resource type="TileSet" format=3]\n','[ext_resource type="Texture2D" path="res://assets/art/tilesets/hangzhou_courtyard.png" id="1"]\n','[sub_resource type="TileSetAtlasSource" id="Cells"]','texture = ExtResource("1")','texture_region_size = Vector2i(32, 32)']
    for key,(x,y,w,h) in placement.items():
        out.paste(cells[key],(32*x,32*y))
        if (w,h)!=(1,1):
            src.append(f"{x}:{y}/size_in_atlas = Vector2i({w}, {h})")
        src.append(f"{x}:{y}/0 = 0")
    src+=['\n[resource]','tile_size = Vector2i(32, 32)','sources/0 = SubResource("Cells")','']
    dest=ROOT/"assets/tilesets/hangzhou_courtyard.tres"
    if "--replace" not in sys.argv and any(p.exists() for p in [dest,ART.with_suffix(".png"),ART.with_suffix(".json")]):
        raise SystemExit("Pass --replace to redraw the authoring atlas")
    out.save(ART.with_suffix(".png"))
    ART.with_suffix(".json").write_text(json.dumps(placement,ensure_ascii=False,indent=1)+"\n")
    dest.write_text("\n".join(src))

if __name__=="__main__":
    save()
