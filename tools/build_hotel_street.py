#!/usr/bin/env python3
"""Offline pixel-art recipe for the Huangpu night walk. No runtime drawing.

Usage: python3 tools/build_hotel_street.py [--write-scene]
The normal pass refreshes only raster assets, preserving all scene edits.
"""
from argparse import ArgumentParser
from base64 import b64encode
from math import cos, pi, sin
from pathlib import Path
from random import Random
from struct import pack

from PIL import Image, ImageDraw


ROOT = Path(__file__).resolve().parents[1]
ART = ROOT / "assets/art"
PARTS = ROOT / "scenes/chapter_02_shanghai/parts"
DARK, INK, SLATE, RAIN = "10182c", "171d35", "33405c", "7f98ab"
BRASS, GOLD, LEMON = "936043", "f4af59", "fff4ac"
SEA, ICE = "258486", "a8efdc"
TREES = [(80,264),(208,232),(432,232),(560,264),
         (800,235),(960,235),(1120,235),(1440,235),(1600,235),(1760,235)]
# sprite name, left edge, actual native size, signage, colour of reflected light.
STREET = [
    ("CourtyardGate", 0, 128, "", "ea8272"),
    ("RiverHotel", 128, 384, "RIVER HOTEL", "ffc47d"),
    ("SideStreet", 512, 128, "", "77b8f5"),
    ("NoodleShop", 640, 160, "面馆", "fd8656"),
    ("FlowerShop", 800, 160, "花店", "f4c5a6"),
    ("LaneGate", 960, 160, "咖啡", "ffd295"),
    ("BookShop", 1120, 160, "书店", "db9777"),
    ("TeaShop", 1280, 160, "茶馆", "5fe4bc"),
    ("Bakery", 1440, 160, "面包", "ff9d54"),
    ("SevenEleven", 1600, 160, "7-ELEVEN", "86fff1"),
    ("Pharmacy", 1760, 160, "药店", "91c9ff"),
]


def rgba(code, a=255):
    return (*bytes.fromhex(code), a)


class Canvas:
    """Integer-only painter: extents include both ends of the line."""
    def __init__(self, w, h, seed=0):
        self.image = Image.new("RGBA", (w, h))
        self.d = ImageDraw.Draw(self.image)
        self.random = Random(seed)

    def box(self, x, y, x1, y1, color, border=None):
        self.d.rectangle((x,y,x1,y1), rgba(color) if isinstance(color,str) else color,
                         rgba(border) if border else None)

    def rule(self, x, y, x1, y1, c):
        self.d.line((x,y,x1,y1), rgba(c) if isinstance(c,str) else c)

    def oval(self, x, y, rx, ry, c, edge=None):
        self.d.ellipse((x-rx,y-ry,x+rx,y+ry), rgba(c) if isinstance(c,str) else c,
                       rgba(edge) if edge else None)

    def poly(self, xy, c, edge=None):
        self.d.polygon(xy, rgba(c), rgba(edge) if edge else None)

    def bands(self, x, y, right, colors):
        for i, c in enumerate(colors):
            self.rule(x,y+i,right,y+i,c)

    def glow(self, x, y, rx, ry, color, power):
        """Small stepped pools of light; never soften an edge by resampling."""
        cast = Canvas(2*rx+1,2*ry+1)
        for band in range(7,0,-1):
            cast.oval(rx,ry,rx*band//7,ry*band//7,rgba(color,power*(8-band)**2//49))
        self.image.alpha_composite(cast.image,(x-rx,y-ry))

    def save(self, path):
        self.image.save(ART / path, optimize=True)


def brickwork(s, x, y, r, b, shades):
    s.box(x,y,r,b,shades[0])
    for row, j in enumerate(range(y,b,5)):
        for i in range(x-(row%2)*6,r,12):
            s.box(max(x,i),j,min(i+10,r),min(j+3,b),s.random.choice(shades[1:]))
            if s.random.random()<.18:
                s.rule(max(x,i),j,min(r,i+5),j,s.random.choice([shades[-1], shades[0]]))


def foliage(s, x, y, w, h, bloom=False):
    s.oval(x,y,w,h,"152737",INK)
    for i in range(w*3):
        u,v=s.random.randint(-w,w),s.random.randint(-h,1)
        s.oval(x+u,y+v,2,2,s.random.choice(["214042","346054","28605d","193346"]))
        s.rule(x+u,y+v-2,x+u+1,y+v-2,s.random.choice(["608766","4c7771","4d9571"]))
        if bloom and i%6==0:
            s.oval(x+u,y+v,1,1,s.random.choice(["e79575","c75a6c","fcc96d"]))


def pane(s, x, y, w, h, lit=True, round_top=False):
    amber = ("81403b","ba6145","e58547","f1ad56","f7c774","ffd996")
    blue = ("203149","20364e","2c4361","35516b","395e74","446d84")
    colors = amber if lit else blue
    s.box(x-2,y,x+w+1,y+h,INK)
    if round_top:
        s.oval(x+w//2,y,w//2+3,13,"9a8375",DARK)
        s.oval(x+w//2,y,w//2,10,colors[4],DARK)
        s.box(x-2,y,x+w+1,y+2,DARK)
        for side in [-1,0,1]:
            s.rule(x+w//2,y,x+w//2+side*(w//2-2),y-9+abs(side)*3,INK)
    for j in range(h):
        s.rule(x,y+j,x+w-1,y+j,colors[min(j*6//h,5)])
    s.poly([(x,y),(x+w//4,y),(x+2,y+h//2),(x+5,y+h-1),(x,y+h-1)],colors[0])
    s.poly([(x+w-1,y),(x+w*3//4,y),(x+w-3,y+h//2),(x+w-6,y+h-1),(x+w-1,y+h-1)],colors[0])
    for u in (x+1,x+w//2-1,x+w-3):
        s.box(u,y,u+1,y+h-1,DARK)
    s.rule(x,y+8,x+w-1,y+8,DARK)
    s.bands(x-4,y+h,x+w+3,["a79d90","695f65","332c44",INK])


def fan(s, x, y, radius):
    for i in range(9):
        angle=pi*i/8
        u,v=x+round(cos(angle)*radius),y-round(sin(angle)*radius)
        s.rule(x,y,u,v,GOLD)
        s.rule(x+1,y,u+1,v,BRASS)
        s.box(u-1,v-1,u+1,v+1,GOLD)
    s.oval(x,y,radius//3,radius//3,"fac361","b77247")
    s.oval(x,y,radius//4,radius//4,LEMON)


def steps(s, x, y, width):
    for n in range(3):
        s.bands(x-n*3,y+3*n,x+width+n*3,["a29b8d","595868","282b41"])


def beam(s, left, top, right, height, pal):
    for u in range(left,right+1):
        idx = min(len(pal)-1,(u-left)*len(pal)//(right+1-left))
        s.rule(u,top,u,top+height-1,pal[idx])


def lantern(s, x, y, red=False):
    s.rule(x,y-16,x,y+11,DARK)
    s.oval(x,y,7,10,"9a3441" if red else "ce7433",DARK)
    s.oval(x,y,5,9,"f4553a" if red else GOLD)
    s.oval(x,y,2,8,"ffa750" if red else LEMON)
    for b in (-9,9):
        s.box(x-4,y+b-1,x+4,y+b+1,INK)
        s.rule(x-3,y+b,x+3,y+b,BRASS)
    s.rule(x,y+10,x,y+15,"e35a46")
    s.glow(x,y,21,25,"ff7733" if red else "ffd776",90)


def hotel():
    s=Canvas(384,192,71)
    # Art Deco limestone, brass fins, two-storey glass bays and a lit fanlight.
    brickwork(s,0,0,383,190,["25293b","504558","514757","594f5b"])
    for a,b in [(0,121),(262,383)]:
        for x in range(a+14,b-20,36):
            pane(s,x,10,28,53,(x//36)%3!=1,True)
            pane(s,x,102,28,66,True)
            s.rule(x+6,120,x+6,165,"feca71")
            s.rule(x+19,121,x+19,166,"fbd877")
            s.box(x-1,151,x+26,166,"573d44",DARK)
            for j in range(5):
                s.box(x+5*j,148-j%2*2,x+5*j+3,150,"98614a")
            foliage(s,x+14,157,9,8)
            s.box(x+9,159,x+18,170,"214054",DARK)
            s.rule(x+10,161,x+17,161,"6bafbb")
        for y in [68,82,173]:
            s.bands(a,y,b,["877880","4d4559",DARK,INK,"564858"])
        s.box(a,90,b,96,"172236",DARK)
        s.rule(a,91,b,91,"b6905e")
    brass=("302139","784d45","c07e45",GOLD,LEMON,"dd944f","9c5a42","573441",INK)
    for x in [8,117,266,375]:
        beam(s,x-9,0,x+8,181,brass)
        s.box(x-7,2,x+6,62,"604852","362a3e")
        for k in [-4,0,4]:
            s.rule(x+k,3,x+k,60,"8d6c5a")
        for level in [65,76,165,177]:
            s.bands(x-11,level,x+10,[GOLD,BRASS,"7a5150",DARK])
        lantern(s,x,121)
    s.box(127,0,256,177,"162237",DARK)
    for x in [128,140,152,227,239,251]:
        beam(s,x,0,x+6,78,brass)
    s.box(161,0,224,77,"33263b","c1824f")
    fan(s,192,63,28)
    s.glow(192,61,54,61,"ffb946",144)
    # Porch: dark stone returns, brass door frames, checker floor through the glass.
    s.box(130,93,253,187,"2b2337",DARK)
    for x in [139,244]:
        beam(s,x-7,105,x+7,78,brass)
        lantern(s,x,139)
    for x in [152,194]:
        s.box(x,109,x+37,185,"f3a651","5f3442")
        s.box(x+3,116,x+34,178,"9a5040",GOLD)
        s.box(x+5,118,x+32,176,"402337",DARK)
        s.box(x+7,125,x+30,165,"cb753e")
        s.box(x+10,128,x+27,161,"603043")
        for j in range(4):
            for k in range(5):
                s.box(x+7+5*k,163+3*j,x+11+5*k,165+3*j,"e0ae69" if (j+k)%2 else "975948")
        for i in range(4):
            u=x+12+i*4
            s.rule(u,123,u,130+3*(i in [1,2]),LEMON)
        s.rule(x+8,154,x+29,132,"edaa62")
        s.rule(x+8,158,x+29,136,"d89654")
        s.glow(x+17,131,26,26,"ffb835",70)
    for x in [184,200]:
        beam(s,x-1,143,x+2,16,brass[2:7])
    steps(s,150,183,84)
    s.poly([(88,81),(295,81),(270,113),(113,113)],"79423c",DARK)
    for j in range(2):
        for i in range(9):
            x=102+5*j+i*(20-j)
            s.box(x,96+j*8,x+16,100+j*8,"ffc360",BRASS)
            s.rule(x+2,97+j*8,x+13,97+j*8,LEMON)
    s.bands(84,71,299,[DARK,"8c5241",GOLD,LEMON,"cb7c43"])
    s.box(84,76,299,94,"41283b",DARK)
    for x in [89,99,109,119,129,253,263,273,283,293]:
        beam(s,x-3,78,x+2,15,brass)
    s.bands(84,94,299,[GOLD,"a56441",DARK])
    for x in (129,192,254):
        s.glow(x,104,50,22,"ffb645",92)
    return s


def upper(s, index):
    brick=[("34273a","593844","704048","633c46"),("21273e","39435d","424e65","36445e"),
           ("292437","4c3746","593b4a","513b4c"),("262739","3d404f","4d5062","42455a")][index%4]
    peak=[15,0,12,0,10,0,0,0][index]
    brickwork(s,0,peak,159,106,brick)
    if peak:
        s.box(124,1,137,29,brick[-1],INK)
        s.bands(121,0,140,["887378","513849",DARK])
        s.poly([(1,peak+18),(80,0),(159,peak+18)],brick[2],DARK)
        for h,c in enumerate(["9a8d86","534f60","32344e",DARK]):
            for x in [0,159]:
                s.rule(x,peak+16+h,80,h,c)
        s.oval(80,17,7,7,"6d5a60",INK)
        s.oval(80,17,5,5,"23283a")
        for y in (15,18):
            s.rule(76,y,84,y,"9f8d84")
    else:
        s.bands(0,6,159,["867b7e","4a455d","20273c",INK,"544d58"])
    w = 30 if index%2 else 26
    for i,x in enumerate([30,80,130]):
        pane(s,x-w//2,41 if peak else 26,w,34 if peak else 48,
             (i+index)%3==0 or (index in (0,6) and i==1),index in (1,3,5))
    for x in [3,154]:
        s.box(x,peak+13,x+3,182,"465068",DARK)
        s.rule(x+1,peak+14,x+1,181,"7f7c81")
        for y in range(43,122,43):
            s.box(x-1,y,x+4,y+2,INK)
    if index%3!=2:
        # Iron balcony with a curved rail and small window boxes.
        s.box(13,77,146,82,"2a2b41",DARK)
        for x in range(16,144,6):
            s.rule(x,62,x,76,DARK)
            s.oval(x+3,70,2,4,"343548",INK)
        s.bands(11,60,148,["837e87","23283b",DARK])
        s.bands(11,81,148,["7b7580","535069",DARK])
        for x in ([25,132] if index%2 else [81]):
            foliage(s,x,71,12,5,True)
            s.box(x-11,72,x+11,76,"955143",INK)
    s.bands(0,88,159,["676577","343651",INK,DARK])


def display(s,x,i):
    """Recessed shop window; differentiated goods are visible behind the glass."""
    warm = i in (0,2,3,5)
    s.box(x,118,x+44,181,"282039",DARK)
    s.box(x+2,120,x+42,176,"864443" if warm else "235666")
    s.box(x+3,121,x+41,136,"b36b4b" if warm else "48737a")
    if i==1:
        for shelf in [140,160]:
            for u in [x+11,x+31]:
                s.box(u-5,shelf+5,u+4,shelf+14,"c77856",DARK)
                foliage(s,u,shelf+2,8,8,True)
    elif i in (0,2,4):
        for u in (x+12,x+32):
            s.rule(u,119,u,130,DARK)
            s.oval(u,131,5,4,LEMON)
            s.poly([(u-8,132),(u-3,126),(u+3,126),(u+8,132)],"61404a")
            s.glow(u,135,16,16,LEMON,127)
        s.box(x+3,155,x+41,176,"45273a",DARK)
        s.bands(x+2,154,x+42,[GOLD,BRASS,DARK])
        for u in [x+11,x+31]:
            if i==4:
                s.oval(u,150,5,4,"86d2b4",DARK)
                s.rule(u-4,148,u-7,146,"b4edbf")
                s.rule(u-3,147,u+3,147,"a2cbae")
            else:
                s.oval(u,150,8,5,"e8b674",DARK)
                s.box(u-8,145,u+8,149,"703540")
                s.rule(u-8,149,u+8,149,LEMON)
                s.rule(u,146,u+3,140,"ffe9a5")
            s.box(u-5,162,u+5,166,"b06144",INK)
            for t in (-4,4):
                s.rule(u+t,166,u+t,175,INK)
    else:
        for shelf in range(131,173,13):
            for u in range(x+4,x+40,9 if i==5 else 5):
                if i==5:
                    s.oval(u+4,shelf-5,5,4,"da803f","75403c")
                    s.rule(u+4,shelf-8,u+2,shelf-5,"ffdc81")
                else:
                    col=s.random.choice(["e6805b","eda95c","86b591","f2dcaa","78abc3","8b4b51"])
                    h=s.random.randrange(5,11)
                    s.box(u,shelf-h,u+3,shelf-1,col)
                    s.rule(u,shelf-h+1,u+2,shelf-h+1,"ffeeaf")
                    s.rule(u+3,shelf-h,u+3,shelf-1,"402b41")
            s.bands(x+2,shelf,x+42,["eec27c" if warm else "a7d6c6",INK,DARK])
    for off in [0,1,8]:
        s.rule(x+3,155+off,x+24,134+off,"d48c64" if warm else "5f99a4")
    s.box(x+21,119,x+23,176,INK)
    s.bands(x+1,119,x+43,[LEMON if warm else ICE,"e07d52" if warm else "67989a",DARK])


def frontage(index):
    s=Canvas(160,192,index+1701)
    upper(s,index)
    shade,accent=[("6d2234","de4d45"),("235457","5aa477"),("3f2a40","bb7247"),
                  ("433151","a87881"),("104a50","439789"),("76313b","e9844f"),
                  ("116757","c5efdb"),("1c4963","65b7bc")][index]
    s.box(0,96,159,191,"22233a",DARK)
    for x in (9,106):
        display(s,x,index)
    s.bands(0,182,159,["6b5a66","403347",INK])
    s.box(57,116,102,187,"704047" if index!=6 else "9dc3c3",DARK)
    for x in [60,81]:
        s.box(x,120,x+18,182,"362b3d" if index!=6 else "315460",DARK)
        s.box(x+2,122,x+16,171,("703e3b" if index%2 else "894845") if index!=6 else "a4e3d3")
        for k in range(3):
            s.rule(x+3,138+k*13,x+15,138+k*13,shade)
        s.rule(x+3,157,x+15,139,"d08754" if index!=6 else "e6ffe1")
        if index in (0,3,4):
            s.box(x+2,121,x+16,132,INK)
            s.rule(x+9,123,x+9,130,accent)
    for x in [73,84]:
        s.box(x,150,x+2,158,GOLD)
    steps(s,57,184,46)
    s.box(0,91,159,115,shade,DARK)
    if index==6:
        for k,c in enumerate(["d7ece1","129464","f0813b","d93834","fffad3"]):
            s.box(0,91+5*k,159,95+5*k,c)
        s.box(41,94,118,112,"15443d",DARK)
        s.bands(1,116,158,["b6fff4","509e91",INK])
        s.glow(80,119,75,29,"86fff5",115)
    elif index==2:
        # Recessed shikumen coffee gate; stone returns flow under the canopy.
        for col,x in enumerate([38,107]):
            s.box(x,102,x+14,186,"84747a",DARK)
            s.rule(x+3,107,x+3,182,"b9977c")
            for y in range(105,185,14):
                s.bands(x,y,x+14,["a18d82","494052"])
        for r,c in [(41,DARK),(40,"8e7880"),(37,"b79880"),(35,INK),(34,"7e6465"),(28,DARK)]:
            s.oval(80,110,r,r,c)
        s.box(54,110,105,122,DARK)
        for a in range(15,180,15):
            s.rule(80+int(29*cos(pi*a/180)),110-int(29*sin(pi*a/180)),
                   80+int(40*cos(pi*a/180)),110-int(40*sin(pi*a/180)),"51475b")
        s.box(72,68,88,83,"afa18d",DARK)
        s.box(62,90,98,110,shade,BRASS)
        # Gilded saucer and a curl of steam in the lower stone medallion.
        for u in (75,79,83):
            s.rule(u-1,114,u+1,116,BRASS)
            s.rule(u+1,116,u,118,GOLD)
        s.oval(87,122,3,2,BRASS)
        s.oval(87,122,2,1,DARK)
        s.poly([(72,119),(86,119),(84,125),(82,126),(76,126),(74,125)],GOLD,BRASS)
        s.rule(73,119,85,119,LEMON)
        s.rule(71,127,87,127,GOLD)
    else:
        s.bands(0,91,159,["b09681",shade,DARK])
        for x in range(4,156,10):
            s.box(x,111,x+8,118,accent if x%20==4 else shade)
            s.oval(x+4,118,4,3,accent if x%20==4 else shade)
        s.bands(2,110,157,[INK,accent])
        s.box(54,93,106,110,shade)
        s.rule(8,103,49,103,accent)
        s.rule(111,103,151,103,accent)
    if index in (0,2,4,5):
        for x in (39,121) if index!=2 else (35,125):
            lantern(s,x,133,index in (0,4))
    if index==7:
        for x in [42,118]:
            s.box(x-2,96,x+2,108,ICE)
            s.box(x-6,100,x+6,104,ICE)
    if index==1:
        for x in [31,128]:
            s.box(x-12,174,x+12,188,"7f493e",INK)
            foliage(s,x,171,17,10,True)
    for x in [23,137]:
        s.glow(x,131,31,36,"ffc25a" if index in (0,2,3,5) else "b6fde6",54)
    return s


def city(s):
    s.box(0,0,127,191,"182a48")
    for j in range(3):
        for x in range(-8,128,23):
            y=s.random.randrange(8,43)+j*31
            s.box(x,y,x+21,190,["283c5c","1f304a","182539"][j],DARK)
            s.rule(x+14,y,x+14,y-8,"364563")
            s.rule(x+14,y-8,x+14,y-7,"c24f48")
            for u in range(x+3,x+20,5):
                for v in range(y+3,y+41,6):
                    s.box(u,v,u+2,v+2,s.random.choice(["536882","af927c",SLATE,INK,INK]))
    for j in [38,41]:
        for x in range(127):
            y=j+round(8*sin(x*pi/128))
            s.rule(x,y,x+1,y,DARK)


def side_street(court=False):
    s=Canvas(128,192,int(court)+91)
    city(s)
    s.poly([(53,113),(74,113),(127,192),(0,192)],"283754")
    for i in range(93):
        y=s.random.randrange(117,192)
        x=64+s.random.randint(-1,1)*(y-110)//3+s.random.randint(-6,6)
        s.rule(x,y,x+s.random.randrange(2,12),y,s.random.choice(["424d68",SLATE,"6a7184","b77758"]))
    for side in [-1,1]:
        for step in range(6):
            x=64+side*(14+step*8)
            y=115+step*12
            s.box(x-6,99-step*9,x+6,y,SLATE,DARK)
            s.box(x-5,104-step*7,x+4,109-step*7,"92735f")
            s.rule(x+6*side,y-5,x+6*side,y-38,DARK)
            s.oval(x+6*side,y-38,2,2,GOLD)
            s.glow(x+6*side,y-38,10,10,GOLD,125)
        s.rule(64+side*13,114,64+side*64,192,"7387a2")
    if court:
        for x in [0,93]:
            brickwork(s,x,54,x+34,191,["291f34","553442","67404a"])
            s.box(x+10,81,x+23,187,"685c63",INK)
            s.rule(x+13,81,x+13,185,"a08a76")
            s.bands(x+6,184,x+29,["9d7a62","423c4f",DARK])
        for c in range(3):
            s.box(10+c*12,58-c*10,117-c*12,86-c*10,"624052",DARK)
            s.bands(7+c*12,56-c*10,120-c*12,["9a8f88","5a5366",DARK])
        s.bands(0,73,127,["908983","59516a",INK,DARK])
        for x in [28,100]:
            lantern(s,x,98,True)
        s.box(32,149,95,189,"213047",DARK)
        for x in range(33,96,5):
            s.rule(x,145,x,188,"51445c")
    return s


def shop_region(i):
    _,left,width,_,_ = STREET[i]
    if i<3:
        return left,0,width,192
    return (i-3)%4*160,192+(i-3)//4*192,width,192


def facades():
    sheet = Canvas(640,576)
    for i in range(len(STREET)):
        front = (side_street(True) if i==0 else hotel() if i==1 else
                 side_street() if i==2 else frontage(i-3))
        x,y,w,h = shop_region(i)
        assert front.image.size==(w,h)
        sheet.image.paste(front.image,(x,y))
    sheet.save("props/hotel_street_fronts.png")


def paving():
    """Native 32px cells, including four variations each to break repetition."""
    sheet = Canvas(640,32)
    for i in range(20):
        s = Canvas(32,32,41+i)
        family,v = divmod(i,4)
        if family<=1:
            s.box(0,0,31,31,"233049")
            for row in range(0,32,8):
                for x in range(-8 if row%16 else 0,32,16):
                    s.box(x,row,x+14,row+6,s.random.choice(["354264","303f5d","314261","2e3d59"]))
                    s.rule(x,row,x+14,row,"41516e")
                    if s.random.choice([True,False]):
                        s.rule(x,row+1,x+6,row+1,"465878")
            if family==1:
                s.bands(0,21,31,["202c44","867050","5f5650","88734e","53504d","877249","504c49","86714b","423e45","262b40"])
                s.rule(31,22,31,29,"433f4b")
        elif family==2:
            s.box(0,0,31,31,"144453")
            s.rule(0,28,31,28,"548388")
            s.bands(0,29,31,["789994","284954","18364b"])
        elif family==3:
            s.box(0,0,31,31,"202b43")
            s.bands(0,0,31,["192638","60718b","475c72","475d78","25314c","233449","161f37","151d31"])
            s.rule(31,1,31,5,"1d3047")
            s.rule(0,10,31,10,"8e979d")
            if v==3:
                s.box(6,13,25,20,"384964",INK)
                for x in range(8,25,3):
                    s.rule(x,14,x-2,19,DARK)
        else:
            s.box(0,0,31,31,"202b43")
        for _ in range(16):
            x,y = s.random.randint(0,31),s.random.randint(0,31)
            if family==3 and y<=20 or family==1 and 21<=y<=29:
                continue
            c = s.random.choice((["134050","275461"] if family==2 else
                                 ["1d2640","28354e"] if family>=3 else ["324261","47587a"]))
            s.rule(x,y,x+s.random.choice([1,2,5,8]),y,c)
        sheet.image.paste(s.image,(32*i,0))
    sheet.save("tilesets/hotel_street_paving.png")


def bicycle(s,x,y):
    paint = "a3c7bd"
    for dx in (-10,10):
        s.d.ellipse((x+dx-6,y-4,x+dx+6,y+4),outline=rgba(paint))
    for a,b,c,d in [(-10,0,-5,-7),(-5,-7,0,0),(0,0,-10,0),(0,0,6,-6),
                    (6,-6,10,0),(-5,-6,6,-6),(-8,-8,-3,-8),(5,-9,9,-9),(5,-9,6,-6)]:
        s.rule(x+a,y+b,x+c,y+d,paint)
    for j in (20,26):
        s.rule(x+j,y-4,x+j+4,y-1,paint)
        s.rule(x+j+4,y-1,x+j,y+2,paint)


def light_trail(s,x,y,width,length,colour,opacity):
    s.glow(x,y+length//4,width,length//2,colour,opacity//2)
    water = Canvas(width*2+1,length)
    for _ in range(length*2):
        i = s.random.randint(0,length-1)
        dx = s.random.randint(-width,width)
        size = s.random.randint(2,11)
        a = (width-abs(dx))*(length-i)*opacity//(width*length)
        water.rule(width+dx-size//2,i,width+dx+size//2,i,rgba(colour,a))
    s.image.alpha_composite(water.image,(x-width,y))


def wet_markings():
    # A transparent wet layer: keep asphalt and paving repaintable underneath.
    s = Canvas(1920,256,219)
    s.box(0,64,1919,79,"31415e")
    for x in range(0,1920,16):
        s.bands(x,64,x+15,["42516f","2d3853","354469","354469","354469","354469","354469","24314a"])
        s.rule(x,65,x,70,"24314a")
        s.rule(x+8,72,x+8,79,"24314a")
    s.bands(0,80,1919,["647b96","3e5266","162940","193244"])
    s.box(0,84,1919,95,"144453")
    s.rule(0,88,1919,88,"81a5a4")
    # Shared frontage lane across one side-road mouth. Keep walking and riding
    # surfaces continuous, and keep paint clear of the western tree grate.
    s.poly([(512,0),(639,0),(631,15),(631,136),(559,136),(559,15)],"283754")
    s.rule(512,0,559,15,"7387a2")
    s.rule(639,0,631,15,"7387a2")
    for x in (559,631):
        s.rule(x,15,x,76,"788799")
    for y in range(12,75,11):
        s.box(580,y,625,y+5,"8795a0")
        s.rule(580,y+5,625,y+5,"687890")
    for y in (82,124):
        for x in range(559,629,12):
            s.box(x,y,x+7,y+2,"95b6b6")
    for x in range(0,1920,48):
        s.box(x,195,x+25,196,"a5835c")
        s.rule(x,199,x+25,199,"7c694b")
    for x in [140,335,680,903,1090,1300,1505,1820]:
        bicycle(s,x,111)
    for x in (440,510,1620):
        for side in (-1,1):
            s.rule(x+side*34,97,x+side*34,116,"7fa4a4")
            for y in (97,116):
                s.rule(x+side*34,y,x+side*25,y,"7fa4a4")
    for i,(name,left,width,_,light) in enumerate(STREET):
        x = left+width//2
        for shift in ([-100,-30,30,100] if i==1 else [-47,47]):
            light_trail(s,x+shift,0,33,98,light,143)
        light_trail(s,x,0,32,68,light,110)
        light_trail(s,x,136,66,120,light,95)
    for _ in range(1050):
        x,y = s.random.randrange(1920),s.random.randrange(256)
        s.rule(x,y,x+s.random.randint(1,13),y,rgba("c8dcf8",s.random.randint(16,66)))
    for _ in range(120):
        x,y = s.random.randrange(1920),s.random.randrange(256)
        s.d.ellipse((x-4,y-1,x+4,y+1),outline=rgba("a9d5ff",43))
    for x,base in TREES:
        y = base-192
        s.box(x-17,y-7,x+17,y+8,"202b43","626e81")
        for k in range(-15,16,3):
            s.rule(x+k,y-6,x+k,y+7,"415269")
        s.oval(x,y,10,5,DARK)
    # Segmented low dividers on the kerb, broken at the side street.
    for x in range(14,1911,48):
        if 534<=x<633:
            continue
        s.bands(x,126,x+36,["5c7189","354764","445675","1b2843","10182c"])
        for dx in [1,31]:
            s.box(x+dx,126,x+dx+3,128,"daa972")
    s.save("tilesets/hotel_street_details.png")


def lamps():
    s = Canvas(256,96,37)
    # Mirror with Sprite2D.flip_h for opposing traffic.
    for x,c in [(68,"fff8b7"),(188,"ff5246")]:
        s.glow(x,39,32,23,c,147)
        light_trail(s,x,53,24,37,c,210)
    for j in range(14):
        r = 67-j*4
        s.rule(r,49-j//5,r,49+j,rgba("fffbcc",67-4*j))
        s.rule(r-1,49-j//5,r-1,49+j,rgba("fffbcc",58-4*j))
        s.rule(r-2,49-j//5,r-2,49+j,rgba("fffbcc",55-4*j))
        s.rule(r-3,49-j//5,r-3,49+j,rgba("fffbcc",53-4*j))
    s.save("props/hotel_street_lamps.png")



def paving_cells():
    rows = [0,0,4,0,8,12,16,16,16]
    tiles = [pack("<hhhhhh",x,y,0,palette+(x*7+y*3)%4,0,0)
             for y,palette in enumerate(rows,5) for x in range(60)]
    return b64encode(b"\0\0"+b"".join(tiles)).decode()


def stage():
    ext = ['[gd_scene format=3]', '',
           '[ext_resource type="Script" path="res://scripts/chapter_02_shanghai/hotel_street_stage.gd" id="Stage"]',
           '[ext_resource type="Font" path="res://assets/art/ui/fonts/noto_sc.otf" id="Font"]',
           '[ext_resource type="TileSet" path="res://assets/tilesets/hotel_street.tres" id="Paving"]']
    for name,path in [("WetMarks","tilesets/hotel_street_details"),("Shops","props/hotel_street_fronts"),
                      ("PaintedFoliage","props/street_trees"),("Lamps","props/hotel_street_lamps"),
                      ("Cab","props/bund_city/red_cab"),("Sedan","props/bund_city/pearl_car")]:
        ext.append(f'[ext_resource type="Texture2D" path="res://assets/art/{path}.png" id="{name}"]')
    ext += ['', '[sub_resource type="World2D" id="TreeViewCanvas"]','resource_local_to_scene = true','',
            '[sub_resource type="RectangleShape2D" id="TrunkFoot"]','size = Vector2(22, 18)','']
    node = [
        '[node name="StreetDistrict" type="Node2D"]','texture_filter = 1','script = ExtResource("Stage")','',
        '[node name="BlueHour" type="ColorRect" parent="."]','offset_right = 1920.0',
        'offset_bottom = 448.0','mouse_filter = 2','color = Color(0.09, 0.13, 0.24, 1)','',
        '[node name="Paving" type="TileMapLayer" parent="."]','tile_set = ExtResource("Paving")',
        f'tile_map_data = PackedByteArray("{paving_cells()}")','',
        '[node name="WetMarkings" type="Sprite2D" parent="."]',
        'centered = false','texture = ExtResource("WetMarks")','position = Vector2(0, 192)','',
        '[node name="Architecture" type="Node2D" parent="."]','']
    for i,(name,left,w,sign,_) in enumerate(STREET):
        x,y,_,_ = shop_region(i)
        node += [f'[node name="{name}" type="Sprite2D" parent="Architecture"]',
                 f'position = Vector2({left}, 0)','texture = ExtResource("Shops")','centered = false',
                 'region_enabled = true',f'region_rect = Rect2({x}, {y}, {w}, 192)',
                 'region_filter_clip_enabled = true','']
        if sign:
            top = 76 if i==1 else 94 if i==9 else 91 if i==5 else 93
            node += [f'[node name="Plaque" type="Label" parent="Architecture/{name}"]',
                     f'offset_left = {w//2-60}.0', f'offset_right = {w//2+60}.0',
                     f'offset_top = {top}.0',f'offset_bottom = {top+18}.0',
                     'mouse_filter = 2', 'theme_override_fonts/font = ExtResource("Font")',
                     'theme_override_font_sizes/font_size = 12',
                     'theme_override_colors/font_color = Color(1, 0.94, 0.76, 1)',
                     'theme_override_colors/font_shadow_color = Color(0.09, 0.11, 0.20, 1)',
                     'theme_override_constants/shadow_offset_y = 1',
                     'theme_override_constants/shadow_offset_x = 1',
                     f'text = "{sign}"', 'horizontal_alignment = 1','vertical_alignment = 1','']
    node += ['[node name="Road" type="Node2D" parent="."]','']
    for kind,speed,y,xs in [("Cab",-101,382,[415,1245,1830]),("Sedan",120,440,[150,895,1580])]:
        for i,x in enumerate(xs):
            node += [f'[node name="{kind}{i}" type="Sprite2D" parent="Road"]',
                     f'position = Vector2({x}, {y})',f'texture = ExtResource("{kind}")',
                     'self_modulate = Color(0.65, 0.66, 0.84, 1)','offset = Vector2(0, -27)',
                     f'metadata/speed = {speed}','',
                     f'[node name="Lights" type="Sprite2D" parent="Road/{kind}{i}"]',
                     'texture = ExtResource("Lamps")','position = Vector2(0, -6)',
                     'flip_h = '+str(speed>0).lower(),'']
    node += ['[node name="Front" type="SubViewport" parent="."]','handle_input_locally = false',
             'world_2d = SubResource("TreeViewCanvas")','disable_3d = true','size = Vector2i(640, 360)',
             'transparent_bg = true','render_target_update_mode = 0','',
             '[node name="PaintedTrees" type="Node2D" parent="Front"]','',
             '[node name="PaintedTrees" type="Node2D" parent="."]','',
             '[node name="Footprints" type="Node2D" parent="."]','']
    for i,(x,y) in enumerate(TREES):
        source = i if i<4 else (i-4)%3
        node += [f'[node name="PlaneTree{i}" type="Sprite2D" parent="PaintedTrees"]','texture_filter = 1',
                 f'position = Vector2({x}, {y})','scale = Vector2(0.5, 0.5)','texture = ExtResource("PaintedFoliage")',
                 'centered = false','offset = Vector2(-128, -310)','region_enabled = true',
                 f'region_rect = Rect2({source*256}, 0, 256, 320)','region_filter_clip_enabled = true','']
    for i,(x,y) in enumerate(TREES):
        node += [f'[node name="Trunk{i}" type="StaticBody2D" parent="Footprints"]',
                 f'position = Vector2({x}, {y})','collision_layer = 0','collision_mask = 0','',
                 f'[node name="Shape" type="CollisionShape2D" parent="Footprints/Trunk{i}"]',
                 'shape = SubResource("TrunkFoot")','']
    (PARTS/"hotel_street_district.tscn").write_text("\n".join(ext+node))


if __name__=="__main__":
    parser = ArgumentParser(description=__doc__)
    parser.add_argument("--write-scene",action="store_true",help="Rebuild the saved example placements too.")
    args = parser.parse_args()
    facades()
    paving()
    wet_markings()
    lamps()
    if args.write_scene:
        stage()
