"""Offline native pixel recipe. Run from repo root; no fetched art, runtime drawing or font dependencies."""
import json
from math import cos, pi, sin
from pathlib import Path
from random import Random

from PIL import Image, ImageDraw

ART = Path("assets/art")
PROPS = ART / "props/wuhan"
PROPS.mkdir(exist_ok=True)
INK, PLUM, RED, ROSE = "#332138", "#572637", "#a83f32", "#dc6441"
GOLD, LEMON, PAPER = "#e6a74e", "#ffdb87", "#fff1c2"
JADE, TEAL, AQUA = "#224652", "#347176", "#6aa795"
WOOD, TAN, COFFEE = "#ae663e", "#de9657", "#733c31"
MOSS, LEAF, LIME = "#295551", "#528553", "#a1b952"
METAL, GLASS, ICE = "#43526a", "#6397a5", "#cde6d5"
R = Random(2707)


def start(w, h, bg=None):
    global art, d
    art = Image.new("RGBA", (w, h), bg)
    d = ImageDraw.Draw(art)


def save(name):
    art.save(PROPS / (name + ".png"), optimize=True)


def box(x, y, w, h, c, edge=None):
    d.rectangle((x, y, x+w-1, y+h-1), fill=c, outline=edge)


def oval(x, y, w, h, c, edge=None):
    d.ellipse((x, y, x+w-1, y+h-1), fill=c, outline=edge)


def line(points, c, w=1):
    d.line(points, fill=c, width=w)


def poly(points, c, edge=None):
    d.polygon(points, fill=c, outline=edge)


def gradient(x, y, width, height, colors):
    for h in range(height):
        box(x, y+h, width, 1, colors[(h*len(colors))//height])


def frame(x, y, w, h, inner=PLUM):
    box(x, y, w, h, WOOD, INK)
    box(x+1, y+1, w-2, 2, TAN)
    box(x+1, y+h-3, w-2, 2, COFFEE)
    box(x+3, y+3, w-6, h-6, inner, GOLD)
    for i in (x+5, x+w-8):
        for j in (y+5, y+h-8):
            box(i, j, 3, 3, LEMON, GOLD)


def scrollwork(x, y, w, c=GOLD):
    for i in range(x, x+w-7, 8):
        line([(i, y+3), (i, y), (i+6, y), (i+6, y+5), (i+2, y+5), (i+2, y+2), (i+4, y+2)], c)


def blossom(x, y, c):
    for dx, dy in ((0, -2), (-2, 0), (2, 0), (0, 2)):
        oval(x+dx-1, y+dy-1, 3, 3, c)
    box(x, y, 1, 1, LEMON)


def leaves(x, y, w, h, flowers=True):
    oval(x, y+4, w, h-4, MOSS, JADE)
    for i in range(w*h//9):
        a, b = R.random()*2*pi, R.random()**.5
        ax = int(x+w/2+b*cos(a)*(w-5)/2)
        ay = int(y+h/2+b*sin(a)*(h-6)/2)
        c = R.choice([JADE, MOSS, LEAF] if ay > y+h*.64 else [MOSS, LEAF, LIME, LEAF])
        line([(ax-1, ay), (ax+1, ay-1)], c, 2)
        if i%6 == 0 and ay < y+h*.5:
            box(ax, ay-1, 2, 1, "#c4cf67")
    if flowers:
        for i in range(w//10):
            blossom(x+4+i*9, y+R.randint(4, h-6), R.choice(["#fb8676", "#fbb290", PAPER]))


def pillar(x, y, h):
    box(x, y, 16, h, PLUM, INK)
    for offset, width, c in ((2, 10, RED), (4, 3, ROSE), (7, 2, "#c44a36")):
        box(x+offset, y, width, h, c)
    for j in (y, y+5, y+h-10, y+h-5):
        box(x-2, j, 20, 5, GOLD, PLUM)
        box(x, j+1, 12, 1, LEMON)


def terrain():
    names = []
    bank = Image.new("RGBA", (8*32, 8*32))
    def add(name, opaque=True):
        i = len(names)
        assert art.size == (32, 32)
        assert not opaque or art.getchannel("A").getextrema() == (255, 255)
        bank.paste(art, (i%8*32, i//8*32))
        names.append(name)
    for fam, base, shadow, hi in [
        ("honey", "#bb7551", "#9c583e", "#cf8962"), ("cedar", "#945043", "#773a36", "#b86a4a"),
        ("teak", "#a86446", "#824531", "#bb7750"), ("sand", "#c38a60", "#a16b4b", "#d89c6a")
    ]:
        for n in range(2):
            start(32, 32, base)
            for i in range(0, 32, 8):
                box(0, i, 32, 1, shadow)
                box(0, i+1, 32, 1, hi)
                if (i//8+n)%3 == 0:
                    box((n*11+i)%30, i, 1, 8, shadow)
                for _ in range(4):
                    box(R.randrange(30), i+R.randrange(2,8), R.randrange(2,10), 1, R.choice((base, hi)))
            add(fam+str(n))
    for fam, base, shade, hi in [
        ("ivory", "#e4cdaa", "#c7aa92", "#f1dfbf"), ("blue", "#90adb1", "#7a909e", "#b9cfcb"),
        ("terracotta", "#c29273", "#ad775f", "#dfac87"), ("granite", "#aaa698", "#928f8c", "#c5beae")]:
        for n in range(2):
            start(32, 32, base)
            for y in [0,16]:
                box(0, y, 32, 1, shade)
                box(0, y+1, 32, 1, hi)
                box(y, y, 1, 16, shade)
                box(y+1, y+1, 1, 15, hi)
            for _ in range(15):
                box(R.randrange(31), R.randrange(31), R.randint(1,4), 1, R.choice([hi, base]))
            add(fam+str(n))
    for name, fill, mid in [("vermillion", "#812f38", "#903c3d"), ("kingfisher", JADE, "#2a555d"), ("ink", "#353245", "#413b50"), ("cinnabar", "#904a3d", "#9f5840")]:
        for edge in (False, True):
            start(32, 32, fill)
            for i in [0, 16]:
                for j in [0,16]:
                    poly([(i+8, j), (i+15, j+8), (i+8, j+15), (i, j+8)], mid)
                    box(i+7, j+7, 3, 3, fill)
            if edge:
                for i in [0,5]:
                    box(0, i, 32, 1, GOLD)
                box(0,1,32,4,fill)
                box(14,2,4,2,LEMON)
            add(name + ("_border" if edge else "_rug"))
    for n in range(2):
        start(32, 32, "#605b68")
        for i in range(40):
            box(R.randrange(32), R.randrange(32), 2, 1, R.choice(["#56515f", "#716673"]))
        if n: box(0, 15, 24, 2, "#ffdeb0")
        add(("asphalt", "asphalt_dash")[n])
    for n in range(2):
        start(32, 32, "#598552")
        for i in range(54):
            x, y = R.randrange(32), R.randrange(32)
            line([(x-1,y-1), (x,y), (x+1,y-2)], R.choice([MOSS, LIME, LEAF]))
        if n: blossom(16,14,LEMON)
        add(("grass", "flower")[n])
    start(32, 32, JADE)
    for i in (1, 9, 17, 25):
        box(i, 0, 6, 32, TEAL)
        box(i+1, 0, 2, 32, AQUA)
    for i in (5, 20): box(0, i, 32, 1, JADE)
    add("glazed_roof")
    start(32, 32, PLUM)
    for i in range(0,32,8):
        box(i,0,3,32,RED)
    for i in (0,8,22,30): box(0,i,32,2,GOLD)
    scrollwork(0, 13, 32)
    add("gallery_beam")
    start(32, 32, INK)
    pillar(8, 0, 32)
    add("gallery_post")
    start(32, 32, "#354259")
    for i in (0,16): box(i+1, 2, 13, 28, "#456078")
    add("glass_spandrel")
    for c in (PLUM, TEAL):
        for side in (False, True):
            start(32, 32)
            for x,w,col in [(0,1,c), (1,1,GOLD), (2,5,c), (7,1,LEMON), (8,1,c)]:
                if side: box(x+11,0,w,32,col)
                else: box(0,x+11,32,w,col)
            add(("east_west_" if not side else "north_south_")+("red" if c==PLUM else "teal"), False)
    for n in range(4):
        start(32,32)
        x,y = 16,16
        def pt(u,v):
            for i in range(n): u,v = -v,u
            return x+u,y+v
        for j, c in [(0,INK),(-1,GOLD),(-2,LEMON)]:
            line([pt(-7,j+4), pt(0,j-3), pt(7,j+4)], c, 2)
        add(("north", "east","south","west")[n], False)
    # An additional three rows. Leave the original 40 tile IDs alone.
    # Paired finishes: covered lane, old brick, gallery terrazzo and the old wharf.
    for family, base, dark, light in [
        ("basalt", "#736767", "#60505b", "#938078"),
        ("pomegranate", "#ae6d53", "#8e5145", "#ce8461"),
        ("lagoon", "#538384", "#456978", "#7aa195"),
        ("almond", "#d3b48f", "#b19379", "#efd0a8")]:
        for version in range(2):
            start(32, 32, base)
            for row in range(4):
                y = row*8
                box(0, y, 32, 1, dark)
                for col in range(-1, 3):
                    x = col*16 + (row%2)*8
                    box(x, y, 1, 8, dark)
                    box(x+1, y+1, 14, 1, light)
                    box(x+1, y+2, 1, 3, light)
                    if (row+col+version)%3==0:
                        box(x+8, y+5, 3, 1, light)
            add(family+str(version))
    # Cuttable rugs and stone borders. A 4-bit mask selects every turn, end
    # and continuous stretch (N E S W); the gold line follows the open side.
    for mask in range(16):
        start(32, 32, "#784040")
        for row in range(0,32,8):
            for col in range(0,32,8):
                poly([(col+3,row),(col+7,row+4),(col+3,row+7),(col,row+4)],"#894a43")
        for side in range(4):
            if mask & (1<<side):
                for y,c in enumerate((PLUM,"#af673e",LEMON,GOLD,PLUM,PLUM,GOLD)):
                    box(0,y,32,1,c)
                for x in (2, 14, 26):
                    box(x,4,4,2,TAN)
            # Rotate N into W so E will be placed across the top next.
            art.paste(art.transpose(Image.Transpose.ROTATE_90))
        add("wharf_border_%02d"%mask)
    assert len(names) == 64
    bank.save(ART/"tilesets/wuhan_galleries.png")
    (ART/"tilesets/wuhan_galleries.json").write_text(json.dumps(
        {"tile_size":32, "columns":8, "margin":0, "separation":0, "tiles":names},indent=2)+"\n")
    cells = "".join(f"{i%8}:{i//8}/0 = 0\n" for i in range(len(names)))
    Path("assets/tilesets/wuhan_galleries.tres").write_text(
        '[gd_resource type="TileSet" format=3]\n\n'
        '[ext_resource type="Texture2D" path="res://assets/art/tilesets/wuhan_galleries.png" id="Gallery"]\n\n'
        '[sub_resource type="TileSetAtlasSource" id="Atlas"]\ntexture = ExtResource("Gallery")\n'
        'texture_region_size = Vector2i(32, 32)\n'+cells+'\n[resource]\ntile_size = Vector2i(32, 32)\nsources/0 = SubResource("Atlas")\n')


def river(x, y, w, h, bridge=True):
    gradient(x,y,w,h,["#86beca","#a0ced1","#b0dbcc","#d3e0c3","#ffdeac"])
    oval(x+w*2//3,y+h//6,h//3,h//3,LEMON,PAPER)
    for i in range(w//22):
        a, b = R.randrange(w-30), R.randrange(max(1,h//4))
        for j in range(4): box(x+a+j*6, y+5+b-j%3, 10, 2, "#fff0ce")
    horizon = y+h*2//3
    for k, col in enumerate(("#80afb4","#628e9c")):
        for i in range(0,w,8):
            hh = int(h*(.13+.07*cos(2*pi*i/w)+R.random()*.18))//(1+k)
            box(x+i, horizon-hh, 8, hh+1, col)
            for a in range(0,hh,5):
                if R.random()<.6: box(x+i+3,horizon-hh+a,3,1,"#9ac5c4")
    gradient(x, horizon+1, w, h-(horizon+1-y), ["#87babb", "#6ca4ad", "#5a94a3"])
    for i in range(w*h//100):
        a = R.randrange(w-8)
        b = R.randint(horizon+2,y+h-2)
        box(x+a,b,R.randint(2,8),1,R.choice([ICE,"#8fbfc1","#477f91"]))
    if bridge:
        yy = horizon - h//8
        for i in range(0,w-12,12):
            line([(x+i,yy+8),(x+i+6,yy),(x+i+12,yy+8)], METAL,2)
        box(x,yy,w,2,METAL)
        box(x,yy+8,w,3,JADE)
        for i in range(12,w-12,96):
            box(x+i,yy+11,9,h//8+4,METAL)
            box(x+i,yy+11,3,h//8+4,"#73939d")
        if h>90:
            for i in range(0,w-24,24):
                box(x+i,yy-4,1,4,METAL)
                box(x+i,yy-4,3,1,LEMON)


def crane(x, y):
    # Two trailing legs, wing tips, lifted head and a single scarlet crown.
    for j in [0,3]:
        line([(x-6,y+2+j),(x-34,y+6+j),(x-39,y+5+j)],INK)
    wing=[(-12,0),(-16,-5),(-34,-9),(-25,-10),(-36,-14),(-28,-14),(-36,-19),
          (-26,-17),(-32,-22),(-16,-20),(-6,-15),(1,-2)]
    poly([(x+i,y+j) for i,j in wing],PAPER,JADE)
    for j in range(4): line([(x-28+j,y-18+j*3),(x-12,y-10+j*2)],TEAL)
    oval(x-14,y-3,21,11,PAPER, JADE)
    line([(x+4,y+2),(x+10,y+1),(x+16,y-11),(x+22,y-11)],INK,5)
    line([(x+2,y+3),(x+11,y+2),(x+17,y-10),(x+22,y-10)],PAPER,3)
    oval(x+15,y-14,10,7,PAPER,INK)
    box(x+17,y-14,5,2,RED)
    box(x+21,y-12,2,2,INK)
    poly([(x+24,y-11),(x+35,y-10),(x+24,y-9)], GOLD)
    poly([(x-10,y+5),(x+1,y+3),(x-5,y+14),(x-19,y+20),(x-15,y+14),(x-26,y+17),(x-17,y+8)],PAPER,JADE)


def tower():
    start(192,64,INK)
    river(0,4,192,60,False)
    for i in range(0,192,48):
        for k in (0,9,38,47): box(i+k,4,1,57,COFFEE)
        for k in (12,45,53): box(i,k,48,2,COFFEE)
        box(i,0,48,5,RED,INK)
        box(i,58,48,6,WOOD,PLUM)
        pillar(i-3,0,64)
    save("river_windows")
    start(64,32)
    for i in range(0,64,16):
        box(i+2,0,6,32,RED,INK)
        box(i+3,1,2,29,ROSE)
    for i in (3,21):
        box(0,i,64,7,RED,PLUM)
        box(0,i+1,64,1,TAN)
    for i in [0,54]:
        box(i,0,10,32,PLUM,INK)
        box(i,0,10,4,GOLD,PLUM)
    save("cinnabar_rail")
    start(32,64)
    box(15,0,2,10,PLUM)
    oval(2,9,28,35,RED,PLUM)
    oval(6,9,20,35,ROSE,PLUM)
    oval(11,9,10,35,GOLD,RED)
    for i in (8,41):box(8,i,16,5,GOLD,PLUM)
    for i in (13,15,17):box(i,46,2,10+i%3,ROSE)
    box(13,49,6,2,LEMON)
    save("lantern")
    start(64,96)
    box(2,84,60,11,INK)
    frame(3,67,58,24)
    scrollwork(8,76,48)
    box(8,5,48,65,PLUM,INK)
    for i in [17,31,45]:
        box(i,7,2,58,WOOD)
        for k in (11,25,39,53):
            line([(i-7,k+7),(i,k),(i+7,k+7),(i,k+14),(i-7,k+7)], TAN)
    pillar(1,1,72)
    pillar(47,1,72)
    frame(0,0,64,11)
    save("rosewood_screen")
    for i in range(1,6):
        start(128,104)
        frame(1,81,126,22)
        scrollwork(8,89,112)
        frame(4,0,120,86,TEAL)
        x,y=13,9
        river(x,y,102,68,i==5)
        if i==1:
            crane(66,47)
        if i==2:
            for k in range(3):
                a=66
                b=50-k*11
                box(a-18+k*3,b,36-k*6,20,RED,PLUM)
                for j in range(-13+3*k,16-3*k,7): box(a+j,b,4,10,GOLD,COFFEE)
                w=32-k*4
                poly([(a-w,b-7),(a-w+5,b-4),(a-10,b-8),(a,b-15),(a+10,b-8),(a+w-5,b-4),(a+w,b-7),(a+w-6,b),(a-w+6,b)],JADE,INK)
                box(a-w+5,b,2*w-10,2,GOLD)
            for k in [14,94]:
                box(k,12,18,58,INK,GOLD)
                for j in range(7):
                    for a in range(3):
                        box(k+R.randint(4,7),17+j*7+a*2,R.randint(3,8),1,GOLD)
        if i==3:
            oval(65,15,19,19,PAPER)
            for x,y,c in [(34,51,TEAL),(87,42,RED)]:
                poly([(x-13,74),(x-9,y+2),(x+6,y+1),(x+16,74)],c,INK)
                oval(x-6,y-13,13,17,TAN,COFFEE)
                box(x-7,y-15,15,6,INK)
                box(x-4,y-18,9,4,INK)
                box(x-7,y-12,2,17,INK)
                box(x+1,y-6,2,1,INK)
                line([(x-1,y),(x+3,y+13),(x+7,y-1)],INK,3)
                line([(x-4,y+4),(x+5,y+11),(x+9,y+4)],PAPER,2)
                line([(x-8,y+6),(x-3,y+13),(x+12,y+8)],GOLD,3)
                box(x+8,y+6,6,9,PAPER,WOOD)
            box(13,71,102,6,TEAL)
        if i==4:
            box(13,9,102,68,"#f8e1b1")
            for x in (31,45,51,96):
                for y in (70,58,46,34,22):
                    x2 = x+(y-70)//8
                    line([(x2,y+5),(x2-1,y-6)],TEAL,3)
                    for j in range(4):
                        a=R.randint(-14,14)
                        poly([(x2,y),(x2+a,y-7),(x2+a//2,y-2)],R.choice([MOSS,LEAF,JADE]))
            box(80,59,7,9,RED)
            box(82,61,3,5,LEMON,RED)
        frame(0,78,128,9)
        save("gallery_%02d"%i)
    for n in range(4):
        # Distinct wood and glass stair pairs. Marker sits on the near apron.
        up = not n%2
        start(96,80)
        side = COFFEE if n<2 else METAL
        box(0,0,96,80,INK)
        for i in range(9):
            k=i if up else 8-i
            y = i*8+4
            body = [WOOD,TAN,GOLD] if n<2 else [GLASS,ICE,PAPER]
            box(10,y,76,6,body[min(2,k//4)])
            box(11,y,74,1,LEMON if n<2 else PAPER)
            box(11,y+5,74,2,side)
        for x in (1,84):
            box(x,0,11,80,side,INK)
            box(x+2,0,3,74,ROSE if n<2 else AQUA)
            for y in (1,66):
                box(x-1,y,13,12,GOLD if n<2 else ICE,INK)
                box(x+2,y+2,7,3,PAPER)
        for y in (30,46):
            s=1 if up else -1
            line([(38,y+5*s),(48,y-3*s),(58,y+5*s)], INK,5)
            line([(38,y+4*s),(48,y-4*s),(58,y+4*s)], PAPER,2)
        save(["stairs_up","stairs_down","escalator_up","escalator_down"][n])
    start(768,64)
    river(0,0,768,64)
    save("summit_bridge")


def street():
    start(960,208)
    river(0,0,960,208)
    for i in (64,488,712):
        poly([(i,170),(i+63,170),(i+56,178),(i+12,178)],PLUM,INK)
        box(i+16,162,30,8,PAPER,METAL)
        box(i+18,164,20,2,GLASS)
        box(i+41,156,2,8,METAL)
        box(i+42,155,7,4,RED)
        box(i+16,179,32,1,ICE)
    for i in range(0,960,64):
        for j in (178,194): box(i,j,64,5,ICE,METAL)
        box(i,176,7,32,GLASS,METAL)
        box(i-1,174,9,5,ICE,METAL)
        leaves(i,193,64,15,False)
    save("yangtze_bend")
    start(80,160)
    box(36,16,8,130,JADE,INK)
    box(37,18,2,124,AQUA)
    for i in (10,58):
        box(i,18,12,51,RED,INK)
        box(i+2,21,1,45,GOLD)
        box(i+9,21,1,45,GOLD)
        for j in (29,43):oval(i+3,j,6,7,GOLD,LEMON)
        line([(i+6,16),(i+6,5),(40,20)], JADE,3)
        oval(i,0,12,11,PAPER,JADE)
    leaves(1,119,78,39)
    save("riverside_standard")
    start(96,44)
    box(3,26,90,18,METAL,INK)
    for i in range(8,94,7): box(i,29,3,14,GLASS)
    box(0,24,96,6,ICE,METAL)
    leaves(1,0,94,28)
    save("planted_ledge")
    for f,(masonry,sill,trim) in enumerate([
        ("#688798", JADE, ICE), ("#e5ae7c", PLUM, RED), ("#f0cc97", COFFEE, TEAL),
        ("#b3674f", PLUM, "#e9cfa1"), ("#ac9c96", METAL, JADE)]):
        start(160,128)
        box(0,0,160,128,masonry,INK)
        for j in (0,36,118):
            box(0,j,160,8,sill,INK)
            box(0,j+1,160,2,PAPER)
        for i in range(4):
            x = 4+39*i
            for y,h in [(10,25),(53,63)]:
                if f>0:
                    oval(x,y,32,h//2+6,trim,sill)
                    oval(x+3,y+3,26,h//2+4,JADE,sill)
                yy=y+h//4 if f else y
                box(x,yy,32,y+h-yy,masonry,sill)
                box(x+3,yy+1,26,y+h-yy-3,JADE,sill)
                for v in [4,17]:
                    box(x+v,yy+3,10,y+h-yy-6,GLASS)
                    for q in range(0,y+h-yy-10,9):
                        line([(x+v+1,yy+6+q),(x+v+6,yy+2+q)],ICE)
                box(x-1,y+h-2,34,3,PAPER,sill)
            if i%2==f%2: leaves(x,22,32,12)
        for i in range(20):
            col=PAPER if i%2 else trim
            box(i*8,43,8,12,col)
            oval(i*8,49,8,12,col)
            box(i*8,44,8,1,LEMON)
        for i in [0,153]:box(i,43,7,75,masonry,sill)
        save("arcade_%d"%f)
    start(96,64)
    for x in range(0,96,16):
        box(x,0,16,64,METAL,JADE)
        box(x+1,2,13,58,GLASS)
        line([(x+1,15),(x+12,4)],ICE)
        line([(x+3,26),(x+12,17)],ICE,2)
    box(0,46,96,5,ICE,METAL)
    box(0,60,96,4,ICE,METAL)
    save("glazed_edge")
    for f in range(4):
        start(128,96)
        col=[RED,TEAL,"#635483",METAL][f]
        frame(1,0,126,93)
        box(6,4,116,70,JADE)
        for y in [18,35,52]:
            for x in range(9,113,12):
                c=R.choice([ROSE,TAN,AQUA,GOLD,GLASS])
                if f<2:
                    oval(x,y,8,10,c,INK)
                    box(x+1,y+4,6,3,LEMON)
                elif f==2:
                    box(x,y,6,13,c,INK)
                    box(x+1,y+1,4,1,PAPER)
                    box(x+6,y+2,5,11,GOLD,INK)
                else:
                    box(x,y,8,12,INK)
                    box(x+1,y+2,6,7,GLASS)
                    line([(x+1,y+5),(x+4,y+2)],ICE)
            box(5,y+13,118,4,WOOD,INK)
        for x in range(0,128,8):
            c=col if x%16 else PAPER
            box(x,0,8,12,c)
            oval(x,8,8,10,c)
        box(1,67,126,28,col,INK)
        box(1,70,126,2,TAN)
        box(1,87,126,4,PLUM)
        for x in range(4,125,6):box(x,74,2,12,INK)
        for i in range(3):
            x,y = 22+i*40,66
            if f==0:
                oval(x-11,y-6,24,10,WOOD,PAPER)
                for j in range(5): oval(x-10+j*4,y-3,6,5,GOLD,COFFEE)
                poly([(x-11,y+1),(x+11,y+1),(x+6,y+10),(x-5,y+10)],PAPER,INK)
                line([(x+3,y),(x+11,y-15)],TAN,2)
                line([(x+5,y),(x+15,y-14)],TAN,2)
                for j in [-5,0]:line([(x+j,y-8),(x+j+2,y-13),(x+j,y-18)],ICE)
            elif f==1:
                for v in (-7,5):
                    box(x+v-2,y-8,10,16,LEMON,COFFEE)
                    box(x+v-1,y-11,8,4,PAPER,COFFEE)
                    box(x+v,y-6,6,9,ROSE)
            else:
                box(x-12,y-16,24,18,GLASS if f==3 else PAPER,INK)
                box(x-10,y-14,20,9,AQUA if f==3 else TAN)
                box(x-12,y+2,24,3,ICE,METAL)
        save(["noodles","tea","bookshop","phones"][f])
    start(128,64)
    for x in [17,55,95]:
        for y in [2,39]:
            box(x,y,16,23,PLUM,INK)
            box(x+2,y,12,15,ROSE)
    frame(0,10,128,37,TAN)
    for x in [25,62,105]:
        oval(x-11,17,22,18,PAPER,COFFEE)
        oval(x-7,20,14,11,RED)
        for i in range(6): box(R.randrange(x-5,x+4),R.randrange(22,29),3,2,R.choice([LEAF,LEMON,TAN]))
        for i in [0,3]:line([(x+10+i,22),(x+15+i,36)],PLUM)
    save("food_table")
    start(96,48)
    box(0,0,96,47,JADE,INK)
    for x in range(2,94,5):box(x,2,2,43,TEAL)
    for x in (0,12,24,36,48,60,72,84):
        box(x,3,10,42,GLASS,METAL)
        line([(x+1,18),(x+8,11)],ICE)
    box(0,38,96,7,ICE,METAL)
    save("shop_rail")


def overlook():
    # Compressed street below the pair of apertures; the playable deck is full size.
    for side in range(2):
        start(96,128,"#9d8a79")
        for y in range(0,128,7):
            box(0,y,96,1,"#8c7565")
            for x in range((y%2)*6,96,14): box(x,y,1,7,"#8c7565")
        for i in range(3):
            x=i*33-2
            box(x,0,33,60,COFFEE,INK)
            for y in [2,21]:
                for j in [4,17]:
                    box(x+j,y,10,16,JADE,TAN)
                    box(x+j+2,y+2,6,11,GLASS)
                    line([(x+j+2,y+9),(x+j+7,y+3)],ICE)
            box(x+2,42,28,19,JADE,PLUM)
            for j in range(8):
                box(x+j*4,38,4,10,(TEAL if side else RED) if j%2==0 else "#d8ba93")
        for x in range(4,94,17):
            oval(x,102,13,5,PLUM)
            box(x+4,84,3,19,COFFEE)
            leaves(x-3,72,17,22,False)
        for x,y in [(27,61),(54,71),(74,62)]:
            box(x-1,y+4,3,7,PLUM)
            box(x-2,y+3,5,5,AQUA if side else RED)
            oval(x-2,y,5,5,INK)
        box(0,112,96,16,JADE)
        for x in range(0,96,16):
            box(x+2,0,1,116,(55,51,68,115))
        for x in [0,91]:box(x,0,5,128,METAL,INK)
        box(0,118,96,6,ICE,METAL)
        save("overlook_%d"%side)
    start(160,64)
    box(0,16,160,48,TEAL,INK)
    for i in range(0,160,16):
        box(i,24,16,40,METAL,JADE)
        box(i+1,25,14,2,ICE)
        box(i+2,28,10,32,GLASS)
        for y in [30,44]:
            line([(i+2,y+8),(i+10,y)],ICE)
    for i in [1,53,105]:
        leaves(i,1,54,26,False)
        for j in range(4): blossom(i+7+j*13,7+j%2*5,ROSE)
    box(0,21,160,7,ICE,METAL)
    save("winter_garden")


def transfers():
    # Small canopies frame outdoor transfers; do not imply a free-standing escalator on the road.
    for i, color in enumerate((TEAL,"#b25672",RED)):
        start(112,88)
        for x in (7,95):
            box(x,18,10,64,METAL,INK)
            box(x+2,20,2,60,ICE)
            box(x-4,76,18,9,METAL,INK)
            box(x-3,77,16,2,GLASS)
        for y in (10,18):
            box(0,y,112,7,color,INK)
            box(0,y+1,112,2,ICE)
        poly([(0,10),(13,0),(98,0),(111,10)],color,INK)
        for k in range(17,98,9): line([(k,2),(k,9)],JADE)
        box(23,15,66,17,JADE,INK)
        box(25,17,62,13,color,ICE)
        if i==1:
            line([(51,21),(51,20),(60,20),(60,23),(51,26),(51,28),(60,28)],PAPER,2)
        elif i==0:
            line([(43,24),(48,20),(48,22),(69,22),(69,26),(48,26),(48,28),(43,24)],PAPER)
        else:
            line([(46,20),(56,27),(66,20)],PAPER,3)
        save(["road_portal","line_two","river_stop"][i])
    start(224,32)
    for x in range(0,224,16):
        box(x,1,15,18,TEAL,JADE)
        poly([(x+1,2),(x+14,2),(x+1,15)],GLASS)
        box(x,20,15,11,METAL,INK)
        box(x+1,21,12,2,ICE)
    save("plaza_window")
    start(128,64)
    box(0,0,128,55,METAL,INK)
    for i in range(0,128,8):
        box(i,0,5,53,GLASS)
    box(0,8,128,5,ICE,METAL)
    box(0,46,128,6,ICE,METAL)
    leaves(3,27,122,32)
    save("plaza_pots")


if __name__ == "__main__":
    terrain()
    street()
    tower()
    transfers()
    overlook()
