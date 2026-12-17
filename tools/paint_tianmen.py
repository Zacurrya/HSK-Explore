"""Paint native 32 px gameplay modules and the mountainside, not the cinematic.
Run `python tools/paint_tianmen.py --write` explicitly at the project root.
"""
import json
from math import cos, sin
from pathlib import Path
from random import Random
import sys
from PIL import Image, ImageDraw

ART = Path("assets/art")
TILES = ART / "tilesets"
PROPS = ART / "props/zhangjiajie"
VIEWS = ART / "backgrounds/zhangjiajie"
rng = Random(777431)
n, pick = rng.randint, rng.choice
ROCK = ["#172438","#24374b","#354660","#48556b","#5c6375","#797a80","#99918b","#b9a491","#efd498"]
LEAF = ["#112738","#163842","#155048","#266a50","#488648","#75a442","#a8c34e","#edd96e"]
RED = ["#321e2e","#512733","#713237","#9a4337","#c76444","#e28d5f","#ffd888"]
STONE = ["#363446","#504e5a","#716873","#867c7c","#a49990","#bbae9c","#d9cab2","#f0dfbc"]

def rect(d, x, y, w, h, color):
    d.rectangle((x, y, x+w-1, y+h-1), color)

def steps(d, count, variant):
    # One highlight per actual tread. Hard shadow under the lip on steeper flights.
    for i in range(count):
        a, b = i*32//count, (i+1)*32//count
        s = 1 if (variant+i)%7 == 2 else 0
        rect(d, 0, a, 32, b-a, STONE[3+s])
        rect(d, 0, a, 32, 2, STONE[5+s])
        rect(d, 0, a+1, 32, 1, STONE[6+s])
        rect(d, 0, b-1, 32, 1, STONE[2+s])
        if variant in (1, 3):
            x = (13*i + 7*variant) % 32
            rect(d, x, a, 1, b-a-1, STONE[2])
            rect(d, x+1, a, 1, 2, STONE[6])
        for _ in range(5):
            y = n(a,b-1)
            rect(d,n(0,31),y,n(1,5),1,STONE[n(4,7) if y-a<2 else n(2,4)])

def flagstones(d, variant):
    rect(d, 0, 0, 32, 32, STONE[1])
    for y in [0,16]:
        for x in range(-16 if y==16 else 0,32,32):
            a = n(3,4) if variant<4 else n(2,3)
            rect(d,x,y,31,15,STONE[a])
            rect(d,x,y,30,1,STONE[a+1])
            rect(d,x,y,1,14,STONE[a+1])
            for _ in range(20):
                rect(d,x+n(1,29),y+n(1,14),n(1,2),1,STONE[a+pick([-1,0,0,1])])

def ribbon(d, x, y):
    for i in [-1,1]:
        end = (x+i*n(2,4), y+n(8,16))
        d.line((x,y,*end),"#682438",3)
        d.line((x,y,*end),pick(["#f7402e","#e63427","#ff8244"]),2)
        rect(d,end[0]-1,end[1]-2,2,1,"#ffd667")
    rect(d,x-2,y,5,3,"#df3429")
    rect(d,x-2,y,3,1,"#ffbc68")

def post(d, x, y):
    for a,b,w,h,c in [(-4,0,9,28,0),(-3,2,7,25,2),(-1,2,4,25,3),(2,1,1,24,4),
                      (-5,-4,11,7,0),(-4,-3,9,5,3),(-4,-3,9,2,5),(-2,-3,5,1,6),
                      (-4,5,9,2,1),(-4,5,9,1,4),(-3,22,7,1,4)]:
        rect(d,x+a,y+b,w,h,RED[c])

def rail(d, v):
    if v < 4:  # Vertical left and right, post and connection.
        x = 23 if v%2==0 else 8
        rect(d,x-8,0,16,32,STONE[1])
        rect(d,x-7,0,14,32,STONE[4])
        rect(d,x-7,0,2,32,STONE[6])
        rect(d,x+4,0,4,32,STONE[2])
        for i,c in enumerate([0,1,2,4,5,4,2,1,0]):
            rect(d,x+i-4,0,1,32,RED[c])
        if v >= 2:
            post(d,x,5)
    else:  # Horizontal span, cap, intermediate post, wish ties.
        for y in [11,25]:
            for i,c in enumerate([0,5,4,3,2,0]):
                rect(d,0,y+i,32,1,RED[c])
        if v in (5,6,7):
            post(d,6 if v!=6 else 26,5)
        if v==7:
            for k in [12,20,25]:
                ribbon(d,k,11)

def stone(d,x,y,r,wet=False):
    tint = n(2,4)
    d.polygon([(x-r,y),(x-r*2//3,y-r//2),(x+r//3,y-r*3//5),
               (x+r,y-r//5),(x+r*4//5,y+r//3),(x-r//2,y+r//3)],ROCK[tint-1])
    d.polygon([(x-r+1,y),(x-r*2//3,y-r//2),(x+r//3,y-r*3//5),(x+r-2,y-r//5),
               (x+r//4,y),(x-r//2,y+r//9)],ROCK[tint+1])
    d.line((x-r*2//3,y-r//2,x+r//3,y-r*3//5),ROCK[tint+2],2)
    if wet:
        d.line((x-r,y+r//3,x+r,y+r//3),"#86cbc1",1)
        rect(d,x-r//2,y+r//3+2,r,1,"#33898c")

def tuft(d,x,y,k=1):
    for _ in range(8):
        u=x+n(-9,9)*k
        v=y-n(5,14)*k
        d.line((x,y,u,v),LEAF[n(2,5)],k+1)
        rect(d,u,v,k+1,2,LEAF[n(5,7)])

def leaves(d,x,y,r,lit):
    # Irregular layered spurs. Highlights cluster on the upper, sunward edges.
    shade = 1 if lit else 0
    for _ in range(7):
        u, v = x+n(-r,r), y+n(-r//2,r//2)
        a = n(max(2,r//3),r)
        d.ellipse((u-a,v-a//2,u+a,v+a//2),LEAF[shade])
        for j in range(3*a):
            dx, dy = n(-a,a), n(-a//2,a//2)
            if abs(dx)+abs(dy)>a*1.23:
                continue
            c = max(1,min(6, int(2.4+shade+(-dy+.22*dx)*3/a+n(-1,1))))
            rect(d,u+dx,v+dy,n(1,6),n(1,3),LEAF[c])
            if c>=3 and n(0,1):
                rect(d,u+dx+1,v+dy-1,n(1,3),1,LEAF[c+1])

def spurs(d,x,y,w,h,light):
    # Long, tilted fissures in the grey limestone, in receding value groups.
    tilt = n(-w//3,w//3)
    ridges = [0]
    while ridges[-1]<w:
        ridges.append(min(w,ridges[-1]+n(9,34)))
    for i,(a,b) in enumerate(zip(ridges,ridges[1:])):
        shade = min(7, max(1, int((a/w)*4)+light+n(-1,1)))
        offset = int((a/w-.5)**2*h*.65) + n(-18,14)
        levels = [offset]
        while levels[-1]<h+30:
            levels.append(levels[-1]+n(16,79))
        x0, x1 = x+a, x+b
        for last,cur in zip(levels,levels[1:]):
            u, v = x0+tilt*last//h, x0+tilt*cur//h
            r = x1-x0
            c = max(1,min(7,shade+n(-1,1)))
            d.polygon([(u-2,y+last),(u+r+3,y+last-7),(v+r+3,y+cur),(v-1,y+cur+9)],ROCK[c])
            d.line((u,y+last,v,y+cur),ROCK[max(0,c-2)],n(1,4))
            d.line((u,y+last,u+r,y+last-6),ROCK[c+1],2)
            d.line((u+r-2,y+last,v+r-2,y+cur),ROCK[c+1],n(1,3))
            for _ in range((cur-last)*r//26):
                t=n(last,cur)
                rect(d,x0+n(0,r)+tilt*t//h,y+t,n(1,3),n(1,8),ROCK[c+pick([-1,0,0,1])])
        if n(0,2)==1:
            leaves(d,x0,y+offset,n(8,19),light>=2)

def mural():
    # Paint into one coordinate space, then serialize as mobile-sized scene layers.
    rng.seed(133117)
    w,h = 1280,6400
    art = Image.new("RGB",(w,h),ROCK[1])
    d = ImageDraw.Draw(art)
    for y in range(0,h,70):
        for x in range(-64,w,72):
            if 572<x<700:
                continue
            c = 2 if x<600 else 1
            spurs(d,x,y+n(-54,0),n(88,154),n(108,255),c)
        for side in [-1,1]:
            # Vary the forest line/rock balance from wet lowland to cloud and scree.
            density = 0.74 + 0.4*sin(y/102 + side) + 0.28*cos(y/37) + .4*y/h
            if y<510:
                density *= .1
            for _ in range(int(15*density)):
                x = 640 + side*n(101,660)
                leaves(d,x,y+n(-45,60),n(14,44),side<0 and n(0,3)>0 or n(0,4)==0)
    for side in [-1,1]:
        # Undercut rock, leafy gullies and red cliff flowers. Avoid a second
        # vertical pattern that would run in parallel with the steps.
        for y in range(335,h,31):
            x = 640 + side*n(109,139)
            r=n(16,42)
            if n(0,6)<2:
                spurs(d,x-r,y,2*r,n(47,88),1)
            if n(0,6)<4:
                leaves(d,x+side*21,y,r,side<0)
                for _ in range(5):
                    if n(0,6)==0:
                        xx=x+n(-20,20)
                        yy=y+n(-10,10)
                        for j in range(n(2,7)):
                            a=xx+n(-5,5)
                            b=yy+n(-5,5)
                            rect(d,a,b,n(2,4),3,pick(["#da6043","#bb3650","#c64247"]))
                            rect(d,a,b,2,1,"#fda954")
    # Thin low cloud in three rises, varying side and altitude.
    fog = Image.new("RGBA",(w,h))
    mist = ImageDraw.Draw(fog)
    for x,y in [(345,1630),(881,2950),(450,3815),(1001,4920)]:
        for i in range(230):
            dx=n(-370,370)
            dy=n(-56,65)-dx//6
            r=n(10,82)
            mist.ellipse((x+dx-r,y+dy-r//2,x+dx+r,y+dy+r//2),(165,210,220,n(43,80)))
    art.paste(fog,mask=fog.getchannel("A"))
    for i in range(4):
        art.crop((0,i*1600,w,(i+1)*1600)).save(VIEWS/f"tianmen_crags_{i}.png",optimize=True)

def atlas():
    sheet = Image.new("RGBA",(256,256))
    rows = [
        "Eight shallow treads, four variants; last four weathered in shade",
        "Five steeper treads; shadowed nosings",
        "Seven treads at the cave threshold",
        "Flagstones; four warm and four cool variants",
        "W and E rail, W and E stanchion, cross rail, W and E caps, red ties",
        "Exposed N E S W and NW NE SW SE outer corners",
        "NW NE SW SE inner corners and four parapet footings",
        "Ferns and mossy rock outcrops on transparent edges"
    ]
    for j in range(8):
        for i in range(8):
            cell=Image.new("RGBA",(32,32))
            d=ImageDraw.Draw(cell)
            if j < 3:
                steps(d,[8,5,7][j],i)
                if i>=4:
                    tint = Image.new("RGBA",(32,32),(26,47,79,47))
                    cell = Image.alpha_composite(cell,tint)
            elif j==3: flagstones(d,i)
            elif j==4: rail(d,i)
            elif j==5:
                for edge in [[0],[1],[2],[3],[0,3],[0,1],[2,3],[2,1]][i]:
                    for k,c in enumerate([0,2,5,3]):
                        if edge%2: rect(d,k if edge==3 else 31-k,0,1,32,STONE[c])
                        else: rect(d,0,k if edge==0 else 31-k,32,1,STONE[c])
            elif j==6:
                if i<4:
                    for k,c in enumerate([3,5,2,0]):
                        size=4-k
                        rect(d,0 if i%2==0 else 32-size,0 if i<2 else 32-size,size,size,STONE[c])
                else:
                    flagstones(d,i)
                    for k in range(3):
                        y = 9*k+2
                        rect(d,0,y,32,9,ROCK[0])
                        for x in range(-10 if k==1 else 0,32,32):
                            c=n(1,2)
                            rect(d,x,y,31,8,ROCK[c])
                            rect(d,x,y,31,1,ROCK[c+1])
                            for pos in range(6):
                                rect(d,x+n(0,29),y+n(1,7),n(1,3),1,ROCK[c+pick([-1,1])])
                    rect(d,0,0,32,2,ROCK[1])
                    rect(d,0,28,32,4,ROCK[0])
            else:
                stone(d,16,22,n(10,15))
                tuft(d,n(9,20),23)
            assert cell.getbbox() and (j>=4 or cell.getchannel("A").getextrema()==(255,255))
            sheet.paste(cell,(32*i,32*j))
    sheet.save(TILES/"tianmen.png")
    (TILES/"tianmen_index.json").write_text(json.dumps({
        "columns":8,"rows":8,"tile_size":32,"spacing":0,"margin":0,"rows_by_index":rows
    },indent=2)+"\n")
    lines=['[gd_resource type="TileSet" format=3]','',
           '[ext_resource type="Texture2D" path="res://assets/art/tilesets/tianmen.png" id="1"]','',
           '[sub_resource type="TileSetAtlasSource" id="Stairs"]',
           'texture = ExtResource("1")','texture_region_size = Vector2i(32, 32)']
    for j in range(8):
        for i in range(8):
            lines.append(f"{i}:{j}/0 = 0")
            if j<3:
                lines.append(f"{i}:{j}/0/custom_data_0 = {[8,5,7][j]}")
    lines += ['','[resource]','tile_size = Vector2i(32, 32)',
              'custom_data_layer_0/name = "risers"','custom_data_layer_0/type = 2',
              'sources/0 = SubResource("Stairs")']
    Path("assets/tilesets/tianmen.tres").write_text("\n".join(lines)+"\n")

def riverbanks():
    """A winding edge around the existing bridge planks, ford and walking tiles."""
    for side in [1,-1]:
        bank=Image.new("RGBA",(256,336))
        d=ImageDraw.Draw(bank)
        # Each list runs down the shore from below the timber crossing.
        points=([(159,0),(151,59),(164,78),(142,114),(108,132),(86,142),
                 (100,184),(95,237),(74,270),(114,332)] if side>0 else
                [(167,0),(140,74),(137,88),(63,114),(71,153),(85,221),
                 (115,235),(127,278),(108,336)])
        edge=[]
        for (x0,y0),(x1,y1) in zip(points,points[1:]):
            for y in range(y0,y1):
                x=x0+(x1-x0)*(y-y0)//(y1-y0)
                edge.append(x+int(4*sin(y/5)+3*sin(y/9))+n(-1,1))
        edge.extend([edge[-1]]*(336-len(edge)))
        for y,x in enumerate(edge):
            # Only a thin waterline; the rest sits under the legacy path tiles.
            depth=n(10,17)
            thick=n(63,75)
            d.line((x-thick*side,y,x+side*depth,y),pick(["#317e7f","#348789","#318385"]))
            d.line((x-thick*side,y,x+side*n(3,9),y),"#2f6670")
            d.line((x-thick*side,y,x,y),LEAF[pick([0,1,1,1])])
            if n(0,4)==1:
                rect(d,x+n(10,26)*side,y,n(3,15),1,pick(["#83d1c9","#5ca9af"]))
        for y in range(0,336,7):
            x=edge[y]
            for i in range(3):
                a=x+side*n(-30,13)
                b=y+n(-3,8)
                stone(d,a,b,n(4,18),side*(a-x)>-2)
                if n(0,2)==0:tuft(d,a,b)
            if y%14==0:
                leaves(d,x-side*n(34,60),y,n(15,31),True)
        # Four small, editable sprites. No cliff texture crosses the walkable path.
        for part in range(2):
            k = part if side>0 else part+2
            bank.crop((0,part*168,256,(part+1)*168)).save(PROPS/f"golden_whip_bank_{k}.png")

def details():
    state=rng.getstate()
    riverbanks()
    rng.setstate(state)
    flag = Image.new("RGBA",(96,77))
    d = ImageDraw.Draw(flag)
    for x in [10,84]:
        rect(d,x-3,10,7,66,RED[0])
        rect(d,x-2,10,4,65,RED[2])
        rect(d,x,10,2,61,RED[4])
        post(d,x,8)
    for y in [20,43]:
        d.line((9,y,85,y),RED[1],4)
        d.line((9,y-2,85,y-2),RED[5],1)
        for x in range(14,83,5):
            ribbon(d,x,y-1)
    flag.save(PROPS/"tianmen_wishes.png")
    tablet = Image.new("RGBA",(56,61))
    d = ImageDraw.Draw(tablet)
    for x in [6,44]:
        rect(d,x,25,6,36,RED[0])
        rect(d,x+1,25,4,34,RED[2])
        rect(d,x+1,25,1,35,RED[4])
    for k,c in enumerate([RED[0],RED[2],RED[4],RED[5],RED[2],ROCK[0]]):
        rect(d,k,k,56-k*2,42-k*2,c)
    rect(d,3,2,50,1,RED[6])
    for x in [5,48]:
        for y in [5,34]:
            rect(d,x,y,3,3,RED[4])
            rect(d,x,y,2,1,RED[6])
    tablet.save(PROPS/"tianmen_tablet.png")
    for j in range(2):
        spur=Image.new("RGBA",(288,120))
        d=ImageDraw.Draw(spur)
        for x in range(-16,298,12):
            y=n(52,73)
            leaves(d,x,y,n(11,28),j==1 and n(0,1))
        spur.save(PROPS/f"tianmen_ledge_{j}.png")

if __name__=="__main__":
    if "--write" not in sys.argv:
        raise SystemExit("Pass --write to repaint the Tianmen atlas and scenery.")
    atlas()
    details()
    mural()
