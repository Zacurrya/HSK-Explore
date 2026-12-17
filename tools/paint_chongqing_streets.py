#!/usr/bin/env python3
"""Optional art source for the Chongqing street kit and distant skyline plates."""
from pathlib import Path
from random import Random
from PIL import Image, ImageDraw, ImageColor

ROOT = Path(__file__).resolve().parents[1]
ART = ROOT / "assets/art"
PROP = ART / "props/chongqing_streets"
SKY = ART / "backgrounds/chongqing"
ATLAS = ART / "tilesets/chongqing_streets.png"


def rgb(value):
    return ImageColor.getrgb("#" + value) if isinstance(value, str) else value


def shade(value, amount):
    return tuple(max(0,min(255,c+amount)) for c in rgb(value))


def blend(a,b,t):
    return tuple(round(n*(1-t)+p*t) for n,p in zip(rgb(a),rgb(b)))


def texture_sheet():
    def paint(row,col,rng):
        stone=("8f9690","a39a83","595f62","737e78","787582","424652","344e68","6e765f")[row]
        img=Image.new("RGB",(32,32),rgb(stone))
        p=ImageDraw.Draw(img)
        for i in range(104):
            x,y=rng.randrange(32),rng.randrange(32)
            a=rng.choice([-10,-6,-4,-2,2,4,9])
            w=rng.choice([0,0,1,2,3])
            if row==6:
                w += 1
            p.line((x,y,min(31,x+w),y),fill=shade(stone,a))
        if row in (0,1,4,7):
            if col!=0:
                for y in (0,16):
                    p.line((0,y,31,y),fill=shade(stone,-12))
                    p.line((0,y+1,31,y+1),fill=shade(stone,8))
                for x,y in (((col*8)%32,0),((col*8+16)%32,16)):
                    p.line((x,y+1,x,y+15),fill=shade(stone,-11))
                    p.line(((x+1)%32,y+1,(x+1)%32,y+15),fill=shade(stone,6))
            if row==7:
                for _ in range(17):
                    x,y=rng.randrange(32),rng.randrange(32)
                    p.line((x,y,min(31,x+3),y),fill=rgb(rng.choice(["625d4c","777a52","8c8a64"])))
        if row in (2,5):
            if col==4:
                p.rectangle((7,0,22,31),fill=shade(stone,-2))
                for y in (2,10,18,26):
                    p.rectangle((6,y,24,y+4),fill=rgb("ddd6ae" if row==2 else "bbb2a1"))
            if col==5:
                p.line((4,16,26,16),fill=rgb("d4cb9b" if row==2 else "a49b8d"),width=2)
        if row==3:
            if col<2:
                p.rectangle((0,2,31,4),fill=rgb("a6a991"))
                p.rectangle((0,5,31,6),fill=rgb("555c57"))
            elif col==2:
                p.rectangle((0,0,31,31),fill=rgb("6a7470"))
                p.rectangle((0,4,31,27),fill=rgb("444e4c"))
                for x in range(2,32,5):
                    p.rectangle((x,6,x+1,25),fill=rgb("8b9490"))
            elif col==3:
                for y in range(2,32,5):
                    for x in range(2,31,5):
                        p.rectangle((x,y,x+1,y+1),fill=rgb("c6a96a"))
            else:
                p.line((0,18,31,18),fill=rgb("4b5b59"),width=2)
        return img
    atlas=Image.new("RGB",(6*32,8*32))
    for row in range(8):
        for col in range(6):
            atlas.paste(paint(row,col,Random(row*113+col*73)),(col*32,row*32))
    atlas.save(ATLAS,optimize=True)


def mesh_materials():
    PROP.mkdir(parents=True,exist_ok=True)
    for i,kind in enumerate(("cliff","brick","tile","wood","plaster","steel","leaf")):
        r=Random(1093+i*19)
        tile=Image.new("RGB",(64,64),rgb("f4f2e9"))
        d=ImageDraw.Draw(tile)
        for n in range(580):
            x,y=r.randrange(64),r.randrange(64)
            w=r.choices((1,2,3,5,8),(12,8,4,3,1))[0]
            c=shade("f4f2eb",r.choice([-25,-20,-14,-10,-6,0,5]))
            if kind in ("wood","steel"):
                d.line((x,y,x,min(63,y+w*3)),fill=c)
            else:
                d.line((x,y,min(63,x+w),y),fill=c)
        if kind in ("brick","tile","cliff"):
            for y in range(0,64,8 if kind=="tile" else 10):
                c=shade("f4f2eb", -24 if kind!="cliff" else -35)
                start=r.randrange(8) if kind=="cliff" else 0
                d.line((start,y,63,y),fill=c)
                for j in range(r.randrange(5),64,r.choice((9,11,13))):
                    d.line((j,y,j,y+6),fill=shade("f4f2eb",-20))
        if kind=="leaf":
            for _ in range(42):
                x,y=r.randrange(64),r.randrange(64)
                d.line((x,y,x+1,y+1), fill=shade("f4f2eb",r.randrange(-40,-20)))
        tile.save(PROP/(kind+".png"), optimize=True)


def skyline(name,width,height,night,seed):
    # One coherent plate, not a spray of sprites. Graphic clusters in four
    # subdued depth bands; all actual walking structures are separate meshes.
    r=Random(seed)
    half=(width//2,height//2)
    im=Image.new("RGB",half)
    d=ImageDraw.Draw(im)
    top,mid,bottom=("303a63","676182","b58677") if night else ("8eadbb","bdd0cc","dfd2b0")
    for y in range(half[1]):
        t=min(1,y/122)
        v=blend(top,mid,t*2) if t<.5 else blend(mid,bottom,(t-.5)*2)
        d.line((0,y,half[0],y),fill=v)
    for j in range(31 if not night else 17):
        x=r.randrange(-12,half[0]); y=r.randrange(5,57)
        c=blend(mid,bottom,r.random()*.25)
        length=r.randrange(15,97)
        d.line((x,y,x+length,y),fill=c)
        d.line((x+length//4,y+1,x+length-3,y+1),fill=c)
    hill=[(-12,111)]
    x=0
    while x<half[0]+20:
        hill.append((x,r.randrange(81,109)))
        x+=r.randrange(9,31)
    hill.extend(((half[0]+6,250),(0,250)))
    d.polygon(hill,fill=rgb("495371" if night else "91a8a6"))
    for band,foot in enumerate((112,126,146)):
        x=-8
        k=(("4b5270","434960","333d54") if night else ("8ba3a4","7f9594","738587"))[band]
        while x<half[0]+4:
            w=r.randrange(8,34); h=r.randrange(15,52 if band<2 else 71)
            if r.random()<.14:
                h+=r.randrange(8,29)
            y=foot-h-r.randrange(1,10)
            d.polygon([(x,foot),(x,y+3),(x+2,y+3),(x+2,y),(x+w-4,y),(x+w-4,y+2),(x+w-1,y+2),(x+w-1,foot)],fill=rgb(k))
            d.rectangle((x+w-4,y+4,x+w-1,foot),fill=shade(k,-7))
            d.line((x+3,y+3,x+w-5,y+3),fill=shade(k,7))
            for xx in range(x+4,x+w-4,4):
                for yy in range(y+8,foot-4,5):
                    if r.random() < (0.28 if night else .22):
                        color=blend(k,"e2a466",r.uniform(.28,.55)) if night else shade(k,r.choice((-13,10,14)))
                        d.line((xx,yy,xx+1,yy),fill=color)
            x+=w+r.randrange(2,6)
    if night:
        d.rectangle((0,153,half[0],half[1]),fill=rgb("3e4e69"))
        for i in range(210):
            x=r.randrange(half[0]); y=r.randrange(151,half[1])
            a=r.choice(["435775","465879","52627e","5b657a","594e63"])
            d.line((x,y,min(half[0],x+r.randrange(3,20)),y),fill=rgb(a))
    else:
        d.rectangle((0,147,half[0],half[1]),fill=rgb("777f70"))
    SKY.mkdir(parents=True,exist_ok=True)
    im.resize((width,height),Image.Resampling.NEAREST).save(SKY/(name+".png"),optimize=True)


def shibati_terrain():
    # The hill is a single hand-shaped plate below editable rooms; masonry
    # boundaries and the actual treads remain the separately authored meshes.
    r=Random(97412)
    im=Image.new("RGBA",(576,320))
    d=ImageDraw.Draw(im)
    silhouettes=[
        ([(0,94),(26,88),(66,92),(112,77),(156,82),(197,75),(252,86),(304,82),
          (350,95),(407,91),(447,105),(489,99),(528,115),(576,115),(576,320),(0,320)],"76847b"),
        ([(0,116),(45,103),(75,106),(122,94),(174,93),(199,100),(245,95),(283,104),
          (326,100),(367,112),(432,117),(474,116),(504,129),(576,126),(576,320),(0,320)],"6f7b6b"),
        ([(0,150),(53,141),(90,150),(142,135),(169,150),(221,148),(247,161),(297,151),
          (335,166),(371,167),(439,184),(490,182),(529,193),(576,191),(576,320),(0,320)],"647165"),
        ([(0,198),(54,193),(99,210),(133,208),(183,218),(222,215),(257,233),(303,230),
          (341,245),(392,244),(424,262),(469,255),(512,270),(576,270),(576,320),(0,320)],"565f56"),
        ([(0,277),(75,262),(132,274),(196,275),(241,291),(285,287),(351,299),(410,294),
          (477,310),(524,301),(576,306),(576,320),(0,320)],"485950"),
    ]
    for poly,c in silhouettes:
        d.polygon(poly,fill=rgb(c)+(255,))
    # Short slanted rock strata and distinct, mostly small tree clusters.
    for i in range(3300):
        x=r.randrange(576); y=r.randrange(95,320)
        c=im.getpixel((x,y))
        if c[3] and r.random()<.75:
            m=r.choice([-22,-14,-11,-7,-5,5,7,8,11,17])
            w=r.choices((1,2,3,5,7),(10,7,5,2,1))[0]
            d.line((x,y,min(575,x+w),y-r.randrange(0,2)),fill=shade(c[:3],m)+(255,))
    for x,y,k in ((10,137,11),(57,149,8),(112,145,7),(164,148,9),(236,115,11),(271,112,13),
                  (315,130,16),(362,121,11),(407,140,12),(472,155,14),(523,163,14),(548,173,12),
                  (57,193,15),(103,224,13),(130,227,10),(187,226,9),(223,216,8),(248,211,7),
                  (78,278,14),(124,284,13),(152,285,11),(200,298,12),(246,293,16),(432,289,12)):
        d.line((x,y,x+2,y+k),fill=rgb("5d5143"),width=2)
        for j in range(16):
            px=x+r.randrange(-k,k)//2
            py=y+r.randrange(-k,k)//2
            wh=r.randrange(2,max(3,k//2+1))
            c=r.choice(["566956","5e7058","64765d","6f7d5f","788668","83906c","7e8560"])
            d.ellipse((px,py,px+wh,py+max(2,wh//2+1)),fill=rgb(c))
    im.resize((1152,640),Image.Resampling.NEAREST).save(SKY/"shibati_terrain.png",optimize=True)


if __name__=="__main__":
    texture_sheet()
    mesh_materials()
    skyline("upper_town",1152,480,False,301)
    skyline("shibati_ridge",1152,640,False,188)
    shibati_terrain()
    skyline("cangbai_dusk",1024,480,True,84)
    skyline("jiabin_dusk",1152,512,True,409)
