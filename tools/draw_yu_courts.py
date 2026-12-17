"""Paint Yu Garden's 32px zero-gutter source 2. Run explicitly with Pillow.

Writes the atlas, key, and sculpted end ornament. Tile coordinates are a stable contract with the
TileSet and the saved scene; the old atlas sources are deliberately untouched.
"""
from pathlib import Path
from random import Random
from math import cos, sin, pi
import json
from PIL import Image, ImageDraw

ART = Path(__file__).resolve().parents[1] / "assets/art/tilesets"
atlas = Image.new("RGBA", (32 * 32, 32 * 31))
key = {}
r = Random(10288)
rand, pick = r.randint, r.choice
ink = "#202839"
slate = ["#1c2637", "#2c3949", "#405267", "#617383", "#95a5a5", "#c5c4b7"]
stone = ["#475257", "#666f70", "#858b85", "#a5aaa0", "#c5c4ae", "#ddd9bf", "#f6eac7"]
jade = ["#162f39", "#1c4540", "#225946", "#357054", "#51895a", "#77a45b", "#a2bd62", "#cfce71", "#e9e18d"]
wood = ["#2b1d2a", "#492533", "#693337", "#924037", "#b65438", "#db7645", "#eead57", "#ffe18a"]
pond = ["#153743", "#184951", "#1c595d", "#236666", "#29726e", "#34817a", "#43948a", "#6eafa1", "#b6d5b3"]
gold = ["#553934", "#774736", "#9c5830", "#b67229", "#cf8926", "#e4a928", "#f6c639", "#ffdb57", "#ffeb8d"]
rust = ["#422533", "#692c37", "#843332", "#aa4230", "#c0562c", "#d96c2e", "#ef8a39", "#ffa743", "#ffc96a"]
shadow = (18, 34, 47, 76)


def begin(label, col, row, w=1, h=1):
    global img, d, W, H
    assert label not in key
    assert col+w <= atlas.width//32 and row+h <= atlas.height//32
    for x,y,a,b in key.values():
        assert x+a <= col or y+b <= row or col+w <= x or row+h <= y, label
    key[label] = [col, row, w, h]
    W,H=w*32,h*32
    img=Image.new("RGBA",(W,H))
    d=ImageDraw.Draw(img)


def finish():
    x,y,_,_=key[next(reversed(key))]
    assert img.getbbox()
    atlas.paste(img,(32*x,32*y))


def box(x,y,u,v,c):
    d.rectangle((x,y,u,v),fill=c)


def ln(x,y,u,v,c,width=1):
    d.line((x,y,u,v),fill=c,width=width)


def oval(x,y,rx,ry,c):
    d.ellipse((x-rx,y-ry,x+rx,y+ry),fill=c)


def poly(points,c):
    d.polygon(points,fill=c)


def block(x,y,w,h,base,light,dark):
    box(x,y,x+w-1,y+h-1,dark)
    box(x+1,y+1,x+w-2,y+h-2,base)
    ln(x,y,x+w-2,y,light)
    ln(x,y,x,y+h-2,light)


def ripple(x,y,rad,c):
    for start in [8,97,193,295]:
        d.arc((x-rad,y-rad//3,x+rad,y+rad//3),start,start+rand(28,68),fill=c)


# A low-contrast staggered bond. Variants share course heights and edge shades.
for k in range(4):
    for s,name in enumerate(["paving","blue_brick","timber","gravel","grass","water","clay"]):
        begin(name+str(k),s*4+k,0)
        if s in (0,1,2):
            palette=[
                ["#8a8980","#b1afa0","#b9b6a7","#c2bdaa","#d4cfb7"],
                ["#646f72","#879195","#939d9c","#9ba9a2","#b3bbac"],
                ["#502f31","#874536","#994c37","#a45338","#c77243"]
            ][s]
            w,h=[(32,16),(16,8),(32,8)][s]
            box(0,0,31,31,palette[0])
            for yy in range(0,32,h):
                for xx in range(-w//2*((yy//h)%2),32,w):
                    box(xx,yy,xx+w-2,yy+h-2,pick(palette[1:4]))
                    ln(xx+1,yy,xx+w-3,yy,palette[4])
                    for i in range(5):
                        x,y=rand(xx+2,xx+w-5),rand(yy+2,yy+h-2)
                        ln(x,y,x+rand(1,5),y,pick(palette[1:4]))
                    if s==2: box(xx+2,yy+3,xx+2,yy+3,palette[0])
        elif s==5:
            box(0,0,31,31,pond[4])
            for _ in range(20):
                x,y=rand(-5,28),rand(0,31)
                ln(x,y,x+rand(4,17),y,pick(pond[3:6]))
            for _ in range(3):
                x,y=rand(0,20),rand(1,30)
                ln(x,y,x+rand(3,10),y,pond[6])
                ln(x+3,y-1,x+6,y-1,pond[5])
        else:
            p={3:["#968d79","#b4a993","#c6b899","#d0c3a5","#e2d6b6"],
               4:jade[2:7],6:["#8e654a","#a57854","#b38861","#bb9265","#d1ab78"]}[s]
            box(0,0,31,31,p[2])
            for i in range(80):
                x,y=rand(-1,31),rand(-1,31)
                ln(x,y,x+rand(1,4),y-rand(0,1),pick(p[1:4]))
            for i in range(26):
                x,y=rand(-1,31),rand(0,31)
                ln(x,y,x+1,y,p[1])
                ln(x,y-1,x+rand(0,1),y-1,p[3])
        assert img.getchannel("A").getextrema()==(255,255)
        finish()

# Edge masks: N=1 E=2 S=4 W=8. Draw in screen space, not rotated illumination.
def along(side,a,b):
    return [(a,b),(31-b,a),(a,31-b),(b,a)][side]


def bank(side,water):
    for i in range(32):
        depth=7+int(2*sin(i*pi/16)**2)
        if water:
            for j in range(15):
                d.point(along(side,i,j),fill=pond[min(j//4,3)])
            if i%7<5: d.point(along(side,i,14),fill=pond[5])
        for j in range(depth):
            c=jade[4] if j<4 else jade[3]
            if water:
                c=stone[3 if side==0 else 4]
                if j==0:c=stone[5]
                if j>=depth-3:c=stone[2]
                if j==depth-1 or i%16==0:c=stone[0]
                if i%16==1:c=stone[4]
            d.point(along(side,i,j),fill=c)
        if i%11 in (2,3,5): d.point(along(side,i,3),fill=jade[5])
        if not water:
            x,y=along(side,i,depth)
            ln(x,y,x+rand(-1,1),y-rand(1,4),pick(jade[3:6]))


for s in (0,1):
    for mask in range(1,16):
        begin(("bank" if s else "verge")+str(mask),16*s+mask,1)
        for side in range(4):
            if mask & (1<<side): bank(side,s)
        finish()
    for i,(x,y) in enumerate([(0,0),(31,0),(31,31),(0,31)]):
        begin(("bank_corner" if s else "verge_corner")+str(i),4*s+i,2)
        for size,c in ([(15,pond[2]),(11,stone[0]),(9,stone[3]),(6,stone[4])] if s else [(9,jade[3]),(7,jade[4])]):
            oval(x,y,size,size,c)
        finish()


def column(x,y,h):
    for dx,c in enumerate([0,1,3,4,5,4,3,2,1,0]):
        ln(x-5+dx,y,x-5+dx,y+h,wood[c])
    for yy in (y+4,y+h-12):
        block(x-6,yy,12,4,wood[3],wood[6],wood[0])
    block(x-7,y+h-7,14,7,stone[2],stone[4],stone[0])


def lantern(x,y):
    ln(x,y-7,x,y+24,wood[0])
    oval(x,y+8,8,10,wood[0])
    oval(x,y+8,7,9,"#bf3528")
    oval(x-1,y+7,5,8,"#f35828")
    oval(x-3,y+6,2,5,"#ffa33c")
    for j in [y+3,y+10,y+14]:ln(x-5,j,x+5,j,"#d33522")
    for j in [y-2,y+17]:block(x-4,j,9,3,wood[2],wood[6],wood[1])
    ln(x-1,y+20,x-1,y+24,wood[5])


for k in range(3):
    begin("rail"+str(k),8+k,2)
    for y in [17,25]:
        block(-1,y,34,3,wood[3],wood[5],wood[0])
    for x in range(0,32,8):
        box(x,14,x+2,25,wood[1])
        ln(x,15,x,24,wood[4])
    block(-1,11,34,5,wood[3],wood[6],wood[0])
    for x in ([5,27] if k==0 else [27] if k==2 else [5]):
        block(x-3,5,7,26,wood[3],wood[5],wood[0])
        block(x-4,3,9,5,stone[3],stone[5],stone[1])
    finish()
for k in range(3):
    begin("stair"+str(k),11+k,2)
    for y in range(0,32,8):
        block(-2,y,36,8,stone[3],stone[5],stone[1])
    if k!=1:
        block(0 if k==0 else 24,0,8,32,stone[3],stone[5],stone[0])
    finish()
for k in range(2):
    begin("landing"+str(k),14+k,2)
    for x in range(2):
        block(x*16,0,16,32,stone[2+x],stone[5],stone[1])
    box(0 if k else 27,0,4 if k else 31,31,wood[2])
    finish()


def pads(x,y):
    for _ in range(7):
        u,v=x+rand(-11,11),y+rand(-8,8)
        rad=rand(4,7)
        oval(u+1,v+2,rad,3,pond[1])
        oval(u,v,rad,3,pick(jade[3:6]))
        ln(u-rad+2,v-2,u+2,v-2,jade[6])
        ln(u,v,u+3,v+2,jade[3])
    for dx,dy in [(-4,-3),(4,-3),(0,-6),(-2,-5),(2,-5)]:
        ln(x,y,x+dx,y+dy,"#f69388",3)
        ln(x,y-2,x+dx,y+dy-1,"#ffe2b9")
    oval(x,y,2,1,wood[6])


for k in range(4):
    begin("lotus"+str(k),16+k,2)
    pads(16+rand(-3,3),16+rand(-3,3))
    finish()
    begin("koi"+str(k),20+k,2)
    ripple(15,16,15,pond[7])
    def fish(x,y,rx,ry,c):
        oval(x if k<2 else 31-x,y,rx,ry,c)
    fish(16,18,10,4,pond[2])
    for x in range(3,25):
        y=round(16+3*sin(x/5))
        fish(x,y,int(x>9)+1,max(1,round(3*sin((x-6)*pi/21))),"#f8bd65")
    for y in [14,20]:fish(5,y+1,3,1,"#f99442")
    fish(20,14,6,3,"#ef682c" if k%2 else "#fff3cc")
    fish(22,13,3,2,"#ec572a")
    fish(13,16,3,1,"#e96328")
    fish(24,13,0,1,ink)
    finish()
    begin("glint"+str(k),24+k,2)
    for j in range(9):
        x,y=rand(0,25),rand(1,30)
        ln(x,y,x+rand(1,7),y,pick(pond[6:]))
    finish()
    begin("reflection"+str(k),28+k,2)
    for j in range(14):
        x,y=rand(-6,26),rand(0,28)
        ln(x,y,x+rand(6,16),y,pick(pond[1:4]),rand(1,3))
    finish()

# Dark ceramic pan tiles, a deep soffit, rising hips and end finials.
def roof(left,right,base,rise,kick,spire=False):
    mid=(left+right)//2
    radius=(right-left)/2
    hip=max(8,int(radius*(.93 if spire else .27)))
    for x in range(left,right+1):
        t=abs(x-mid)/radius
        eave=base-round(kick*t**4)
        ridge=base-rise-int(kick*.26*t*t)+round((rise-kick*.74)*max(0,abs(x-mid)-radius+hip)/hip)
        height=max(1,eave-ridge)
        ln(x,ridge,x,eave+8,ink)
        ln(x,ridge,x,eave+2,slate[2])
        for y in range(ridge,eave):
            f=(eave-y)/height
            course=int((x-mid)*(1+f*hip/(radius+1))+.5)
            val=[1,2,3,3,2,2][course%6]
            if int((base-y-kick*t**4)/5)%2==0 and course%6==2: val=4
            if f>.7:val=max(1,val-1)
            d.point((x,y),fill=slate[val])
        for dy,c in enumerate([1,3,2,1,0,1,2,1,0]):
            d.point((x,eave+dy),fill=slate[c])
        if (x-left)%6==2: oval(x,eave+3,2,2,slate[1])
        if (x-left)%6==3: oval(x,eave+2,1,1,slate[4])
        ln(x,ridge-5,x,ridge-1,slate[1])
        d.point((x,ridge-5),fill=slate[4])
        d.point((x,ridge-3),fill=slate[3])
    for x,sign in [(left,1),(right,-1)]:
        for xx,yy in [(x,base-kick),(x+sign*hip,base-rise)]:
            poly([(xx,yy),(xx-sign*8,yy-15),(xx+sign,yy-10),(xx+sign*7,yy-4)],slate[1])
            ln(xx-sign*6,yy-14,xx+sign*4,yy-4,slate[4])
        ln(x+sign*hip,base-rise-2,x+sign*9,base-kick+4,slate[1],5)
        ln(x+sign*hip,base-rise-2,x+sign*9,base-kick+4,slate[4])
    if spire:
        ln(mid,base-rise-17,mid,base-rise,slate[1],3)
        oval(mid,base-rise-10,4,4,slate[2])
        oval(mid-1,base-rise-11,2,2,slate[4])


def window(x,y,w,h,style):
    block(x,y,w,h,wood[1],wood[3],wood[0])
    block(x+3,y+3,w-6,h-6,"#9b7650",wood[0],wood[4])
    box(x+5,y+6,x+w-6,y+h-6,"#d6ac6a" if style==0 else "#b7ab86")
    for i in range(x+5,x+w-4,6):
        ln(i,y+3,i,y+h-5,wood[1],2)
    for j in range(y+7,y+h-5,9 if style==1 else 7):
        ln(x+3,j,x+w-4,j,wood[1])
    block(x+3,y+h-12,w-6,9,wood[2],wood[4],wood[0])


def cornice(x,y,w):
    block(x,y,w,10,wood[2],wood[4],wood[0])
    for xx in range(x+3,x+w-6,8):
        block(xx,y+2,5,5,wood[3],wood[5],wood[0])
    ln(x,y+9,x+w-1,y+9,wood[6])


def hall(style):
    mid=W//2
    two=style==1
    y0=96 if two else 81
    x0=28
    w=W-2*x0
    b=H-21
    box(20,b, W-21,H-2,shadow)
    for j in range(3):
        block(25-j*4,b+j*6,w+6+j*8,6,stone[2+j//2],stone[5],stone[0])
    block(x0,y0,w,b-y0,wood[0],wood[3],ink)
    bays=5 if style!=3 else 3
    pitch=w//bays
    for i in range(bays):
        x=mid+(i-bays//2)*pitch-pitch//2
        if i!=bays//2:
            for dx in range(0,pitch-14,(pitch-1)//2):
                window(x+dx+3,y0+16,(pitch-1)//2-5,b-y0-21,style)
        else:
            box(x+2,y0+15,x+pitch-2,b-1,ink)
            for j in range(4):
                ln(x+1,b-2-j*3,x+pitch-1,b-2-j*3,wood[2])
            for dx in [6,pitch-13]:
                block(x+dx,y0+17,8,b-y0-18,wood[2],wood[3],wood[0])
                oval(x+dx+4,b-24,1,2,wood[6])
        for u in [x,x+pitch]:
            column(u,y0,b-y0)
            for j in range(3):
                block(u-11+2*j,y0+9+4*j,22-4*j,5,wood[3],wood[5],wood[0])
    cornice(x0-12,y0,w+24)
    if two:
        block(56,43,W-112,46,wood[0],wood[2],ink)
        for x in range(60,W-73,20):
            window(x,48,20,35,0)
        for x in range(56,W-48,40):column(x,47,38)
        roof(26,W-27,45,29,13)
        roof(9,W-10,95,26,16)
    else:
        roof(9,W-10,y0-1,55,27,style==3)
    for dx in [-1,1]:
        lantern(mid+dx*pitch,y0+15)
        if style==2: lantern(mid+dx*2*pitch,y0+15)
    block(mid-26,y0+9,52,14,wood[0],wood[6],wood[0])
    for x in [mid-12,mid,mid+12]:
        d.polygon([(x-4,y0+15),(x,y0+12),(x+4,y0+15),(x,y0+19)],outline=wood[6])


for i,(name,x,w) in enumerate([("sansui",0,9),("wanhua",9,8),("dianchun",17,10)]):
    begin(name,x,3,w,6)
    hall(i)
    finish()
begin("inner_stage",0,9,8,6)
hall(3)
finish()


def plaster(height,base):
    box(0,height,W-1,base,"#e2dbc1")
    box(0,height,W-1,height+9,"#9c9e91")
    box(0,height+10,W-1,height+13,"#c0bda9")
    for i in range(W//2):
        x,y=rand(0,W-1),rand(height+14,base-10)
        ln(x,y,x+rand(1,5),y,pick(["#e9e3c9","#d7d3b9"]))
    for x in range(0,W,16):
        block(x,base-11,16,11,stone[2],stone[4],stone[0])
    box(0,base,W-1,base+3,shadow)


def wallroof(top):
    for i in range(0,W,4):
        block(i,top,4,12,slate[2],slate[3],slate[0])
        oval(i+1,top+10,1,2,slate[1])
        ln(i,top+10,i+1,top+10,slate[4])
    block(-2,top-4,W+4,5,slate[2],slate[4],slate[0])


def screen(x,y,rad):
    for j,c in enumerate([slate[1],slate[3],slate[0],wood[4],wood[0]]):
        oval(x,y,rad-j,rad-j,c)
    for a in range(8):
        u,v=round(9*sin(pi*a/4)),round(9*cos(pi*a/4))
        d.ellipse((x+u-5,y+v-5,x+u+5,y+v+5),outline=wood[5],width=2)
    oval(x,y,5,5,wood[5])
    oval(x,y,3,3,wood[1])


for i in range(4):
    begin("wall"+str(i),27+i,3,1,3)
    plaster(31,92)
    wallroof(21)
    if i==1:
        for x in range(5,28,4):
            ln(x,46,x,71,wood[1],3)
        for y in range(46,72,5):ln(4,y,28,y,wood[2],2)
        d.rectangle((3,44,28,73),outline=slate[1],width=3)
    if i>=2:
        x=0 if i==2 else 22
        block(x,16,10,77,stone[3],stone[5],stone[1])
        block(x,12,10,9,slate[2],slate[4],slate[0])
    finish()

begin("moon_gate",8,9,4,4)
plaster(47,124)
roof(8,W-9,54,30,15)
for j,c in enumerate([slate[0],stone[2],stone[3],slate[0],stone[4],stone[1],slate[0],slate[1],(0,0,0,0)]):
    oval(64,91,46-j,46-j,c)
box(39,112,89,127,(0,0,0,0))
block(36,124,56,4,stone[4],stone[5],stone[1])
finish()

# Covered galleries use independent roof and pillar cells, leaving the floor open.
for i in range(4):
    begin("gallery_eave"+str(i),27+i,6,1,2)
    for x in range(0,32):
        tilt=round(12*((31-x if i==0 else x)/31)**2) if i in (0,2) else 0
        ln(x,15-tilt,x,50-tilt,slate[(1,2,3,2)[x%4]])
        ln(x,12-tilt,x,16-tilt,slate[1])
        ln(x,11-tilt,x,11-tilt,slate[4])
        ln(x,48-tilt,x,51-tilt,slate[0])
    cornice(-2,51,36)
    if i==3: block(10,8,7,41,slate[2],slate[4],slate[0])
    finish()
    begin("post"+str(i),12+i,9,1,2)
    if i==3: lantern(16,4)
    elif i==1: window(-1,1,34,58,0)
    else: column(16,0,62)
    if i==2: lantern(6,5)
    finish()

begin("dragon",16,9,10,4)
plaster(59,124)
for x in [47,138,233]:
    screen(x,90,20)
for x in range(W):
    y=round(48-11*sin(x/28)-4*sin(x/9))
    ln(x,y,x,67,"#e2dbc1")
    ln(x,y-9,x,y+9,slate[0])
    ln(x,y-6,x,y+5,slate[2 if x%6>1 else 1])
    ln(x,y-1,x,y+1,slate[3])
    if x%5==0:
        poly([(x-1,y-7),(x+4,y-15),(x+4,y-6)],slate[1])
        ln(x,y-7,x+4,y-15,slate[4])
# Relief details are original pixels, rather than a photo cutout. The real
# Cloud-Piercing Dragon has two long nose whiskers, a single dominant eye in
# profile, neat tooth rows, swept antlers and ridged, fan-shaped mane locks.
# The head is a separate ornament so it can project beyond the end of the
# wall without occupying a neighboring atlas cell or altering the wall body.
def carved_dragon_head():
    low = "#243041"
    edge = "#2e3e4e"
    underside = "#3c4d5d"
    face = "#566a7b"
    plane = "#6c7f8a"
    ridge = "#85969a"
    worn = "#a1aaa4"
    teeth = "#b5b9ab"

    # Glazed neck rolls into the tiled ridge rather than meeting at a square
    # edge. Its lights step down until they reach the body's palette.
    poly([(38,30),(52,25),(65,21),(72,26),(83,30),(90,36),(97,41),
          (99,45),(86,47),(73,47),(67,53),(54,55),(44,48)], low)
    poly([(50,31),(58,27),(71,27),(80,32),(87,36),(93,41),(86,44),
          (72,44),(60,50),(52,46)], underside)
    for x,y,rx,ry in [(67,40,5,4),(76,37,5,3),(81,42,5,3),(88,40,4,3),(73,47,4,3)]:
        d.arc((x-rx,y-ry,x+rx,y+ry),182,349,slate[3])
        d.arc((x-rx,y-ry+1,x+rx,y+ry+1),10,177,slate[1])

    # Forked horns: far branch, near rim and a few worn joints.
    poly([(43,23),(49,17),(61,16),(67,12),(77,12),(83,8),(86,9),
          (80,15),(70,18),(64,23),(53,25)], low)
    d.line([(50,19),(62,18),(69,14),(77,14),(83,10)], fill=face, width=2)
    poly([(41,19),(49,14),(58,12),(63,6),(67,5),(67,8),(64,12),
          (76,9),(82,6),(88,2),(91,3),(86,9),(77,14),(63,17),(48,22)], edge)
    poly([(45,18),(53,14),(62,13),(66,7),(66,9),(64,13),(75,11),
          (84,7),(89,3),(85,8),(79,12),(67,16),(51,19)], plane)
    d.line([(48,16),(59,14),(65,11),(72,12),(80,9),(88,4)], fill=ridge)
    for x,y in [(54,16),(65,14),(75,12),(83,8)]:
        ln(x,y,x+1,y+2,underside)

    # Ridged mane locks start behind the cheek, with curved wedges and the
    # incised channels in the reference, not a fan of straight quills.
    locks = (
        ([(44,23),(56,24),(68,20),(79,15),(84,14),(79,19),(72,24),(60,29),(52,30)],
         [(50,25),(59,25),(70,21),(80,16)]),
        ([(45,27),(57,29),(70,25),(81,21),(88,22),(82,26),(74,29),(61,35),(50,35)],
         [(50,29),(60,31),(71,27),(84,23)]),
        ([(46,33),(57,36),(70,34),(81,29),(87,28),(84,33),(74,38),(63,41),(51,40)],
         [(52,35),(61,38),(73,36),(84,30)]),
        ([(45,39),(56,43),(68,43),(79,37),(87,36),(83,40),(74,46),(62,48),(51,45)],
         [(50,41),(57,45),(66,45),(76,42),(84,38)]),
        ([(42,45),(51,49),(60,51),(74,49),(82,45),(78,51),(69,55),(57,55),(46,53)],
         [(49,49),(57,53),(67,53),(77,48)]),
    )
    for silhouette,cut in locks:
        poly(silhouette,edge)
        d.line(cut,fill=underside,width=3,joint="curve")
        d.line([(x,y-1) for x,y in cut],fill=plane)
        d.line([(x,y+1) for x,y in cut[:-1]],fill=face)

    # Broad upper lip, hollow mouth, and separately rolled lower jaw. Keep a
    # single open shadow between the anchored teeth; never paint on white air.
    poly([(14,28),(20,24),(27,25),(32,23),(40,23),(50,30),(55,37),
          (54,44),(47,51),(38,54),(23,54),(14,50),(12,45),(15,39)],low)
    poly([(15,44),(19,41),(28,43),(34,43),(40,40),(42,35),(47,33),(52,36),
          (52,42),(48,47),(41,52),(30,54),(20,52),(15,50)], edge)
    poly([(15,45),(20,44),(28,46),(35,45),(43,40),(49,37),(49,41),
          (45,46),(40,49),(31,51),(24,50),(17,49)], face)
    d.line([(16,46),(22,47),(31,48),(38,46),(44,43)],fill=plane)
    d.line([(18,50),(24,51),(31,52),(40,50),(47,46)],fill=underside,width=2)

    # Muzzle is raised at the nostril, then rolls into the eye and cheek.
    poly([(13,27),(17,23),(24,21),(28,23),(32,24),(35,20),(42,19),
          (49,22),(52,28),(49,34),(44,38),(36,39),(31,36),(23,33),
          (18,33),(12,31)],edge)
    poly([(13,27),(18,23),(24,22),(31,26),(34,25),(37,22),(44,22),
          (48,25),(49,29),(46,31),(42,32),(37,34),(32,32),(25,30),(20,31),
          (15,30)],face)
    poly([(15,26),(19,23),(24,23),(28,25),(34,28),(35,30),(31,29),
          (27,27),(22,27),(20,29),(15,28)],plane)
    d.line([(15,27),(19,24),(24,24),(30,27)],fill=ridge)
    oval(20,25,3,2,underside); oval(20,25,2,1,low)
    ln(20,23,23,24,worn)
    d.line([(14,30),(20,31),(24,30),(31,33),(36,35),(40,34)],fill=slate[4])
    # Individually stepped tooth ends follow the rising muzzle and jaw.
    for x,y,h in [(16,32,5),(20,33,3),(24,33,3),(28,34,3),(32,36,4),(36,37,4)]:
        poly([(x,y),(x+3,y),(x+2,y+h),(x+1,y+h-1)],worn)
        ln(x,y,x+1,y+1,teeth)
    for x,y,h in [(17,44,5),(21,44,2),(25,45,2),(29,45,2),(33,44,3),(37,43,4)]:
        poly([(x,y),(x+1,y-h),(x+3,y-h+1),(x+3,y+1)],worn)
        ln(x+1,y-h,x+2,y-h+1,teeth)

    # One protected eye in profile; a shaped eyelid and brow carry the
    # expression. Small age-worn highlights read as ceramic, not an emoji.
    poly([(33,26),(34,21),(38,18),(44,18),(48,20),(49,24),(46,27),
          (43,28),(37,28),(35,27)],edge)
    poly([(35,24),(36,21),(39,19),(43,19),(47,21),(47,23),(44,22),
          (40,22),(37,24)],ridge)
    d.line([(34,23),(36,20),(41,18),(45,19),(48,21)],fill=worn)
    poly([(37,24),(40,22),(44,22),(46,24),(43,26),(39,27)],low)
    oval(41,24,2,2,face); oval(41,24,1,1,low); d.point((40,23),fill=teeth)
    d.line([(38,28),(43,28),(47,25)],fill=plane)
    d.line([(45,30),(48,30),(51,33),(52,36),(50,40),(45,44)],fill=plane,width=2)
    d.line([(49,34),(49,37),(47,40),(42,43)],fill=underside)
    d.line([(35,19),(36,17),(40,16),(43,17)],fill=plane)
    d.line([(48,26),(51,24),(55,23),(58,24),(57,26),(53,28)],fill=ridge)
    d.line([(50,28),(53,28),(57,26)],fill=low)

    # The clay chin beard stays rooted in the jaw, as on the original ridge.
    for i,(x,y) in enumerate([(18,50),(24,51),(30,52),(36,51)]):
        tip = x+1+i*2
        poly([(x,y),(x+5,y-1),(x+5,y+5),(tip,y+10-i),(tip-2,y+9-i),(x-1,y+3)],edge)
        d.line([(x+1,y),(x+2,y+4),(tip,y+7-i)],fill=plane)
        d.line([(x+3,y),(x+4,y+4)],fill=underside)

    # Two curved nose whiskers are drawn last so their clay anchors and
    # the fine highlight at the root are visible at the game scale.
    for curl in ([(19,24),(14,20),(10,17),(6,14),(2,13),(1,10)],
                 [(18,27),(13,24),(9,24),(6,24),(3,22),(1,21)]):
        d.line(curl,fill=edge,width=2,joint="curve")
        d.line(curl[:4],fill=plane)
    d.point((19,24),fill=ridge)


finish()
# Keep this at the size of the drawn coordinates, including the whiskers.
# A native Sprite2D below the wall's foot-sort group owns its world position.
img = Image.new("RGBA", (100, 64))
d = ImageDraw.Draw(img)
carved_dragon_head()
img.save(ART.parent / "props" / "yu_garden_dragon_head.png", optimize=True)

# Halls' Dragon Wall ends immediately against this particular moon gate.
# Join its cap and upper plaster on the gate's left shoulder only. Keep the
# eave outline, stone ring and all pixels of the doorway exactly as drawn.
gate = atlas.crop((8*32,9*32,12*32,13*32))
dragon_end = atlas.crop((26*32-1,9*32,26*32,13*32))
begin("moon_gate_dragon_join",12,11,4,4)
img.paste(gate)
for x in range(18):
    y = 61-round(18*(x/17)**1.7)
    ln(x,y+8,x,71,"#e2dbc1")
    ln(x,y-9,x,y+9,slate[0])
    ln(x,y-6,x,y+5,slate[2 if (x+320)%6>1 else 1])
    ln(x,y-1,x,y+1,slate[3])
    if x%5==0:
        ln(x,y-9,x,y-13,slate[4])
    for j in range(47):
        existing = gate.getpixel((x,j))
        if existing[3]:
            img.putpixel((x,j),existing)
img.paste(dragon_end.crop((0,38,1,72)),(0,38))
finish()

# Broken, stepped clusters keep sunlit edges irregular even in the larger crowns.
def foliage(x,y,w,h,p=jade,light=0):
    oval(x,y+1,w,h,p[light])
    for i in range(15):
        a=2*pi*i/15
        cx,cy=x+round(.76*w*cos(a)),y+round(.7*h*sin(a))
        rad=rand(max(2,w//5),max(3,w//3))
        oval(cx,cy,rad,round(.72*rad),p[1+light])
        oval(cx-2,cy-3,rad-1,round(.6*rad),p[(3 if cy<y+1 else 2)+light])
    for i in range(w*h//5):
        a=r.random()*pi*2
        scale=r.random()**.5
        u,v=round(x+scale*w*cos(a)),round(y+scale*h*sin(a))
        tone=3+light+int(u<x)+int(v<y)-int(v>y+h//2)+rand(-1,1)
        ln(u-2,v,u+1,v,p[tone])
        ln(u,v-1,u+2,v-1,p[min(8,tone+1)])


def trunk(x,y,u,v,w,lean=0):
    for i in range(w):
        c=["#261f29","#4d3030","#775045","#86604a","#483436","#382a2f"][int(6*i/w)]
        d.line([(x+i-w//2,y),((x+u)//2+i-w//2+lean,(y+v)//2),(u+(i-w//2)//2,v)],fill=c,width=2)


def tree(p,willow=False):
    mid=W//2
    base=H-12
    oval(mid,base,43,8,shadow)
    for i in range(5):
        trunk(mid+rand(-29,29),base+rand(-3,3),mid+4,base-23,rand(4,9),-3)
    trunk(mid,base,mid-5,base-74,20,7)
    trunk(mid+7,base-41,mid+50,base-92,12,10)
    trunk(mid+3,base-31,mid-46,base-82,12,-15)
    for i in range(12):
        off=rand(-54,54)
        trunk(mid+off//2,base-61,mid+off//2,base-rand(82,126)+12,7,rand(-10,10))
    for level in range(3):
        for x in range(34+level*13,W-30-level*13,24):
            y=H-77-25*level+rand(-9,9)
            foliage(x,y,rand(21,29),rand(16,21),p,1 if level==2 else 0)
    if willow:
        for x in range(11,W-8,4):
            y=H-96+rand(-10,10)
            for j in range(rand(30,88)):
                xx=round(x+3*sin(j/15))
                ln(xx,y+j,xx+1,y+j,p[4])
                if j%3==0:ln(xx+1,y+j,xx+rand(-2,2),y+j+3,pick(p[4:7]))
    for x in [mid-26,mid+24]:
        foliage(x,base-9,17,9,p,0)


for i,(label,palette) in enumerate([("willow",jade),("ginkgo",gold),("camphor",jade),("maple",rust)]):
    begin(label,10+i*5,15,5,5)
    tree(palette,i==0)
    finish()


def crag(x,b,w,h,p):
    # Project chiseled top faces over jointed, shaded steps.
    pts=[(x-w,b-5),(x-w+2,b-h//2),(x-w*2//3,b-h+5),(x-w//3,b-h),
         (x+w//2,b-h+2),(x+w,b-h//2),(x+w-1,b-4),(x+w//2,b),(x-w//3,b)]
    poly(pts,p[0])
    poly([(a,z-2) for a,z in pts[1:-2]]+[(x,b-4),(x-w+3,b-6)],p[2])
    poly([(x+w//3,b-h+7),(x+w//4,b-h//2),(x+2,b-8),(x+w//2,b-2),(x+w-2,b-6),(x+w-2,b-h//2)],p[1])
    poly([(x-w+4,b-h//2),(x-w//2,b-h+2),(x+w//2,b-h+3),(x+w-3,b-h//2-2),(x,b-h//2+1)],p[3])
    ln(x-w*2//3,b-h+5,x-w//3,b-h,p[5],2)
    ln(x-w//3,b-h,x+w//2,b-h+2,p[4],2)
    for i in range(w):
        u,v=x+rand(-w//2,w//2),b-rand(7,h-2)
        ln(u,v,u+rand(-2,3),v+rand(1,4),pick(p[1:5]))
    if w>=12:
        ln(x-w+3,b-h//2,x-w+3,b-9,p[4],2)
        ln(x-w+3,b-h//2,x-w//2,b-h//2+3,p[4],2)


def pine(x,y):
    trunk(x,y,x+4,y-30,6,7)
    for u,v in [(-13,-14),(13,-21),(0,-32)]:
        trunk(x+4,y-12,x+u,y+v,4,0)
        foliage(x+u,y+v,13,6,jade,0)


begin("rockery",0,15,10,6)
ochre=["#343239","#594e44","#776650","#a78f69","#c7aa78","#ebd195"]
oval(160,178,153,13,shadow)
for i in range(24):
    foliage(rand(30,283),rand(68,128),rand(14,25),14,jade)
for peak,top,radius in [(52,98,46),(181,63,61),(254,99,48),(105,42,75)]:
    for y in range(top+16,185,16):
        spread=min(radius,(y-top)//2)
        for x in range(peak-spread,peak+spread,17):
            crag(x,y,rand(13,21),rand(19,35),ochre)
            if rand(0,7)==0:foliage(x,y-14,11,6,jade)
pine(64,99)
pine(201,82)
pine(280,137)
for x in [91,108,125]:column(x,28,26)
roof(73,143,28,13,6)
# Grotto and a ribbon of flagstone steps turning back up the ridge.
oval(166,157,29,26,ochre[0])
oval(164,157,21,23,ink)
for i in range(12):
    a=pi+i*pi/11
    crag(166+round(31*cos(a)),170+round(31*sin(a)),11,rand(16,26),ochre)
for i in range(18):
    x,y=101+int(20*sin(i/4)),82+i*5
    block(x-9,y,18+i//3,5,ochre[2],ochre[5],ochre[0])
for i in range(18):
    x=i*17+16
    if x<72 or x>172: foliage(x,173+rand(-4,4),14,8)
finish()

begin("jade_rock",26,9,4,5)
oval(64,148,60,8,shadow)
block(12,137,104,12,stone[2],stone[5],stone[0])
for x,h,w in [(21,67,10),(101,86,9),(62,128,25)]:
    for y in range(136-h,140,12):
        u=x+round(5*sin(y/12))
        for j in [-1,1]:
            crag(u+j*rand(6,w),y+8,rand(9,14),rand(15,23),stone)
    for y in range(146-h,132,28):
        u=x+rand(-4,4)
        oval(u,y,6,10,stone[4])
        oval(u+1,y-2,6,10,stone[0])
        oval(u,y-1,4,7,(0,0,0,0))
foliage(21,137,15,8)
foliage(108,136,13,7)
finish()
for j in range(3):
    begin("bamboo"+str(j),3*j,21,3,4)
    oval(46,119,43,7,shadow)
    for i in range(12):
        x=rand(18,76)
        u=x+rand(-9,9)
        v=rand(13,50)
        ln(x,119,u,v,jade[1],4)
        ln(x-1,118,u-1,v,jade[5],2)
        for y in range(v,112,13):
            xx=round(u+(x-u)*(y-v)/(119-v))
            ln(xx-2,y,xx+2,y,jade[2])
            for k in range(6):
                a=xx+rand(-13,13)
                b=y+rand(-10,5)
                poly([(xx,y),(a,b),(a+rand(-4,4),b+rand(4,10))],pick(jade[2:7]))
    finish()
for k in range(4):
    begin("hedge"+str(k),9+k,21)
    foliage(15,19,17,9)
    if k>0:
        for i in range(12):
            x,y=rand(1,30),rand(7,20)
            oval(x,y,2,1,pick(["#bc4260","#dd6871","#e29d7d"] if k<3 else ["#e0aa42","#fff1a7"]))
            ln(x-1,y-1,x+1,y-1,"#ffdfae")
    finish()
    begin("canopy"+str(k),13+3*k,21,3,3)
    for x,y in [(28,60),(73,60),(48,46),(34,28),(68,30)]:
        foliage(x,y+rand(-6,6),22,17,jade,rand(0,1))
    finish()
    begin("pool_stone"+str(k),9+k,22)
    oval(16,22,15,6,shadow)
    crag(15,24,12,17,stone)
    for i in range(9):
        x=rand(8,25)
        ln(x,25,x+rand(-5,5),rand(8,20),pick(jade[2:7]),2)
    finish()
    begin("petals"+str(k),9+k,23)
    for i in range(12):
        x,y=rand(2,30),rand(2,30)
        ln(x,y,x+rand(-2,1),y-1,pick([gold[4],gold[6],rust[5]]))
    finish()

begin("pavilion",25,21,6,5)
for j in range(3):
    block(26-j*6,136+j*6,140+j*12,6,stone[2],stone[4],stone[0])
for x in [43,73,119,149]:column(x,71,66)
for x in [41,150]:lantern(x-12 if x==41 else x+12,79)
cornice(21,67,150)
roof(9,182,66,44,25,True)
finish()
for k in range(4):
    begin("fern"+str(k),k,25)
    for _ in range(32):
        x=rand(8,24)
        ln(x,27,x+rand(-8,8),rand(8,23),pick(jade[2:7]),2)
    finish()
# Small inlaid plum blossoms on the cobbled intersections.
begin("inlay",4,25,3,2)
for j in range(4):
    oval(48,32,47-j*2,31-j*2,stone[(0,4,1,3)[j]])
for i in range(24):
    t=pi*i/12
    oval(48+round(42*sin(t)),32+round(27*cos(t)),2,1,stone[5])
for i in range(5):
    t=pi*i*2/5
    x,y=48+round(17*sin(t)),32-round(12*cos(t))
    oval(x,y,13,9,stone[1])
    oval(x,y,10,7,stone[5])
    ln(x,y,48,32,stone[1],2)
oval(48,32,8,5,stone[0])
oval(48,32,5,3,stone[4])
finish()

# Inset stepping stones and a shaded strip beneath the colonnade.
for j in range(4):
    begin("shade"+str(j),7+j,25)
    for y in range(32):
        ln(0,y,31,y,(22,32,47,max(0,107-(j*32+y))))
    finish()
    begin("step"+str(j),11+j,25)
    for i in range(2):
        x=15+rand(-5,5)
        oval(x,10+15*i,10,6,stone[1])
        oval(x,8+15*i,10,6,stone[4])
        ln(x-5,4+i*15,x+4,4+i*15,stone[5])
    finish()
atlas=atlas.crop((0,0,1024,864))
atlas.save(ART/"yu_garden_courts.png",optimize=True)
metadata={
    "source_id":2, "columns":32, "rows":27, "cell":32,"margin":0,"spacing":0,
    "format":"top-left atlas column, row, width, height in cells. Top-left cell anchors multi-cell fixtures.",
    "masks":"bank/verge: add N=1 E=2 S=4 W=8 for edges against land/grass. Inner corners NW,NE,SE,SW.",
    "variants":"wall 0 run, 1 grille, 2/3 left/right ends. gallery_eave 0/1/2 left/run/right; 3 upright junction. rail and stair 0/1/2 left/run/right.",
    "tiles":key,
}
(ART/"yu_garden_courts.json").write_text(json.dumps(metadata,ensure_ascii=False,indent=2)+"\n")
