"""Build the Pingjiang and Shuangta raster libraries from pixel primitives (Pillow)."""
from pathlib import Path
import math
import argparse
from random import Random
from PIL import Image, ImageDraw

ROOT = Path(__file__).resolve().parents[1] / "assets"
parser = argparse.ArgumentParser(description=__doc__)
parser.add_argument("--pieces", type=Path, help="Also export each atlas tile as a separate PNG")
output = parser.parse_args().pieces
(ROOT / "tilesets").mkdir(parents=True, exist_ok=True)
(ROOT / "art/props").mkdir(parents=True, exist_ok=True)
rng = Random(41)
ink, wood, tea, oak, honey, gold = "#231f33", "#48303b", "#713e34", "#a25a39", "#cf854c", "#ffd785"
white, cream, sand, shade = "#fff2cb", "#ebd1a1", "#c39773", "#836359"
roof = ["#202333", "#31354b", "#424961", "#59637b", "#80899a"]
jade = ["#183f43", "#19625c", "#358271", "#76ac73", "#c6cd76"]


def tile(name, x, y, w, h):
    global im, pen
    im = Image.new("RGBA", (w*32, h*32))
    pen = ImageDraw.Draw(im)
    pieces[name] = (im, x, y)


def save(name):
    height = max(y*32 + img.height for img, x, y in pieces.values())
    atlas = Image.new("RGBA", (768, height))
    if output:
        (output / name).mkdir(parents=True, exist_ok=True)
    lines = ['[gd_resource type="TileSet" format=3]', '',
             f'[ext_resource type="Texture2D" path="res://assets/art/props/{name}.png" id="1"]', '',
             '[sub_resource type="TileSetAtlasSource" id="Atlas"]', 'texture = ExtResource("1")',
             'texture_region_size = Vector2i(32, 32)']
    for label, (img, x, y) in pieces.items():
        w, h = img.size
        assert x*32+w <= atlas.width and y*32+h <= atlas.height
        assert not atlas.crop((x*32, y*32, x*32+w, y*32+h)).getbbox()
        atlas.paste(img, (x*32, y*32))
        if output:
            img.save(output / name / (label+".png"), optimize=True)
        lines += [f'{x}:{y}/size_in_atlas = Vector2i({w//32}, {h//32})', f'{x}:{y}/0 = 0']
    atlas.save(ROOT / "art/props" / (name+".png"), optimize=True)
    lines += ['', '[resource]', 'tile_size = Vector2i(32, 32)', 'sources/0 = SubResource("Atlas")']
    (ROOT / "tilesets" / (name+".tres")).write_text("\n".join(lines)+"\n")
    pieces.clear()


def box(x, y, w, h, color, border=None):
    pen.rectangle((x, y, x+w-1, y+h-1), color, border)


def oval(x, y, w, h, color, border=None):
    pen.ellipse((x, y, x+w-1, y+h-1), color, border)


def timber(x, y, w, h, color=oak):
    box(x, y, w, h, color, ink)
    box(x+1, y+1, w-2, 1, honey)
    box(x+1, y+h-3, w-2, 2, wood)
    for _ in range(w*h//55):
        box(rng.randrange(x+1, x+w-3), rng.randrange(y+2, y+h-2), 3, 1, tea)


def lantern(x, y):
    box(x+8, y, 2, 10, ink)
    box(x+4, y+6, 10, 4, gold, wood)
    oval(x, y+9, 18, 22, "#aa2930", ink)
    oval(x+3, y+10, 11, 18, "#ed4830")
    oval(x+5, y+11, 5, 14, "#ff9037")
    for i in range(13, 28, 4):
        box(x+2, y+i, 14, 1, "#a42328")
    box(x+4, y+29, 10, 4, gold, wood)
    box(x+7, y+33, 4, 8, "#be2a2b")
    box(x+7, y+34, 1, 6, honey)


def leaves(x, y, n, colors=jade):
    for _ in range(n):
        u, v = rng.randrange(-18, 19), rng.randrange(-10, 11)
        oval(x+u, y+v, 8, 6, colors[1 if v>0 else 2], colors[0])
        box(x+u+2, y+v, 4, 2, colors[rng.choice([2, 3, 4])])


def lattice(x, y, w, h, lit):
    box(x, y, w, h, "#f5b46d" if lit else "#42717a", ink)
    for i in range(3, h-2, 11):
        box(x+2, y+i, w-4, 6, gold if lit else "#77a29d")
    for i in range(1, w-1, 8):
        box(x+i, y+1, 2, h-2, wood)
        box(x+i, y+2, 1, h-4, tea)
    for i in range(1, h-1, 11):
        box(x+1, y+i, w-2, 2, wood)
    box(x, y, w, 4, ink)


def bowls(x, y):
    for i in range(4):
        pen.polygon([(x, y), (x+16, y), (x+12, y+6), (x+4, y+6)], "#9cbbbf", ink)
        box(x+1, y, 15, 2, white)
        box(x+3, y+2, 11, 1, "#436491")
        y -= 4


def jar(x, y, color):
    oval(x, y+3, 14, 14, color, ink)
    box(x+2, y+1, 10, 5, color, ink)
    box(x+1, y, 12, 2, wood)
    box(x+3, y+6, 2, 5, cream)
    box(x+5, y+9, 6, 3, gold)


def floor(stone):
    palette = ["#968787","#ada19a","#b6aba0","#a79f9a"] if stone else [oak,"#995139","#a05c3e","#ad6543"]
    for y in range(0,64,16):
        for x in range(-24 if y%32 else 0,128,48):
            box(x, y, 48, 16, rng.choice(palette), "#736873" if stone else wood)
            box(x+2, y+1, 44, 1, "#cdc0aa" if stone else honey)
            for _ in range(8):
                box(x+rng.randint(2,37), y+rng.randint(3,13), rng.randint(2,8), 1,
                    rng.choice(palette+["#887d82" if stone else tea]))


pieces = {}
tile("floor",0,0,4,2)
floor(False)
tile("table",4,0,4,3)
for x in [16,89]:
    for y in [5,66]:
        timber(x,y,24,23)
        box(x+3,y+4,18,13,"#a73932",wood)
for x in [17,102]:
    timber(x,44,10,30,tea)
timber(8,19,112,47)
for i in range(4):
    box(11,22+9*i,106,8,rng.choice([honey,"#c57b43"]))
for x in [24,86]:
    oval(x,34,19,10,"#82a1aa",ink)
    oval(x+1,33,17,8,cream)
    oval(x+3,34,13,5,"#efb342")
    box(x+4,35,5,2,jade[2])
    for y in [47,49]:
        box(x-3,y,27,1,wood)
jar(56,24,jade[2])
tile("counter",8,0,6,2)
timber(0,7,192,56,tea)
for x in range(0,192,32):
    timber(x,23,32,38)
    box(x+5,28,22,27,tea,wood)
    box(x+7,30,18,23,oak,honey)
    box(x+13,34,6,3,gold,wood)
timber(0,3,192,23)
box(2,6,188,13,honey)
box(1,18,190,2,gold)
tile("wall",14,0,4,4)
box(0,0,128,128,cream)
for y in [0,28,100,118]:
    timber(0,y,128,10)
for x in [0,119]:
    timber(x,0,9,128,tea)
lattice(11,41,106,56,False)
for x in range(12,115,21):
    box(x,13,17,39,"#a3322c",wood)
    box(x+2,15,13,34,"#c74232")
    box(x+3,45,11,2,gold)
tile("pantry",18,0,4,4)
timber(0,0,128,128,tea)
for y in [3,34,65,96]:
    box(6,y,116,27,wood,ink)
    for i in range(5):
        x=10+i*22
        if (y+i)%3:
            jar(x,y+9,rng.choice([jade[2],oak,"#526583",sand]))
        else:
            bowls(x,y+8)
    timber(2,y+25,124,6)
tile("cooktop",0,2,4,2)
timber(0,15,128,49)
box(2,14,124,21,roof[3],ink)
for x in [7,48,89]:
    box(x,39,33,22,roof[0],ink)
    oval(x+4,47,24,10,"#c74826")
    oval(x+10,51,14,6,gold)
    oval(x-2,9,37,24,roof[1],ink)
    oval(x-2,6,37,19,roof[4],ink)
    oval(x+1,8,31,14,"#ac5830",ink)
    for i in range(10):
        box(x+rng.randint(5,25),rng.randint(11,18),4,2,rng.choice([gold,cream,jade[3]]))
tile("utensils",8,2,3,1)
bowls(3,20)
bowls(21,18)
jar(48,10,tea)
for x in range(72,86,3):
    box(x,rng.randrange(1,7),2,22,wood)
box(70,14,17,16,jade[2],ink)
box(71,16,15,2,gold)
tile("runner",11,2,3,2)
box(0,0,96,64,"#832e2d",wood)
box(4,3,88,58,"#a63732",gold)
for x in range(12,92,12):
    for y in range(10,60,11):
        pen.polygon([(x,y-3),(x+4,y),(x,y+3),(x-4,y)],"#c85834")
tile("lamp",22,0,1,2)
lantern(7,0)
tile("plant",22,2,2,2)
oval(14,32,36,30,jade[1],ink)
box(12,34,40,6,jade[2],ink)
leaves(28,21,50)
for i in range(4):
    tile("steam"+str(i),i,4,1,1)
    for j in range(3):
        for y in range(8):
            box(5+j*9+int(3*math.sin(y+i+j)),29-y*3,3,3,(255,242,214,150-16*y))
save("shuangta_noodles")

tile("paving",0,0,4,2)
floor(True)
for i in range(4):
    tile("river"+str(i),4*i,2,4,3)
    box(0,0,128,96,"#26646b")
    r=Random(51)
    for j in range(135):
        x,y=r.randrange(128),r.randrange(96)
        length=r.randint(3,22)
        color=r.choice(["#2e7876","#275763","#398881","#255e66","#225660"])
        if j%7==0:
            color=["#4e9991","#7cb5a0","#3b8282","#327576"][(j+i)%4]
        box((x+(i*3 if j%3 else -i*2))%128,y,length,r.randint(1,3),color)
tile("quay",4,0,4,2)
for y in [26,38,50]:
    for x in range(-16 if y==38 else 0,128,32):
        box(x,y,32,13,rng.choice(roof[1:3]),roof[0])
        box(x+3,y+1,28,2,roof[3])
box(0,24,128,6,"#b4aba0",roof[1])
for x in range(0,128,32):
    box(x+2,8,8,20,roof[4],roof[1])
    box(x,4,12,7,"#c3bbad",roof[1])
    box(x+2,5,7,2,white)
for y in [12,20]:
    box(0,y,128,4,"#aaa6a1",roof[1])
tile("bridge",16,0,4,7)
box(2,0,124,224,"#172a3a99")
for y in range(0,224,16):
    box(10,y,108,16,rng.choice(["#b8a799","#c4b69f","#b9ac9e"]),shade)
    box(11,y+1,106,2,"#e1ceb4")
    box(42+rng.randrange(44),y+3,1,12,"#96857e")
    if y<48 or y>=176:
        box(12,y+11,104,5,"#7a7078")
for x in [3,108]:
    box(x,0,17,224,roof[3],roof[0])
    box(x+3,0,7,224,"#b9b3a6")
    for y in range(0,224,32):
        box(x-2,y+8,21,24,roof[2],roof[0])
        box(x,y+4,17,23,roof[4],roof[1])
        box(x+2,y+7,4,17,"#d3c7af")
        box(x-2,y,21,11,"#c1b7a5",roof[1])
        box(x+1,y+1,14,3,cream)
tile("willow",20,0,4,5)
oval(12,137,90,17,"#25304166")
pen.line([(58,148),(51,111),(63,68),(55,40)],wood,14)
pen.line([(54,145),(47,111),(59,68),(51,40)],shade,5)
for x in [16,45,80,106]:
    pen.line([(58,84),(x,48)],wood,5)
    leaves(x,39,60)
leaves(60,16,65)
for x in range(2,125,4):
    for y in range(44,rng.randrange(64,122),4):
        box(x+int(3*math.sin(y*.08)),y,2,6,rng.choice(jade[1:]))
for k in range(4):
    tile("store"+str(k),k*6,7,6,5)
    box(0,0,192,160,"#e0d7c3")
    for y in [0,51,145]:
        timber(0,y,192,12,tea)
    for x in [4,60,122,178]:
        timber(x,37,10,117,tea)
    for x in [16,134]:
        lattice(x,69,42,50,k%2==0)
        timber(x-1,119,44,26)
        if k!=3:
            for j in range(2):
                if k==1:
                    bowls(x+3+19*j,112)
                else:
                    jar(x+4+18*j,101,[jade[2],tea,"#886586"][k])
    if k==3:
        oval(48,59,96,96,roof[1],ink)
        oval(54,65,84,84,jade[0],roof[3])
        leaves(92,92,38)
        box(70,115,52,39,jade[0])
    else:
        box(70,59,52,96,ink)
        box(77,76,38,75,wood)
        box(81,76,30,75,"#372630")
        cloth=["#286658","#a3342d","#51537b","#9d5237"][k]
        for x in range(66,125,15):
            box(x,70,15,33,cloth,wood)
            box(x+2,98,11,2,gold)
            box(x+3,73,2,20,"#d98550")
    for y in range(0,45,8):
        box(0,y,192,8,roof[1])
        for x in range(0,192,8):
            box(x,y,7,7,rng.choice(roof[1:3]),roof[0])
            box(x+1,y+1,2,6,roof[3])
            box(x,y+6,7,1,roof[4])
    box(0,45,192,5,roof[0])
    for x in range(0,192,8):
        oval(x,42,8,7,roof[2],roof[0])
        box(x+2,43,4,2,roof[4])
    for x in [27,147]:
        lantern(x,48)
    timber(43,49,106,24,wood)
    box(47,52,98,17,ink,honey)
    for y in [148,154]:
        box(62,y,68,6,"#afa5a1",roof[2])
        box(63,y+1,66,1,cream)
tile("flowers",0,5,3,2)
timber(6,32,84,26)
for x in [19,46,69]:
    leaves(x,24,23)
for _ in range(28):
    oval(rng.randint(7,84),rng.randint(14,34),5,5,rng.choice(["#f08987","#ffc786",white]))
tile("reflection",3,5,2,2)
for i in range(26):
    box(rng.randint(13,38),rng.randrange(64),rng.randint(3,16),1,rng.choice(["#ffbc7366","#ffd88994","#f17a3977"]))
tile("stall",6,5,4,2)
timber(1,12,126,50)
for x in [6,46,86]:
    timber(x,17,37,36,tea)
    for y in [18,28,38]:
        for j in range(3):
            oval(x+2+j*11,y,11,12,{6:"#edad41",46:"#98b346",86:"#d84b35"}[x],wood)
            box(x+5+j*11,y+2,3,2,cream)
tile("planks",10,5,4,2)
for x in range(0,128,16):
    timber(x,0,16,64)
    for y in [5,56]:
        box(x+6,y,3,3,ink)
save("pingjiang")

# Station fittings and quays for the north-south canal.
tile("locker",0,0,5,4)
box(0,0,160,128,roof[0])
for x in [3,41,79,117]:
    for y in [3,63]:
        box(x,y,37,59,roof[3],ink)
        box(x+2,y+2,33,54,"#658399",roof[4])
        box(x+3,y+3,30,2,"#acbfbd")
        box(x+4,y+6,14,7,cream,ink)
        for j in range(3):
            box(x+9,y+44+3*j,19,1,roof[1])
        box(x+27,y+20,7,17,roof[0])
        box(x+29,y+22,3,4,"#90dfad")
        box(x+29,y+29,2,6,roof[4])
box(0,122,160,4,roof[2])
tile("road",5,0,4,3)
box(0,0,128,96,roof[2])
for x in range(0,128,32):
    box(x,0,32,10,roof[4],roof[1])
    box(x+1,1,30,2,cream)
box(0,15,128,3,honey)
box(16,78,64,4,cream)
tile("embankment",9,0,1,3)
box(0,0,32,96,roof[1])
for y in range(0,96,32):
    box(2,y,28,31,roof[3],roof[0])
    box(4,y,16,31,"#afa69a",roof[1])
    box(5,y+1,3,29,cream)
    box(1,y+4,24,19,roof[2],ink)
    box(1,y,24,18,"#bdb7aa",ink)
    box(4,y+2,18,3,cream)
tile("crossing",10,0,7,4)
for x in range(0,224,16):
    box(x,10,16,108,rng.choice(["#b8a799","#c4b69f","#b9ac9e"]),shade)
    box(x+1,11,2,106,"#e1ceb4")
    box(x+2,48+rng.randrange(32),14,1,"#96857e")
for y in [0,100]:
    box(0,y,224,27,roof[2],ink)
    box(0,y+5,224,12,"#bdb7aa",ink)
    box(0,y+6,224,2,cream)
    for x in range(0,224,32):
        box(x,y,19,26,roof[4],ink)
        box(x,y,19,15,"#beb5a6",ink)
        box(x+2,y+2,15,3,cream)
tile("station_windows",17,0,4,5)
box(0,0,128,160,roof[1])
for x in range(0,128,32):
    for y in [12,82]:
        box(x,y,32,70,roof[3],ink)
        box(x+3,y+3,26,64,"#54808e",roof[4])
        for j in range(25):
            box(x+4+j,y+6+(24-j),1,10,"#7ba2a6")
        box(x+2,y+49,28,4,roof[2])
        box(x+4,y+52,24,11,"#446075")
box(0,0,128,8,roof[4])
box(0,153,128,4,roof[3])
save("suzhou_routes")
