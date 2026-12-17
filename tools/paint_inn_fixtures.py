"""Original 1:1 pixel furniture, window views and modular room finishes.
Explicit offline recipe for build_inn_rooms.py. No project art is modified on load.
"""
from pathlib import Path
import json
import math
import random
from PIL import Image, ImageDraw

ROOT = Path(__file__).resolve().parents[1]
ART = ROOT / "assets/art"
INK = "#242235"
BRASS = "#daa25d"
GOLD = "#ffdc8b"
WALNUT = "#513138"
TERRACOTTA = "#ad6040"
PAPER = "#ffefcf"
TEAL = "#286164"
AZURE = "#456291"
COBALT = "#2a405f"

cells = {}
objects = {}


class Pen:
    def __init__(self, w, h):
        self.im = Image.new("RGBA", (w, h))
        self.d = ImageDraw.Draw(self.im)
        self.rng = random.Random(80706 + w * h)

    def box(self, x, y, w, h, colour, border=None):
        self.d.rectangle((x, y, x+w-1, y+h-1), fill=colour, outline=border)

    def oval(self, x, y, w, h, colour, border=None):
        self.d.ellipse((x, y, x+w-1, y+h-1), fill=colour, outline=border)

    def line(self, colour, *points, width=1):
        self.d.line(points, fill=colour, width=width)

    def poly(self, colour, *points, border=None):
        self.d.polygon(points, fill=colour, outline=border)

    def diamond(self, x, y, size, colour, border=None):
        self.poly(colour, x-size, y, x, y-size, x+size, y, x, y+size, border=border)

    def wood(self, x, y, w, h):
        self.box(x, y, w, h, "#854836", INK)
        self.box(x+2, y+1, w-4, h-3, "#98563b")
        self.box(x+1, y+1, w-2, 1, "#d9915b")
        self.box(x+1, y+h-2, w-2, 1, "#60343a")
        for _ in range(w*h//70):
            self.box(self.rng.randrange(x+1, x+w-5), self.rng.randrange(y+2, y+h-2),
                     self.rng.randrange(1, 5), 1, self.rng.choice(["#b97348","#834733"]))

    def inlay(self, x, y, w, h, colour, trim):
        self.box(x, y, w, h, colour, INK)
        self.box(x+2, y+2, w-4, h-4, None, trim)
        for k in (x+2,x+w-6):
            for j in (y+2,y+h-6):
                self.box(k, j, 4, 4, None, trim)


def prop(name, w, h):
    p = Pen(w,h)
    objects[name] = p.im
    return p


def tiles():
    atlas = Image.new("RGBA", (256,128))

    def put(x,y,name,p):
        cells[name] = (x,y)
        atlas.paste(p.im,(32*x,32*y))

    for col in range(4):
        for row,material in enumerate(("elm","jade","porcelain")):
            p = Pen(32,32)
            rng = random.Random(338+row*7+col)
            if row==0:
                for j in range(4):
                    shade = rng.choice(["#aa7153","#b27a59","#ad7355"])
                    y = j*8
                    p.box(0,y,32,8,"#865642")
                    p.box(0,y+1,32,7,shade)
                    p.box(0,y+1,32,1,"#c78d65")
                    if (j+col)%2==1: p.box(rng.randrange(2,32),y,1,8,"#865642")
                    for _ in range(5):
                        p.box(rng.randrange(28),rng.randrange(y+2,y+7),rng.randrange(1,6),1,
                              rng.choice(["#9e644d","#bd805c"]))
            elif row==1:
                p.box(0,0,32,32,"#56484b")
                p.box(1,1,31,31,("#77635b","#7f685c","#7a665f","#7d665e")[col])
                p.box(1,1,31,1,"#958273")
                p.box(1,1,1,31,"#897266")
                for _ in range(17):
                    p.box(rng.randrange(1,30),rng.randrange(2,31),2,1,rng.choice(["#856f67","#6c5d58"]))
                for x in (0,32):
                    for y in (0,32):
                        p.diamond(x,y,5,TEAL,"#b5946a")
            else:
                p.box(0,0,32,32,"#665852")
                for y in [0,16]:
                    for x in [0,16]:
                        p.box(x+1,y+1,15,15,rng.choice(["#897265","#927966","#8b7666"]))
                        p.box(x+1,y+1,15,1,"#ad9478")
                        for _ in range(8):
                            p.box(x+rng.randrange(1,14),y+rng.randrange(2,15),2,1,"#826d61")
            put(col,row,material+str(col),p)
    for c,key in enumerate(("green","blue","ochre","slate")):
        base,lit,dark = (("#3e6963","#5c8172","#315452"),("#657f91","#80959c","#526678"),
                         ("#bc825d","#d19268","#885945"),("#405069","#6f7c93","#323e57"))[c]
        for y,band in enumerate(("cornice","field","base")):
            p=Pen(32,32)
            p.box(0,0,32,32,base)
            for j in range(0,32,8):
                p.box(j,0,1,32,dark)
                p.box(j+1,0,1,32,lit)
            if y==0:
                p.box(0,0,32,19,WALNUT)
                for j in range(0,32,4):
                    p.box(j,0,1,15,TERRACOTTA)
                for yy,h,t in [(16,2,INK),(19,3,TERRACOTTA),(22,1,BRASS),(23,2,WALNUT),(25,4,dark)]:
                    p.box(0,yy,32,h,t)
            if y==2:
                p.wood(-1,3,34,6)
                p.wood(-1,8,34,24)
                p.inlay(0,8,32,17,"#703c34","#bb7145")
                p.box(0,29,32,3,INK)
            put(c+4,y,key+"_"+band,p)
    for c,edge in enumerate(["n","e","s","w","nw","ne","se","sw"]):
        p=Pen(32,32)
        for d in edge:
            for j,colour in enumerate((INK,WALNUT,TERRACOTTA,BRASS,"#915342",WALNUT,INK,"#19122452","#19122428")):
                i=j if d in "nw" else 31-j
                if d in "ns":p.box(0,i,32,1,colour)
                else:p.box(i,0,1,32,colour)
        put(c,3,"trim_"+edge,p)
    assert all(atlas.crop((x*32,y*32,x*32+32,y*32+32)).getchannel("A").getextrema()==(255,255)
               for x,y in cells.values() if y<3)
    assert atlas.getpixel((15,111))[3]==0
    atlas.save(ART/"tilesets/wayside_inns.png")
    (ART/"tilesets/wayside_inns.json").write_text(json.dumps(cells,indent=2)+"\n")
    t = '''[gd_resource type="TileSet" format=3]

[ext_resource type="Texture2D" path="res://assets/art/tilesets/wayside_inns.png" id="Room"]

[sub_resource type="TileSetAtlasSource" id="Inns"]
texture = ExtResource("Room")
texture_region_size = Vector2i(32, 32)
'''
    t += "".join(f"{x}:{y}/0 = 0\n" for x,y in cells.values())
    (ROOT/"assets/tilesets/wayside_inns.tres").write_text(t+"""
[resource]
tile_size = Vector2i(32, 32)
sources/0 = SubResource("Inns")
""")


def city_view(morning, ceramic):
    p = prop(("kilns" if ceramic else "clock")+("_am" if morning else "_pm"),224,96)
    rng = random.Random(55888)
    # Fictional room views: forest of shop towers, or sawtooth sheds and stacks.
    p.box(0,0,224,96,INK)
    for j,c in enumerate((["#80a2be","#94bfcd","#b8d5d4","#e1e0c8","#ffdaa0","#ffc78b"]
                          if morning else ["#27304b","#3e4868","#535879","#805e77","#a1666c","#d08264"])):
        p.box(3,3+j*15,218,15,c)
    p.oval(55,22,15,15,PAPER)
    sky = p.rng
    if morning:
        for x,y in ((45,36),(37,37),(140,22),(96,48),(82,43),(113,15)):
            p.box(x,y,sky.randrange(13,40),1,"#ffefcf")
    else:
        for _ in range(32):p.box(sky.randrange(5,218),sky.randrange(6,53),1,1,"#ffe6bc")
    for j in range(2):
        for x in range(3,214,15+4*j):
            y = rng.randint(6,41)+j*19
            if ceramic:y=round(y*.42)+33
            tone = (["#9da7b4","#7f8da2"] if morning else ["#444266","#313b59"])[j]
            p.box(x,y,13+4*j,94-y,tone)
            p.box(x,y-3,7+j*3,5,tone)
            for z in range(y+4,85,5):
                for a in range(x+2,x+13,4):
                    if rng.random()<.47:
                        p.box(a,z,2,2,rng.choice((["#b5d0d2","#e9d8bc"] if morning else ["#ffe5a1","#85626b","#91b9ca"])))
    if ceramic:
        for x,h in [(164,53),(79,69),(153,27)]:
            p.poly("#813f36" if morning else "#423448",x-7,87,x-3,89-h,x+3,89-h,x+8,87,border=INK)
            p.box(x-3,91-h,2,h-8,"#ab5742" if morning else "#805365")
            p.box(x-5,90-h,11,3,INK)
        for x in range(0,222,35):
            p.poly("#ad7354" if morning else "#483446",x,73,x+32,54,x+32,73,x+35,73,x+35,90,x,90)
            p.line("#ffcf91",x,73,x+32,54)
            for k in range(4):p.box(x+3+k*8,75,6,10,"#668297" if morning else "#e6a568",INK)
    else:
        for j in range(12):
            x=4+j*18
            y=rng.randrange(58,75)
            p.box(x,y,16,89-y,"#465a77" if morning else "#21283e")
            for b in range(x+1,x+16,4):p.box(b,y+2,2,7,"#a6cbce" if morning else BRASS)
        # Jiefangbei, with stepped crown and illuminated clock face.
        p.box(119,38,14,52,"#c58653","#744f44")
        p.box(120,38,9,52,"#ffe7ae")
        p.box(117,32,18,19,"#ecb879",WALNUT)
        p.box(116,31,20,3,GOLD,WALNUT)
        p.box(120,28,12,3,"#df9957")
        p.box(122,24,8,4,"#f1b255")
        p.oval(120,35,12,12,PAPER,WALNUT)
        if morning:p.line(INK,121,43,125,41,124,44)
        else:p.line(INK,121,40,125,41,125,36)
        for y in range(55,83,4):p.box(124,y,2,2,"#aa5438")
    for x in [0,47,104,167,218]:
        p.box(x,0,6,91,WALNUT,INK)
        p.box(x+1,0,1,89,"#bb7952")
    p.wood(0,0,224,6)
    p.wood(0,88,224,8)
    p.box(0,87,224,2,"#ffe3ad")
    for s in (0,1):
        for i,c in enumerate((INK,"#753d39","#ba6348","#e4915e","#9b4840","#e68359","#78393d")):
            x=3*i
            k=(x if not s else 223-x)
            p.poly(c,k,5,k+(19 if not s else -19),5,k+(3 if not s else -3),61,
                   k+(7 if not s else -7),87,k,87)
        p.wood(0 if not s else 201,58,23,6)


def bed(blue):
    p=prop("blue_bed" if blue else "green_bed",128,128)
    trim,light,dark = (AZURE,"#83acc1",COBALT) if blue else (TEAL,"#77ba9c","#1e4449")
    p.oval(2,99,124,28,"#26132a66")
    p.wood(7,4,114,80)
    p.inlay(12,9,104,42,dark,BRASS)
    for i in range(5):
        p.diamond(24+20*i,26,7,trim,BRASS)
        p.diamond(24+20*i,26,2,GOLD)
    p.wood(6,55,116,64)
    for x in (9,111):p.box(x,117,9,7,WALNUT,INK)
    p.poly("#e2bb90",15,39,112,39,125,102,121,112,7,112,3,102,border=INK)
    p.poly("#f4e3c3",15,40,111,40,122,97,7,97)
    for x in (17,65):
        p.d.rounded_rectangle((x,36,x+45,60),5,"#bf9c7d",WALNUT)
        p.d.rounded_rectangle((x,36,x+45,55),5,PAPER,"#ba917e")
        p.box(x+5,37,35,2,"#fff8e1")
        p.line("#d5af93",x+2,52,x+6,50,x+3,51,x+40,51,x+43,49)
    p.d.rounded_rectangle((11,57,116,68),3,PAPER,"#b8997d")
    p.box(15,59,94,2,"#fff8e1")
    p.line("#d2af95",12,68,7,96,12,101,26,101)
    p.line("#fff5dc",114,68,119,96,114,100,29,100)
    p.box(5,77,117,19,trim,dark)
    p.box(5,79,117,1,light)
    p.box(5,93,117,1,light)
    for i in range(7):
        p.diamond(15+i*16,86,5,dark,light)
        p.diamond(15+i*16,86,2,GOLD)
    p.wood(3,103,122,12)
    p.box(8,106,111,4,WALNUT)
    p.box(8,106,111,1,BRASS)


def furniture():
    for blue in (True,False):
        bed(blue)
        for am in (True,False):city_view(am,blue)
    p=prop("rug",192,96)
    for i in range(0,190,4):
        p.box(i,0,2,95,"#d29e72")
    p.inlay(0,4,192,88,"#853d3e",GOLD)
    p.inlay(7,11,178,74,"#ae5546",BRASS)
    for i in range(5):
        x=32+32*i
        for y in (22,74):p.diamond(x,y,4,"#7d3f40",BRASS)
        p.diamond(x,48,14,"#76383c",BRASS)
        p.diamond(x,48,10,TEAL,"#deb078")
        p.diamond(x,48,4,GOLD)
    p=prop("lamp",48,80)
    p.oval(2,55,45,22,"#29172c55")
    p.wood(3,46,42,29)
    p.inlay(5,52,38,16,"#783c34",BRASS)
    p.oval(19,57,8,4,GOLD,INK)
    p.wood(0,33,48,18)
    p.oval(13,38,23,7,BRASS,INK)
    p.box(22,17,4,24,BRASS,WALNUT)
    p.poly("#f4a34f",15,4,32,4,40,24,8,24,border=INK)
    p.poly("#ffe599",17,4,29,4,34,23,13,23)
    p.oval(13,2,22,5,PAPER,WALNUT)
    p.box(10,20,28,2,"#fff4c1")
    p=prop("teadesk",144,80)
    p.oval(6,56,135,21,"#281c3466")
    for x in (9,124):
        p.wood(x,35,10,39)
    p.inlay(6,43,132,20,WALNUT,BRASS)
    for x in (34,102):p.oval(x,51,8,5,GOLD,INK)
    p.wood(2,25,140,24)
    p.box(13,31,48,13,COBALT,INK)
    for x,y,w,h in [(38,23,16,13),(20,29,9,9)]:
        p.oval(x+w-6,y,10,10,AZURE,INK)
        p.oval(x,y,w,h,PAPER,INK)
        p.oval(x,y-1,w,6,"#7a3c29",INK)
        p.box(x+1,y+6,w-2,2,AZURE)
    p.box(91,29,30,14,WALNUT)
    p.box(91,26,30,14,PAPER)
    p.line(WALNUT,106,26,106,39)
    for y in range(29,39,3):p.box(94,y,9,1,"#ae8972")
    p.poly("#526961",109,37,113,29,117,35,114,34,116,38)
    p=prop("armchair",64,64)
    p.oval(1,42,62,22,"#281c3459")
    for x in (9,49):p.wood(x,44,7,16)
    p.d.rounded_rectangle((4,1,59,49),9,TEAL,INK,2)
    p.d.rounded_rectangle((10,7,53,39),6,"#578779","#91a16e",2)
    p.box(27,12,11,11,"#548275")
    p.diamond(32,17,2,TEAL)
    p.d.rounded_rectangle((7,32,56,52),4,TEAL,INK)
    p.d.rounded_rectangle((7,30,56,45),4,"#77a588",INK)
    p.wood(2,25,10,24)
    p.wood(52,25,10,24)
    p=prop("palm",64,96)
    p.oval(9,79,47,15,"#281c3459")
    p.poly("#dfb26b",17,62,47,62,42,88,23,88,border=INK)
    p.box(24,65,10,21,"#f5daa3")
    p.box(18,65,28,4,WALNUT)
    p.oval(14,55,36,11,BRASS,INK)
    p.oval(17,57,30,7,WALNUT)
    for x,y in [(8,35),(55,30),(13,24),(51,12),(32,4),(8,50),(57,42),(18,34),(50,50)]:
        k=1 if x<32 else -1
        p.line("#25484c",32,61,x+k*10,y+7,width=2)
        p.poly("#29645d",32,54,x-2*k,y+9,x+2*k,y,x+13*k,y+2,x+22*k,y+15,border="#213644")
        p.line("#83a767",x+1*k,y+1,x+11*k,y+5,x+17*k,y+13,width=2)
        p.line("#4e8a64",x+k*3,y+6,x+k*11,y+9,x+18*k,y+18,width=2)
    p=prop("vases",96,64)
    p.wood(0,45,96,15)
    for x in [5,84]:p.box(x,58,8,6,WALNUT)
    for x,y,w,h in [(5,26,23,23),(27,8,28,39),(52,31,25,20),(73,17,17,31)]:
        p.oval(x,y,w,h,"#91b1c9",COBALT)
        p.oval(x+1,y+1,w-6,h-4,"#f7eddd")
        p.box(x+w//2-4,y-6,8,12,PAPER,COBALT)
        p.box(x+w//2-6,y-7,12,3,PAPER,COBALT)
        p.line(AZURE,x+3,y+h//2+1,x+7,y+h//2-3,x+w-3,y+h//2+4,width=2)
        p.box(x+3,y+h-6,w-6,2,AZURE)
    p=prop("lobby_desk",192,64)
    p.oval(3,41,188,22,"#3021376c")
    p.wood(8,13,176,44)
    for x in range(13,181,5):p.box(x,26,2,28,WALNUT)
    p.inlay(74,28,44,25,TEAL,BRASS)
    p.diamond(96,40,8,WALNUT,BRASS)
    p.diamond(96,40,3,GOLD)
    p.wood(1,6,190,21)
    p.oval(152,15,25,6,WALNUT)
    p.oval(154,7,21,12,BRASS,INK)
    p.oval(157,8,9,6,GOLD)
    p.box(162,4,5,4,BRASS,INK)
    p.box(17,9,34,13,WALNUT)
    p.box(16,7,33,12,PAPER)
    p.line(WALNUT,31,7,31,19)
    p.box(37,11,7,2,AZURE)
    p=prop("slots",128,48)
    p.wood(0,0,128,48)
    for y in (5,25):
        for x in range(5,125,20):
            p.box(x,y,17,17,WALNUT,INK)
            p.box(x+3,y+2,11,3,"#cca575")
            if x%7!=0:
                p.oval(x+6,y+7,5,6,GOLD)
                p.box(x+8,y+10,2,5,BRASS)
    p=prop("lift",96,96)
    p.inlay(1,0,94,96,COBALT,BRASS)
    for x in (10,48):
        p.box(x,16,38,78,"#777677",INK)
        p.box(x+2,17,13,75,"#ada496")
        p.box(x+5,17,4,75,"#cfc2ac")
    p.box(34,3,28,11,INK)
    p.poly(GOLD,44,10,48,5,52,10)
    p.box(88,52,5,12,WALNUT)
    p.box(89,53,3,3,GOLD)
    p.box(90,59,2,2,BRASS)
    p=prop("helmet",48,32)
    p.oval(2,24,44,8,"#29172c77")
    p.oval(3,2,38,29,"#db7d35",INK)
    p.oval(8,4,24,13,"#f0b950")
    p.box(12,6,10,2,PAPER)
    p.box(26,12,15,13,COBALT,INK)
    p.box(34,13,3,9,"#9ab9c1")
    p.box(23,11,21,3,INK)
    p.oval(17,14,8,8,BRASS,INK)
    p.box(26,26,14,5,INK)
    p=prop("entrance",64,64)
    p.wood(1,9,62,54)
    p.inlay(5,10,54,53,TEAL,BRASS)
    p.box(12,15,40,46,INK)
    for x in (14,33):
        p.box(x,17,17,41,"#cb803e",WALNUT)
        p.box(x+1,18,15,32,"#ffcd78")
        p.box(x+3,18,3,31,"#ffe7a3")
        p.box(x+7,37,2,6,INK)
    p.inlay(0,0,64,16,"#254550",GOLD)
    p.box(20,4,3,9,PAPER)
    p.box(23,9,21,2,PAPER)
    p.box(41,7,3,6,PAPER)
    p.box(30,5,11,5,PAPER)
    p.oval(24,5,5,4,PAPER)
    p.box(4,59,56,5,"#b99982",INK)
    p=prop("awning",128,96)
    p.wood(4,8,120,84)
    p.box(9,32,110,53,"#442d34",INK)
    for x in range(13,116,9):
        p.box(x,32,1,50,"#734235")
    p.box(9,53,110,3,"#ecaa67")
    for x in range(14,112,13):
        p.box(x,39,10,14,"#935542",INK)
        p.box(x+1,39,8,4,GOLD)
        p.box(x+3,45,4,5,"#ffde9f")
    for i in range(10):
        x=4+i*12
        p.poly("#e2994a" if i%2==0 else "#af3d31",x,0,x+12,0,x+12,28,x,28,border=INK)
        p.oval(x,21,13,12,"#ffda87" if i%2==0 else "#cc5036",INK)
        p.line(GOLD,x+2,2,x+2,22)
    p.wood(1,80,126,15)
    p=prop("bamboo",96,64)
    p.wood(2,41,92,20)
    for x,j in ((7,2),(48,1)):
        for y in range(40,40-j*13,-13):
            p.box(x,y-6,40,12,BRASS,INK)
            p.box(x+7,y-4,20,8,"#f4b968")
            p.oval(x,y,40,9,BRASS,INK)
            p.oval(x,y-10,40,9,"#8e5133",INK)
        for z in (7,16,24):
            p.oval(x+z,y-13 if z==16 else y-10,10,8,PAPER,"#bd7947")
    p=prop("sunbeams",256,128)
    for a in (10,61,120,182):
        p.poly("#ffe59139",a+33,0,a+74,0,a+19,125,a-15,125)
    p=prop("door_mat",96,64)
    p.inlay(0,0,96,64,"#803638",BRASS)
    for x in (21,47,73):
        p.diamond(x,22,9,WALNUT,"#e68e50")
        p.diamond(x,22,4,GOLD)
    p=prop("wick",64,96)
    p.box(31,1,2,44,INK)
    p.oval(15,36,34,40,"#c64c39",INK)
    p.oval(19,39,26,34,"#ed8045")
    p.oval(25,40,14,32,"#ffd983")
    p.wood(23,34,18,6)
    p.wood(23,71,18,6)
    p.box(30,77,3,12,BRASS)
    p.box(28,84,7,6,"#e34c32")
    # A tiny river sketch in a gilt frame. No spare key rack above a guest's desk.
    p=prop("river_print",128,48)
    p.wood(0,0,128,48)
    p.inlay(2,2,124,44,PAPER,BRASS)
    p.box(8,7,112,34,"#efd2a0")
    p.oval(77,11,13,13,"#da714b")
    for x in (11,15,59,102):
        p.box(x,20+x%8,13,1,PAPER)
    p.poly("#729394",8,13,26,23,39,18,60,29,72,25,86,26,119,14,119,34,8,34)
    p.box(8,33,112,8,"#6ba09d")
    p.poly(TEAL,8,14,49,35,8,35)
    p.poly(COBALT,119,18,78,34,119,34)
    for x in (19,30,88,99):
        h=4+x%7
        p.box(x,32-h,7,h,"#9a4e38",INK)
        p.line(INK,x-2,31-h,x+8,31-h,width=2)
        p.box(x+2,33-h,3,2,PAPER)
    p.poly(INK,60,34,76,34,72,37,63,37)
    p.line(WALNUT,67,20,67,33)
    p.poly("#af3e35",66,21,66,32,61,32)
    for x in range(17,110,8):
        p.box(x,36+x%5,5,1,PAPER)
    # Two glazed side businesses keep the steamers visually distinct in Bayi Lane.
    p=prop("tea_window",128,96)
    p.wood(4,5,120,90)
    p.box(8,9,112,75,TEAL,INK)
    for x in range(11,110,18):
        p.box(x,14,16,57,"#375364",INK)
        p.line("#7e9a97",x+2,39,x+13,27)
        p.line("#567785",x+2,35,x+13,23,width=2)
        p.box(x+1,57,14,14,TERRACOTTA,INK)
        p.box(x+2,58,12,2,GOLD)
        p.diamond(x+8,65,2,PAPER)
    p.wood(2,69,124,8)
    for i in range(7):
        x=2+i*18
        p.box(x,3,17,29,TEAL,INK)
        p.box(x+1,5,2,25,"#4b8281")
        p.line(BRASS,x+1,28,x+15,28)
        p.diamond(x+8,17,3,PAPER)
    p.wood(1,0,126,5)


def export():
    tiles()
    furniture()
    sheet = Image.new("RGBA",(512,1024))
    regions = {}
    x=y=dy=0
    for key,im in objects.items():
        if x+im.width>sheet.width:x,y,dy=0,y+dy,0
        assert y+im.height<=sheet.height
        sheet.paste(im,(x,y))
        regions[key]=[x,y,im.width,im.height]
        x += im.width
        dy = max(dy,im.height)
    sheet.crop((0,0,512,y+dy)).save(ART/"props/wayside_inns.png")
    (ART/"props/wayside_inns.json").write_text(json.dumps(regions,indent=2)+"\n")


if __name__=="__main__":
    export()
