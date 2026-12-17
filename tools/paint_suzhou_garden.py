"""Paint the editable Zhuozheng Yuan kit on a native 32px grid.

Run explicitly: python3 tools/paint_suzhou_garden.py --out <staging directory>
The staged art/resources are safe to inspect before copying into assets/.
No existing layout is touched. Pillow is a build-time dependency only.
"""
from math import cos, sin, pi, hypot
from pathlib import Path
from random import Random
import argparse
import json

from PIL import Image, ImageDraw

arg = argparse.ArgumentParser(description=__doc__)
arg.add_argument("--out", type=Path, required=True)
out = arg.parse_args().out
art = out / "art/tilesets"
res = out / "tilesets"
for directory in (art, res):
    directory.mkdir(parents=True, exist_ok=True)

rng = Random(8718)
r, pick = rng.randint, rng.choice
ink = "#202839"
slate = "#182236 #263547 #394b5d #53697a #748b93 #a6b4af #d0d2bd".split()
pale = "#424853 #61676b #818782 #a6a794 #bbb9a6 #d6cfb8 #eee3c6 #fff2cc".split()
leaves = "#132f38 #17413f #205744 #2c6d50 #438455 #609954 #88b05a #afc65e #ddd879".split()
wood = "#281d2b #442736 #603138 #803f37 #a5593a #c67c45 #eba65d #ffdb86".split()
pool = "#123947 #194858 #1a585f #23696b #297874 #368a7d #4d9c89 #81b99a #bcdbb0".split()
rose = "#7a4555 #b34f62 #dd6472 #f78b87 #ffc39e #fff1c7".split()
haze = "#547a78 #689080 #84ab8b #9abd91 #bfd29a".split()
cut = (0,0,0,0)
shade = (17,36,46,77)
pieces = {}


def begin(name, w=1, h=1):
    global im, d, W, H
    W, H = 32*w, 32*h
    assert name not in pieces
    im = pieces[name] = Image.new("RGBA", (W,H))
    d = ImageDraw.Draw(im)


def line(x,y,u,v,c,w=1):
    d.line((x,y,u,v),c,w)


def rect(x,y,u,v,c):
    d.rectangle((x,y,u,v),c)


def oval(x,y,a,b,c):
    d.ellipse((x-a,y-b,x+a,y+b),c)


def bar(x,y,w,c):
    line(x,y,x+w-1,y,c)


def stipple(n, colors, length=3):
    for _ in range(n):
        x,y = r(0,W-1), r(0,H-1)
        bar(x,y,r(1,length),pick(colors))


def cut_stone(x,y,u,v,k=3):
    rect(x,y,u,v,pale[1])
    rect(x+1,y+1,u,v,pale[k])
    bar(x+1,y+1,u-x,pale[k+1])
    line(x+1,y+1,x+1,v,pale[k+1])


# Structural cells 0–31. All materials run seamlessly off-grid; the four
# horizontal stones pair with end caps to form a raised bridge or platform.
for i in range(4):
    begin("flag"+str(i))
    rect(0,0,31,31,"#bdb9a8")
    stipple(20, ["#c6c1ae","#aaa797","#d4cbb2"])
    for y,x in [(0,4),(16,20)]:
        bar(0,y,32,"#96968d")
        bar(0,y+1,32,"#d9d1b9")
        line(x,y,x,y+15,"#94948b")
        line(x+1,y+1,x+1,y+14,"#d1c9b0")
        bar(x+2,y+15,r(2,8),"#aba99b")
for name,base,colors in (
    ("gravel","#d2c8ab",["#adab94","#efe1c2","#c0b89e"]),
    ("clay","#b29775",["#a18869","#c2ac88","#c6ae80"]),
    ("moss",leaves[3],leaves[2:6]),
    ("lawn",leaves[4],leaves[3:7]),
):
    begin(name)
    rect(0,0,31,31,base)
    stipple(116,colors)
for i in range(4):
    begin("water"+str(i))
    rect(0,0,31,31,pool[3])
    stipple(17,[pool[2],pool[4]],10)
    for _ in range(r(0,2)):
        x,y = r(2,23),r(1,30)
        bar(x,y,r(3,7),pool[5])
        bar(x-2,y+1,2,pool[5])
for name,k in (("wood",3),("gallery",2)):
    begin(name)
    for y in range(0,32,8):
        rect(0,y,31,y+7,wood[k])
        bar(0,y,32,wood[1])
        bar(0,y+1,32,wood[k+1])
        for _ in range(8):
            bar(r(-5,26),y+r(2,7),r(2,9),pick(wood[k-1:k+2]))
for name,k in (("brick",2),("brick_shadow",1)):
    begin(name)
    for y in range(0,32,8):
        for x in range(0 if y%16 else -8,32,16):
            cut_stone(x,y,x+15,y+7,k)

for edge in ["left","run","right"]:
    begin("step_"+edge)
    for y in range(0,32,8):
        cut_stone(0 if edge=="left" else -1,y,31,y+5,4)
        rect(0,y+6,31,y+7,pale[1])
    if edge!="run":
        x = 0 if edge=="left" else 24
        cut_stone(x,0,x+7,31,3)
for k in range(2):
    begin("coping"+str(k))
    cut_stone(0,0,31,18,3)
    cut_stone(0,0,31,6,4)
    rect(0,19,31,24,pool[1])
    for _ in range(10):
        bar(r(-2,30),r(12,18),r(2,6),pick([pale[2],leaves[3]]))
for edge in ["left","run","right","return"]:
    begin("rail_"+edge)
    x0 = 5 if edge=="left" else 0
    x1 = 27 if edge=="right" else 31
    if edge=="return":
        cut_stone(12,-1,18,31,4)
    else:
        for y in (10,24):
            cut_stone(x0-1,y,x1,y+4,4)
        for x in (7,23):
            cut_stone(x,15,x+3,23,3)
    if edge!="run":
        x = {"left":6,"right":25,"return":15}[edge]
        cut_stone(x-4,6,x+4,31)
        cut_stone(x-5,5,x+5,9,4)
        oval(x,3,3,3,pale[1])
        oval(x-1,2,2,2,pale[5])
for edge in ["west","run","east"]:
    begin("landing_"+edge)
    if edge!="run":
        x = 0 if edge=="west" else 26
        cut_stone(x,0,x+5,31,4)
    else:
        for x in range(0,32,8):
            cut_stone(x,-1,x+7,31,4)
begin("pebbles")
rect(0,0,31,31,pale[2])
for y in range(0,32,4):
    for x in range((y//4)%2*2,32,4):
        oval(x,y,1,1,pick(pale[3:6]))
for name,k in [("sky","#c4dacc"),("mist","#adcfbd")]:
    begin(name)
    rect(0,0,31,31,k)
begin("hedge")
rect(0,0,31,31,leaves[1])
stipple(117,leaves[2:5],4)

# Transitions use the four corners as bits, clockwise NW NE SE SW.
# Interpolate a level set so an edge always crosses a cell at its midpoint.
assert len(pieces)==32
for name,fill in [("bank","water0"),("turf","lawn"),("pea","gravel")]:
    assert len(pieces)%16 == 0
    for mask in range(16):
        begin(name+str(mask))
        values = [1 if mask & (1<<k) else -1 for k in range(4)]
        if not mask:  # a separate detail stamp in the otherwise empty slot
            for x in [4,12,17,23]:
                y = r(15,23)
                bar(x,y,r(4,6),pool[6] if name=="bank" else pale[5])
            continue
        a,b,c,e = values
        for y in range(32):
            for x in range(32):
                dist = ((a*(31-x)+b*x)*(31-y)+(e*(31-x)+c*x)*y)/62
                if mask in (5,10):
                    dist -= 2*sin(pi*x/31)*sin(pi*y/31)
                color = pieces[fill].getpixel((x,y))
                if name=="bank":
                    if dist < -5:
                        continue
                    if dist < -3: color = pale[5]
                    elif dist < -2: color = pale[3]
                    elif dist < 0: color = pale[2]
                    elif dist < 1: color = pale[1]
                    elif dist < 3: color = pool[1]
                    elif dist < 4: color = pool[2]
                    if -4 <= dist <= 0 and (x+2*y)%17==0:
                        color = pale[2]
                elif name=="turf":
                    if dist < r(-2,0):
                        continue
                    if dist < 2: color = pick(leaves[2:4])
                    elif dist < 4: color = pick(leaves[4:7])
                else:
                    if dist < -3:
                        continue
                    if dist < -2: color = pale[1]
                    elif dist < 0: color = pale[4]
                    elif dist < 1: color = pale[5]
                d.point((x,y),color)


def tiles(x,y,u,h):
    # Dark convex tiles and the lighter exposed drip ends.
    rect(x,y,u,y+h,slate[1])
    for col in range(x,u+1,4):
        line(col,y,col,y+h-1,slate[3])
        line(col+1,y,col+1,y+h-1,slate[2])
        bar(col,y+h,3,slate[4])
        bar(col+1,y+h+1,2,slate[1])
    bar(x,y,u-x+1,slate[4])
    bar(x,y-1,u-x+1,ink)


for name,offset in [("wall",0),("wall_left",4),("wall_right",0),("wall_base",0)]:
    begin(name)
    rect(offset,0,27 if name=="wall_right" else 31,31,pale[6])
    for _ in range(21):
        bar(r(5,21),r(0,31),r(2,6),pick(["#e1d9bc","#f6eacb"]))
    if "base" in name:
        cut_stone(-1,17,31,20,4)
        for x in (0,16):
            cut_stone(x,21,x+15,31,2)
    if name in ("wall_left","wall_right"):
        x = 0 if offset else 26
        cut_stone(x,-1,x+5,31)
for edge in ["left","run","right","turn"]:
    begin("cap_"+edge)
    rect(0,16,31,31,pale[6])
    rect(0,16,31,21,pale[4])
    tiles(0,3,31,12)
    if edge!="run":
        x = 29 if edge=="right" else 1
        cut_stone(x-1,1,x+1,16,2)
        if edge=="turn": tiles(0,15,12,15)
for edge in ["left","run","right","turn"]:
    begin("eave_"+edge)
    rect(0,20,31,31,wood[1])
    tiles(0,2,31,20)
    bar(0,26,32,wood[5])
    for x in range(0,32,8):
        rect(x,28,x+4,30,wood[3])
    if edge!="run":
        x = 29 if edge=="right" else 1
        line(x,1,x,24,slate[4],3)
        if edge=="turn": tiles(0,18,12,12)
for name in ["post","post_foot","post_cap","lintel"]:
    begin(name)
    if name=="lintel":
        rect(0,0,31,9,wood[2])
        bar(0,0,32,wood[5])
        for x in range(0,32,8):
            rect(x,2,x+5,6,wood[4])
        continue
    rect(11,0,20,31,wood[0])
    rect(12,0,18,31,wood[3])
    line(14,0,14,31,wood[5])
    if name=="post_foot":
        cut_stone(8,20,23,30,2)
        cut_stone(7,27,24,31)
    if name=="post_cap":
        for i in range(3):
            rect(1+i*4,i*5,30-i*4,i*5+4,wood[2])
            bar(1+i*4,i*5+3,30-i*8,wood[5])

assert len(pieces)==96

# Larger landmarks remain whole tiles. Reflections are independent decals,
# not embedded in the repeating water. A clear opening can frame any vista.
def crown(x,y,width,height,k=1,palette=leaves):
    """Mass, scalloped canopy, broken light across its upper-left shoulder."""
    oval(x,y,width-4,height-4,palette[k])
    for _ in range(width):
        t = r(0,628)*.01
        u,v = x+round((width-6)*cos(t)),y+round((height-4)*sin(t))
        oval(u,v,r(3,6),r(2,5),palette[k])
    for j in range(3):
        top = y+(1-j)*height//3
        kw = width-2-j*2
        for _ in range(max(5,width//2)):
            a = r(-kw,kw)
            b = top-r(0,max(1,height//3))+int((a/width)**2*height*.48)
            if b>y+height-4: continue
            u,v = x+a-2,b
            tone = k+j+1 if a*2 < width else k+j
            oval(u,v,r(3,7),r(1,4),palette[tone])
            for _ in range(4):
                bar(u+r(-6,4),v+r(-4,0),r(1,4),palette[tone+1])
    if palette is leaves:
        for _ in range(width//2):
            a = r(-width+3,width//2)
            b = y-height+int((a/width)**2*height*.7)+r(1,5)
            bar(x+a,b,r(1,4),leaves[k+5])


def limb(nodes,size):
    for j,k in enumerate((0,2,4)):
        d.line([(x-j,y-j) for x,y in nodes],wood[k],max(1,size-4*j))


begin("distant_grove",6,3)
for x in range(0,198,30):
    crown(x,r(26,50),r(21,32),r(16,25),0,haze+["#c8d497"])
rect(0,56,191,95,haze[0])
for x in range(0,200,24):
    crown(x,r(64,82),23,17,0,haze+[pale[6]])
begin("pine",6,6)
limb([(92,186),(77,133),(102,100),(90,88),(88,43)],15)
limb([(92,117),(65,95),(38,92),(27,72)],9)
limb([(98,105),(136,83),(150,55)],8)
for x,y,w,h in [(111,54,47,20),(62,52,41,20),(86,33,41,21),(146,74,38,21),
                (33,82,29,19),(52,72,29,16),(102,81,27,16),(66,123,39,17)]:
    crown(x,y,w,h,r(0,2))
begin("willow",6,6)
limb([(93,188),(85,157),(93,111),(83,64)],16)
for x in [22,49,70,108,143,167]:
    limb([(91,r(85,121)),((x+88)//2,78),(x,49)],7)
for _ in range(112):
    x = r(9,181)
    y = r(46,71)
    for v in range(y,r(92,170),2):
        u = x+int(sin(y+v*.08)*3)
        line(u,v,u,v+2,leaves[2])
        bar(u+(v%4-2),v-1,r(1,3),pick(leaves[4:8]))
for x,y,w,h,k in [(83,39,53,26,2),(39,53,33,24,1),(139,54,40,23,1),(80,62,40,23,2)]:
    crown(x,y,w,h,k)
begin("bamboo",3,4)
for x in range(16,87,14):
    y,u = r(8,30),x+r(-9,8)
    line(x,125,u,y,leaves[1],4)
    line(x-1,125,u-1,y,leaves[5])
    for j in range(112,y,-18):
        a = int(u+(x-u)*(j-y)/(125-y))
        bar(a-2,j,5,leaves[7])
        b = a + r(-18,18)
        line(a,j,b,j-11,leaves[2])
        for index in range(6):
            w = b+r(-12,12)
            v = j+r(-20,1)
            d.polygon([(b,j-11),(w,v),((b+w)//2-2,(v+j-11)//2-2)],pick(leaves[2:7]))
begin("wisteria",7,4)
limb([(0,104),(30,49),(77,51),(116,34),(149,47),(192,44),(216,32)],8)
for x in range(13,218,29):
    crown(x,r(25,41),22,15,r(0,2))
purple = "#4f385a #654882 #8163a5 #a180ba #bfa0d4 #dec0e2 #f4d7e4".split()
for x in range(9,216,6):
    start = r(37,54)
    h = r(17,53)+int(9*sin(x*.11))
    if x%5:
        line(x,40,x+1,start+h,leaves[4])
        for j in range(h,0,-3):
            width = 1+int(4*(h-j)/h)
            u,v = x+r(-2,2),start+j
            oval(u,v,width,2,purple[r(0,2)])
            oval(u-1,v-1,width-1,1,purple[r(3,5)])
            bar(u-2,v-2,2,purple[6])
for x in range(15,198,34):
    crown(x,33,18,12,r(1,2))


def blossom(x,y):
    for dy,c in [(2,rose[0]),(0,rose[2])]:
        d.polygon([(x-9,y-2+dy),(x-4,y-2+dy),(x-4,y-6+dy),(x-2,y-5+dy),
                   (x,y-10+dy),(x+3,y-5+dy),(x+5,y-6+dy),(x+5,y-1+dy),(x+10,y-3+dy),
                   (x+5,y+2+dy),(x,y+3+dy),(x-6,y+1+dy)],c)
    for i in (-5,0,4):
        d.polygon([(x+i,y-5),(x+i+3,y),(x,y+2),(x+i-3,y-1)],rose[4])
    bar(x-2,y,5,wood[7])
    line(x,y-8,x-1,y-5,rose[5])


for i in range(3):
    begin("lotus"+str(i),3,2)
    for x in [17,48,80]:
        for j in range(3):
            w = r(9,15)
            y = r(36,54)
            u = x+r(-6,6)
            oval(u,y+3,w,5,pool[1])
            oval(u,y,w,6,leaves[2])
            oval(u,y-1,w-1,5,leaves[4])
            d.arc((u-w+1,y-6,u+w-1,y+3),190,348,leaves[6])
            line(u,y,u-5,y-4,leaves[6])
            line(u,y,u+5,y-4,leaves[5])
            bar(u-6,y+9,8,pool[5])
    for j in range(i+1):
        x,y = 25+j*23+r(-4,3),r(14,31)
        line(x+3,48,x,y,leaves[2],2)
        line(x+4,45,x+1,y,leaves[6])
        blossom(x,y)
for i in [0,1]:
    begin("koi"+str(i))
    y = 17
    d.arc((1,9,30,21),230,318,pool[6])
    d.arc((2,16,28,24),30,130,pool[5])
    d.polygon([(20,17),(28,13),(27,16),(24,17),(28,20),(27,22)],wood[6])
    oval(13,y+1,10,4,pool[1])
    oval(13,y,10,3,rose[4] if i else wood[6])
    oval(10,y,5,4,rose[5])
    oval(7,y-2,3,2,rose[2])
    oval(16,y,3,2,"#e6673e")
    line(6,y,6,y-1,ink)
    bar(3,y-6,7,pool[7])
for i in range(3):
    begin("bush"+str(i),3,2)
    oval(47,53,46,7,shade)
    for x,y,w,h in [(40,31,29,18),(67,41,22,13),(24,43,19,13),(50,47,23,11)]:
        crown(x,y,w,h,r(1,2))
    if i:
        for _ in range(29):
            x,y=r(14,76),r(31,46)
            oval(x,y+1,2,1,leaves[1])
            oval(x,y,2,1,rose[2] if i==1 else wood[6])
            bar(x-1,y-1,2,rose[5])
begin("taihu",4,4)
oval(64,120,60,8,shade)
for x,y,w,h in [(45,64,27,52),(79,87,23,32),(30,93,17,19),(75,35,16,19),(68,58,17,13),
                (29,28,21,14),(97,78,17,28),(21,109,17,10),(106,109,16,11)]:
    contour = [(int(x+(w+r(-5,5))*cos(j*pi/7)),int(y+(h+r(-5,5))*sin(j*pi/7))) for j in range(14)]
    d.polygon(contour,pale[2],ink)
    for j,(a,b) in enumerate(contour):
        u,v=contour[(j+1)%14]
        d.polygon([(a,b),(u,v),((u+x)//2,(b+y)//2)],pick(pale[3:6] if j in range(6,13) else pale[1:3]))
    for _ in range(21):
        bar(x+r(-w//2,w//2),y+r(-h//2,h//2),r(1,3),pick(pale[1:5]))
for x,y,w,h in [(43,46,7,12),(57,70,5,6),(37,87,9,6),(77,39,5,7),(83,92,7,10),
                (17,30,4,5),(97,72,6,8)]:
    oval(x,y,w+2,h+2,pale[5])
    oval(x-1,y-1,w+1,h+1,slate[1])
    oval(x-1,y,w-2,h-2,cut)
for x,y in [(25,105),(61,113),(98,110),(104,53),(45,11)]:
    crown(x,y,11,7,1)

# Terracotta and gold cross-bracing under sweeping scalloped tiled eaves.
def roof(peak,edge,flat):
    mid = W//2
    for x in range(4,W-4):
        z=abs((x-mid)/mid)
        low = round(edge-17*z**5)
        high = round(peak+(edge-peak-26)*(max(0,z-flat)/(1-flat))**.68)
        line(x,low,x,low+5,ink)
        line(x,high,x,low,slate[2])
        bar(x,low+1,1,slate[4])
        bar(x,low+2,1,slate[3 if x%4 else 1])
    for x in range(4,W-3,5):
        z=abs((x-mid)/mid)
        low = round(edge-17*z**5)
        high = round(peak+(edge-peak-26)*(max(0,z-flat)/(1-flat))**.68)
        dest = round(mid+(x-mid)*(.64+.36*z))
        line(x,low,dest,high,slate[1],3)
        line(x+1,low,dest+1,high,slate[3])
        for v in range(low-2,high,-7):
            u = round(x+(dest-x)*(low-v)/max(1,low-high))
            bar(u,v,3,pick(slate[3:5]))
        oval(x,low+1,2,1,ink)
        bar(x-1,low,3,slate[4])
    for side in (-1,1):
        x = mid+side*round(flat*mid)
        for a,b in [(x,peak),(mid,peak)]:
            target = mid+(mid-4)*side if a==x else x
            target_y = edge-20 if a==x else peak
            line(a,b,target,target_y,ink,6)
            line(a,b-2,target,target_y-2,slate[3],3)
            line(a,b-3,target,target_y-3,slate[5])
        if flat:
            line(x,peak,x+side*8,peak-9,ink,4)
            line(x,peak-1,x+side*9,peak-10,slate[4])
        line(mid+side*(mid-17),edge-19,mid+side*(mid-2),edge-34,ink,5)
        line(mid+side*(mid-17),edge-20,mid+side*(mid-2),edge-36,slate[4],2)


begin("moon_gate",5,5)
rect(16,50,143,152,pale[6])
rect(16,53,143,70,pale[4])
for x in (12,141):
    cut_stone(x,56,x+6,156,3)
for j in range(5):
    cut_stone(16+23*j,146,38+23*j,156,3)
for rad,color in [(53,pale[4]),(51,ink),(49,slate[3]),(47,pale[4]),(46,slate[1]),(43,cut)]:
    oval(80,112,rad,rad,color)
rect(54,148,106,159,cut)
roof(19,58,.63)
begin("lattice",2,2)
for radius,c in [(29,pale[5]),(28,slate[1]),(26,pale[3]),(24,ink),(23,leaves[2])]:
    oval(32,32,radius,radius,c)
for i in range(-2,3):
    for j in range(-2,3):
        x,y=32+i*11,32+j*11
        if hypot(i,j)<2.25:
            d.polygon([(x,y-6),(x+6,y),(x,y+6),(x-6,y)],None,pale[4])
oval(32,32,8,8,pale[4])
oval(32,32,6,6,leaves[1])
for j in range(4):
    line(32,32,32+int(6*cos(j*pi/2)),32+int(6*sin(j*pi/2)),pale[5])
begin("pavilion",6,5)
for x in (43,139,27,155):
    rect(x,59,x+9,144,wood[0])
    rect(x+1,60,x+6,143,wood[3])
    line(x+2,63,x+2,142,wood[5])
    cut_stone(x-2,134,x+11,148,2)
    for i in range(4):
        rect(x-9+i*3,75+i*5,x+18-i*3,79+i*5,wood[2])
        bar(x-8+i*3,78+i*5,26-i*6,wood[5])
for x in range(39,158,12):
    rect(x,118,x+4,142,wood[1])
    line(x+1,120,x+1,142,wood[4])
for y in (113,129):
    rect(37,y,154,y+5,wood[1])
    bar(37,y,118,wood[5])
    bar(37,y+2,118,wood[3])
rect(21,62,170,85,wood[1])
for x in range(23,167,9):
    rect(x,70,x+6,83,wood[4])
    rect(x+1,72,x+5,81,wood[2])
    bar(x+2,78,3,wood[6])
bar(22,83,148,wood[6])
for i in range(3):
    cut_stone(19-i*4,140+i*6,172+i*4,145+i*6,4-i)
roof(19,70,0)
for i in range(3):
    oval(96,17-5*i,5-i,3,slate[1])
    bar(94,15-5*i,3,slate[5])
line(96,6,96,1,slate[2])
begin("pavilion_glint",6,2)
for j in range(61):
    for x in range(r(12,25),175,r(5,12)):
        if r(0,4)==0: continue
        post = min(abs(x-k) for k in (30,48,141,157))<6
        color = (112,58,53,135) if post and j<44 else (21,46,62,115)
        if r(1,16)==1: color = (115,183,162,117)
        bar(x,j,r(2,15),color)
begin("medallion",4,3)
for a,b,c in [(63,44,pale[1]),(61,42,pale[5]),(57,39,pale[2]),(54,37,pale[5]),(50,34,pale[3])]:
    oval(64,48,a,b,c)
for i in range(40):
    t = i*pi/20
    oval(round(64+58*cos(t)), round(48+40*sin(t)),2,1,pale[2])
for j in range(8):
    t = j*pi/4
    poly = [(64+round(w*cos(t+angle)),48+round(.73*w*sin(t+angle))) for w,angle in
            [(5,0),(26,-.37),(37,-.27),(45,0),(37,.27),(26,.37)]]
    d.polygon(poly,pale[5],pale[1])
    line(64,48,64+round(35*cos(t)),48+round(24*sin(t)),pale[3])
oval(64,48,10,7,pale[1])
oval(64,48,8,5,pale[5])
begin("span")
for x in (0,16):
    cut_stone(x,-1,x+15,31,4)
    for _ in range(13):
        bar(x+r(1,11),r(1,31),r(1,3),pick([pale[3],pale[5]]))
begin("reflection_rail",4,1)
for x in range(0,128,11):
    rect(x,6,x+4,24,wood[1])
    line(x+1,6,x+1,24,wood[4])
for y in (3,17):
    rect(0,y,127,y+4,wood[1])
    bar(0,y,128,wood[5])
cut_stone(0,22,127,29,2)
begin("deck_foot",4,1)
rect(0,12,127,22,wood[1])
for y in (12,17):
    bar(0,y,128,wood[5])
for x in (1,118):
    rect(x,2,x+8,17,wood[1])
    rect(x+1,2,x+6,17,wood[4])
    cut_stone(x-1,16,x+9,23)
    cut_stone(x-1,1,x+9,6,4)
begin("glisten",4,2)
for _ in range(60):
    x,y=r(1,119),r(2,60)
    bar(x,y,r(3,12),pool[r(4,6)])
    if not r(0,4):
        bar(x+2,y-1,3,pool[8])

# Pack cells first (16x6), then integer-sized fixtures, one dictionary for
# the native TileSet and the inspector-facing atlas key. No texture gutters.
width = 16
x = y = bottom = 0
key = {}
for name,cell in pieces.items():
    w,h = cell.width//32,cell.height//32
    if x+w > width:
        x,y = 0,bottom
    key[name] = (x,y,w,h)
    bottom = max(bottom,y+h)
    x += w
atlas = Image.new("RGBA", (width*32,bottom*32))
resource = ['[gd_resource type="TileSet" format=3]', '',
            '[ext_resource type="Texture2D" path="res://assets/art/tilesets/suzhou_garden.png" id="1"]','',
            '[sub_resource type="TileSetAtlasSource" id="Garden"]',
            'texture = ExtResource("1")','texture_region_size = Vector2i(32, 32)']
for name,(x,y,w,h) in key.items():
    assert pieces[name].getbbox(),name
    atlas.paste(pieces[name],(32*x,32*y))
    if (w,h)!=(1,1):
        resource.append(f'{x}:{y}/size_in_atlas = Vector2i({w}, {h})')
    resource.append(f"{x}:{y}/0 = 0")
resource += ['', '[resource]','tile_size = Vector2i(32, 32)','sources/0 = SubResource("Garden")','']
atlas.save(art/"suzhou_garden.png")
(art/"suzhou_garden.json").write_text(json.dumps(key,indent=2)+"\n")
(res/"suzhou_garden.tres").write_text("\n".join(resource))
