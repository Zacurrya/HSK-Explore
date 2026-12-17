"""Original 32 px Wuhan construction kit. Re-run from any working directory."""
from pathlib import Path
from random import Random
from PIL import Image, ImageDraw

N, COLS, ROWS = 32, 16, 5
ROOT = Path(__file__).resolve().parents[1]
atlas = Image.new("RGBA", (N * COLS, N * ROWS))
d = ImageDraw.Draw(atlas)

def draw_cell(c, r, paint):
    tile = Image.new("RGBA", (N, N))
    paint(ImageDraw.Draw(tile))
    atlas.paste(tile, (c*N, r*N))

# Each pair is an edge-compatible ground family, not a decorated large sprite.
grounds = [
    ("#9bada3", "#8a9e94", "#a7b6ac"), # campus granite
    ("#698a70", "#587d66", "#7c9b73"), # grass
    ("#abaca9", "#989b9b", "#bdbcb4"), # modern concrete
    ("#aa8b78", "#9d7c6d", "#b59b85"), # Spanish brick
    ("#c7bcac", "#b2a798", "#d1c7b6"), # Italian cream stone
    ("#a49887", "#908575", "#b6ab94"), # German cobble
    ("#93a2a3", "#839394", "#aab2ae"), # French bluestone
    ("#b89b86", "#a78b76", "#c4aa91"), # tower clay
]
def ground(p, typ, variant):
    base, shade, light = grounds[typ]
    p.rectangle((0,0,31,31), fill=base)
    g=Random(237+variant+typ*5)
    if typ!=1:
        bands= (0,8,16,24) if typ in (3,5,7) else (0,16)
        for y in bands:
            p.line((0,y,31,y),fill=shade)
            p.line((0,y+1,31,y+1),fill=light)
            gap=8 if y//len(bands)%2 else 0
            for x in range(gap,32,16):
                p.line((x,y,min(x,31),min(31,y+(8 if typ in (3,5,7) else 16)-1)),fill=shade)
    for _ in range(23 if typ==1 else 12):
        x,y=g.randint(2,28),g.randint(2,30)
        p.line((x,y,x+g.randrange(3),y),fill=g.choice((shade,light)))
for family in range(8):
    for v in range(2):
        draw_cell(family*2+v,0,lambda p,f=family,a=v:ground(p,f,a))

# One roof/facade family per district, plus campus and glazed tower walls.
styles=[
    ("#657d79","#81a099","#556d6d","#b6c5b8","#668982"), # HUST grey brick
    ("#697881","#86949a","#56636e","#b2b7b2","#6d8f95"), # modern
    ("#955f51","#b17c61","#794d48","#c79073","#735f6a"), # Spanish
    ("#817f75","#a4a28c","#65635c","#cec2ac","#89a0a1"), # Italian
    ("#8d6859","#ad8b72","#73564e","#c6af8c","#777778"), # German
    ("#657883","#8f9ea8","#51616e","#b6c3bd","#5d8492"), # French
    ("#5d7460","#7f9070","#495f54","#bd765c","#8a7061"), # tower
    ("#687c78","#849a89","#4d615e","#a6aaa6","#719197"), # neutral
]
def roof(p, i, cap):
    base, light, shadow, _, _=styles[i]
    p.rectangle((0,0,31,31),fill=base)
    for y in range(0,32,8):
        p.line((0,y,31,y),fill=shadow)
        p.line((0,y+1,31,y+1),fill=light)
        for x in range(3+(y%16)//2,32,8):
            p.line((x,y+2,x,y+6),fill=shadow)
    if cap:
        p.rectangle((0,26,31,31),fill=shadow)
        p.line((0,26,31,26),fill=light)

def facade(p,i,window):
    base,light,shadow,wall,glass=styles[i]
    p.rectangle((0,0,31,31),fill=wall)
    p.rectangle((0,0,31,5),fill=shadow)
    p.line((0,6,31,6),fill=light)
    p.rectangle((0,29,31,31),fill=shadow)
    if not window:
        for y in (11,18,25):
            p.line((0,y,31,y),fill=light)
            for x in range((y%3)*4,32,12):
                p.point((x,y+1),fill=base)
        return
    if i==4:
        p.line((1,6,1,28), fill=shadow, width=3)
        p.line((1,7,29,28), fill=shadow, width=2)
    p.rectangle((7,12,24,26),fill=shadow)
    if i in (2,3,6):
        p.ellipse((7,7,24,22),fill=shadow)
        p.ellipse((9,9,22,20),fill=glass)
    p.rectangle((9,13,22,24),fill=glass)
    p.line((15,12,15,24),fill=light)
    p.line((9,17,22,17),fill=light)
    p.line((8,26,23,26),fill=base)
for i in range(len(styles)):
    for v in range(2):
        draw_cell(i*2+v,1,lambda p,i=i,v=v:roof(p,i,v))
        draw_cell(i*2+v,2,lambda p,i=i,v=v:facade(p,i,v))

def stair(p, c):
    for y in range(2,32,6):
        p.rectangle((0,y,31,y+4),fill="#a6afa8" if c<3 else "#8c9f99")
        p.line((0,y,31,y),fill="#c5c9ba")
        p.line((0,y+4,31,y+4),fill="#596f69")
    if c%3==0:
        p.rectangle((0,2,2,30),fill="#566f67")
    elif c%3==2:
        p.rectangle((29,2,31,30),fill="#566f67")

def hedge(p,c):
    p.rounded_rectangle((0,6,31,29), radius=3 if c in (6,8) else 1,
                        fill="#617a62", outline="#4f6c57",width=2)
    g=Random(115)
    for i in range(15):
        x,y=g.randint(3,26),g.randint(9,24)
        p.ellipse((x,y,x+3,y+2),fill=g.choice(("#78936d","#94a57a","#6b895e")))
    p.line((2,28,29,28),fill="#95a096")
    if c==6: p.line((0,9,0,28),fill="#a4ad9a")
    if c==8: p.line((31,9,31,28),fill="#a4ad9a")

def plaza(p,c):
    if c in (9,10,11):
        p.line((0,15,31,15),fill="#d0c69e",width=2)
        if c!=10: p.line((15,16,15,31),fill="#d0c69e",width=2)
    else:
        p.polygon([(16,3),(28,16),(16,28),(3,16)],fill="#9c8983",outline="#727478")
        if c==13:
            p.polygon([(5,10),(7,5),(13,5),(16,8),(19,5),(25,5),(27,10),(16,23)],fill="#b87369")
        else:
            p.ellipse((10,10,21,21),fill="#d4c5a4")
for c in range(16):
    draw_cell(c,3,lambda p,c=c: stair(p,c) if c<6 else hedge(p,c) if c<9 else plaza(p,c))

# Four sides and four inside/outside corners for low verges.
for c in range(16):
    def edge(p,c=c):
        shade,light="#62796b","#a4ada1"
        top,right,bottom,left = [bool(c&(1<<n)) for n in range(4)]
        for on,line in ((top,(0,0,31,0)),(right,(30,0,30,31)),(bottom,(0,30,31,30)),(left,(0,0,0,31))):
            if on: p.line(line,fill=shade,width=3)
        for on,line in ((top,(0,2,31,2)),(right,(29,0,29,31)),(bottom,(0,29,31,29)),(left,(2,0,2,31))):
            if on: p.line(line,fill=light)
    if c: draw_cell(c,4,edge)

atlas_path=ROOT/"assets/art/tilesets/wuhan_native.png"
atlas.save(atlas_path,optimize=True)
assert atlas.size == (512,160) and atlas.mode=="RGBA"
assert all(atlas.crop((c*32,0,c*32+32,32)).getextrema()[3]==(255,255) for c in range(16))
assert atlas.crop((0,96,32,128)).getextrema()[3]==(0,255)
entries=[f"{c}:{r}/0 = 0" for r in range(ROWS) for c in range(COLS) if (c,r)!=(0,4)]
(ROOT/"assets/tilesets/wuhan_native.tres").write_text("""[gd_resource type="TileSet" format=3]

[ext_resource type="Texture2D" path="res://assets/art/tilesets/wuhan_native.png" id="Wuhan"]

[sub_resource type="TileSetAtlasSource" id="Atlas"]
texture = ExtResource("Wuhan")
texture_region_size = Vector2i(32, 32)
"""+"\n".join(entries)+"""

[resource]
tile_size = Vector2i(32, 32)
sources/0 = SubResource("Atlas")
""")
