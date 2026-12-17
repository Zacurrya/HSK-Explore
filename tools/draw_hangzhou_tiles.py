"""Draw original 32px gameplay tiles (Pillow), no resampling or source photos."""
from pathlib import Path
import json
import random
from PIL import Image, ImageDraw

ROOT = Path(__file__).resolve().parents[1]
DIR = ROOT / "assets/art/tilesets"
COLS, ROWS = 16, 8
ATLAS = Image.new("RGBA", (COLS * 32, ROWS * 32))
INDEX = {}
PALETTES = {
    "lake": ("#477e84", "#4c8990", "#5b9294", "#3c737b"),
    "meadow": ("#507252", "#5c8057", "#678459", "#476647"),
    "slabs": ("#a3a291", "#b9b5a1", "#969787", "#797e73"),
    "dry_path": ("#a4956a", "#afa17b", "#b8a77a", "#8c815b"),
    "granite": ("#666b70", "#767b7d", "#6e737a", "#545b64"),
    "mist": ("#687e86", "#70868b", "#7c9195", "#657980"),
    "wood": ("#896a52", "#a1805c", "#755a46", "#5d4634"),
    "pavers": ("#9b8b82", "#ae9f8f", "#907e76", "#786861"),
    "summit_slabs": ("#9b9c9c", "#aaaeb1", "#858a8c", "#6e7377"),
    "deep_lake": ("#3b737e", "#437987", "#4a838c", "#336771"),
    "field": ("#736348", "#807052", "#8a7956", "#615541"),
    "bamboo": ("#3d6352", "#4b715c", "#587b5b", "#355845"),
}

def cell(x, y, name, paint, base=(0, 0, 0, 0)):
    im = Image.new("RGBA", (32, 32), base)
    paint(ImageDraw.Draw(im), random.Random(12339 + y * 37 + x * 17))
    ATLAS.paste(im, (x * 32, y * 32))
    INDEX[name] = [x, y]

def floor(d, rng, name, variant):
    base, light, mid, dark = PALETTES[name]
    if name in ("slabs", "summit_slabs", "pavers"):
        # Repeatable staggered blocks: all border segments line up.
        for row in range(4):
            cy = row * 8
            d.line((0, cy + 7, 31, cy + 7), fill=dark)
            for cx in range(-((row % 2) * 8), 32, 16):
                d.rectangle((cx, cy, cx + 14, cy + 5), fill=rng.choice([base, base, light, mid]))
                d.line((cx + 1, cy + 6, cx + 15, cy + 6), fill=mid)
                d.line((cx + 15, cy, cx + 15, cy + 6), fill=dark)
        return
    if name == "wood":
        for cy in (7, 15, 23, 31):
            d.line((0, cy, 31, cy), fill=dark)
    for _ in range(8 if name in ("mist", "lake", "deep_lake") else 24):
        cx, cy = rng.randrange(2, 27), rng.randrange(2, 30)
        w = rng.randrange(2, 6)
        if name in ("mist", "lake", "deep_lake"):
            w += rng.randrange(3, 8)
        d.line((cx, cy, min(cx + w, 30), cy), fill=rng.choice([light, mid, dark, base]))
        if name in ("meadow", "field", "bamboo") and rng.random() < .6:
            d.point((cx + 1, cy - 1), fill=light)
    if name == "granite":
        d.polygon([(0, 4), (10, 8), (17, 5), (31, 8), (31, 12), (21, 10), (9, 13), (0, 10)], fill=mid)
        d.line([(0, 15), (10, 19), (22, 15), (31, 16)], fill=dark, width=2)
        d.line([(0, 4), (10, 8), (17, 5), (31, 8)], fill=light)

def sides(d, rng, mask, style):
    for i in range(4):
        if not mask & (1 << i):
            continue
        def xy(t, inset):
            return ((t, inset), (31 - inset, t), (t, 31 - inset), (inset, t))[i]
        if style == "shore":
            for t in range(32):
                k = 2 + (1 if (t // 4) % 3 else 0)
                d.line((xy(t, 0), xy(t, k)), fill="#586d60")
                d.point(xy(t, k + 1), fill="#71a2a1")
                if t % 5 in (0, 1):
                    d.point(xy(t, k + 2), fill="#9aada2")
        elif style == "path":
            for t in range(32):
                k = 1 + (1 if (t // 3) % 3 else 0)
                d.line((xy(t, 0), xy(t, k)), fill="#736e58")
                if t % 4:
                    d.point(xy(t, k + 1), fill="#bdb391")
        elif style == "cliff":
            for t in range(32):
                k = 2 + ((t + 4) // 4 % 4)
                d.line((xy(t, 0), xy(t, k)), fill="#4a5963")
                d.point(xy(t, 0), fill="#9baba7")
        else:
            for t in range(32):
                for k in range(3):
                    d.point(xy(t, k), fill=("#4a4d4c", "#687a6c", "#b2baa0")[k])

def cut_corner(d, rng, index):
    cx = 31 if index % 2 else 0
    cy = 31 if index >= 2 else 0
    dx = -1 if cx else 1
    dy = -1 if cy else 1
    d.line((cx+4*dx, cy, cx, cy+4*dy), fill="#71a2a1", width=2)
    d.line((cx+2*dx, cy, cx, cy+2*dy), fill="#586d60", width=2)

def wall(d, rng, x):
    # 0..3 roof ends/gables and surfaces, 4..7 wall run/lattice/gate,
    # 8 counter/stone post, 9..11 lodge wall/window/door, 12..15 variants.
    if x in (0, 1, 2, 3, 12, 13):
        a = 5 if x in (0, 12) else 0
        b = 26 if x in (2, 13) else 31
        ridge = 7 if x not in (3, 13) else 2
        d.polygon([(a, ridge), (b, ridge), (31 if b == 31 else 30, 28), (0 if a == 0 else 1, 28)], fill="#31404a")
        for y in [ridge + 2, ridge + 8, ridge + 14, ridge + 20]:
            if y > 28:
                continue
            d.line((a, y, b, y), fill="#697974", width=2)
            for xx in range(a + (y // 4) % 3, b, 5):
                d.line((xx, y + 2, xx, min(y + 5, 28)), fill="#252f37")
        d.line((max(0,a-4), 28, min(31,b+4), 28), fill="#222e35", width=3)
    elif x in (8, 14, 15):
        d.rectangle((0, 6, 31, 25), fill="#674e3b")
        d.rectangle((0, 6, 31, 11), fill="#ae8a5d")
        d.line((0, 12, 31, 12), fill="#47392c", width=3)
        if x == 14:
            for a in (6, 22):
                d.ellipse((a-4, 9, a+5, 19), fill="#4c473a")
                d.ellipse((a-3, 9, a+4, 15), fill="#789d58")
        elif x == 15:
            d.rectangle((4, 9, 27, 17), fill="#69847b")
            d.line((6, 11, 24, 11), fill="#b7c4a0")
    else:
        wood = "#745745" if x >= 9 else "#c6baa0"
        d.rectangle((0, 0, 31, 29), fill=wood)
        d.rectangle((0, 24, 31, 29), fill="#515657")
        d.line((0, 0, 31, 0), fill="#464647", width=2)
        if x in (4, 6, 9):
            d.rectangle((0 if x != 6 else 28, 0, 3 if x != 6 else 31, 29), fill="#604f43")
        if x in (5, 10):
            d.rectangle((5, 3, 26, 22), fill="#5d4b39")
            d.rectangle((7, 5, 24, 19), fill="#b69d58")
            for off in (8, 12, 16, 20, 24):
                d.line((off, 5, off, 19), fill="#6d6048")
            d.line((7, 12, 24, 12), fill="#6d6048")
        elif x in (7, 11):
            d.rectangle((7, 3, 25, 31), fill="#564034")
            d.rectangle((10, 5, 22, 30), fill="#2e3434")
            d.line((8, 30, 24, 30), fill="#a7a08c", width=2)

def foliage(d, rng, col):
    if col in (0, 1, 2, 3, 4, 5):
        # Tea hedges tile across; caps stop a cultivated row.
        left = 3 if col in (0,3) else 0
        right = 28 if col in (2,5) else 31
        d.rectangle((left, 21, right, 27), fill="#564b35")
        d.polygon(((left,12),(right,12),(right,22),(left,22)), fill="#35503a")
        dark = col>=3
        for x in range(left, right+1, 3):
            top=8+rng.randrange(5)
            end=min(x+5,right)
            d.polygon(((x,top+3),(min(x+2,end),top),(end,top+1),(end,19),(x,21)), fill=rng.choice(["#426441","#537442","#5d7b4b"] if dark else ["#557b49","#678a4a","#769351"]))
            d.line((x,top+5,min(x+2,end),top+4), fill="#8e9b57")
            d.point((x,top+9), fill="#425941")
    elif col in (6, 7, 8):
        for x in (6, 11, 18, 20, 24):
            y = rng.randrange(11, 24)
            d.line((x, 30, x+(x%4)-2, y), fill="#384b3b", width=2)
            d.line((x, 29, x+(x%4)-2, y+4), fill="#879155")
            if col == 7:
                d.point((x+1,y), fill="#c6b66e")
    elif col in (9, 10, 11):
        d.polygon([(2,24),(4,15),(12,8),(24,12),(30,20),(29,26),(17,29)], fill="#5c6768", outline="#3c484c")
        d.polygon([(5,16),(13,10),(23,13),(26,17),(16,19),(9,20)], fill="#92938a")
        d.line((16,20,22,27), fill="#464d4b")
    else:
        d.line((14, 30, 15, 20, 19, 11), fill="#635948", width=3)
        for bx,by,w in ((8,21,8),(19,15,10),(11,9,7),(22,5,8)):
            d.line((15,20,bx,by-2), fill="#635948", width=2)
            d.polygon([(bx-w//2,by-1),(bx-2,by-4),(bx+2,by-4),(bx+w//2,by-1),(bx+3,by+1),(bx-3,by+1)], fill="#3a5d52")
            d.line((bx-2,by-4,bx+2,by-4), fill="#658473", width=2)

def crossing(d,rng,col):
    if col in (0,1,2,3,4,5):
        floor(d,rng,"summit_slabs" if col>=3 else "slabs",0)
        if col in (0,3): a,b=1,4
        elif col in (2,5): a,b=27,30
        else: a,b=-1,-2
        if a>=0:
            d.rectangle((a,0,b,31),fill="#545c5a")
            d.line((a,0,a,31),fill="#d9d4ba")
        if col >= 3:
            for y in (6,14,22,30):
                d.line((4,y,27,y), fill="#626972", width=2)
                d.line((4,y-2,27,y-2),fill="#c0c0b6")
    elif col in (6,7,8,9,10,11):
        d.line((0,19,31,19),fill="#4b534c",width=3)
        d.line((0,15,31,15),fill="#b7b49f",width=3)
        for x in ([3,28] if col in (6,8) else [2,16,29]):
            d.rectangle((x-1,12,x+1,24),fill="#7c8178")
            d.line((x-1,12,x+1,12),fill="#c2bda2")
    else:
        for y in (0,7,14,21,28):
            d.rectangle((0,y,31,y+2), fill="#687073")
            d.line((0,y,31,y),fill="#c2c1ad")
        if col in (12,15):
            x=3 if col==12 else 28
            d.line((x,0,x,31),fill="#535c5e",width=2)

def willow():
    """A two-cell native willow, whose foot belongs on the blocked lakeshore."""
    tree = Image.new("RGBA", (64, 64))
    d = ImageDraw.Draw(tree)
    rng = random.Random(1334)
    d.ellipse((10,51,56,63), fill=(34,53,45,124))
    d.polygon(((23,62),(29,50),(31,24),(37,21),(36,47),(40,59),(45,62)),fill="#544438")
    d.line(((28,60),(34,45),(35,28)), fill="#826446", width=3)
    for end in ((17,21),(18,26),(45,20),(47,31),(35,13)):
        d.line(((32,46),(34,28),end),fill="#65503e",width=3)
    clumps=[(5,11,24,28),(11,5,28,20),(22,2,44,17),(36,6,53,25),(48,12,61,29),(25,9,45,30),(17,15,34,32)]
    for x,y,u,v in clumps:
        d.polygon(((x,y+5),(x+5,y+1),(u-5,y),(u,y+6),(u-1,v-4),(u-6,v),(x+2,v-3)),fill="#385c41")
        d.polygon(((x+2,y+7),(x+6,y+3),(u-6,y+2),(u-3,y+5),(u-8,y+11),(x+4,y+13)),fill="#638145")
    for x in range(7,60,2):
        y = rng.randrange(18,28)
        k = rng.randrange(36,55)
        drift = -1 if x<32 else 2
        shade=rng.choice(["#55773f","#6e8d47","#3b6540","#879953","#476c3f"])
        d.line(((x,y),(x+drift,y+12),(x+drift+1,k)),fill=shade)
        d.point((x+drift+1,k+1),fill="#3a643e")
    tree.save(ROOT/"assets/art/props/hangzhou/lakeside_willow.png", optimize=True)

def jixian_coping(d, rng, side):
    # Pale cap over dark, wet granite; coordinates on the water cell.
    def xy(t, inset):
        return {"E": (31 - inset, t), "S": (t, 31 - inset), "W": (inset, t)}[side]
    for t in range(32):
        broken = t % 11 == 0
        shades = ("#acb09d", "#909985", "#858e7e", "#556969", "#344e54", "#44777c")
        for k, shade in enumerate(shades):
            d.point(xy(t, k), fill="#737c72" if k < 3 and broken else shade)
    for t in range(6, 32, 9):
        d.point(xy(t, 7), fill="#659596")


def jixian_stone(d, rng, bridge):
    # Larger, hand-scored rectangular grey slabs, not the old tan plaza pattern.
    for cy in ((16, 24) if bridge else (0, 8, 16, 24)):
        for x in range(-(cy // 8 % 2) * 9, 32, 18):
            d.rectangle((x, cy, x+16, cy+6), fill=rng.choice(["#9ea79a", "#949f92", "#aab0a2"]))
            d.line((x+1, cy+1, x+13, cy+1), fill="#b1b8a6")
    if bridge:
        d.rectangle((0, 14, 31, 17), fill="#4d6464")
        d.line((0, 16, 31, 16), fill="#c0c4b3")
        for x in (0, 15, 30):
            d.line((x, 14, x, 17), fill="#788579")
    else:
        d.rectangle((0, 0, 31, 2), fill="#737e77")
        d.line((0, 2, 31, 2), fill="#bbbbaa")


def jixian_lotus(d, rng, flower):
    for x, y, w in ((10, 5, 12), (20, 13, 8), (3, 17, 9), (16, 24, 10)):
        x += rng.randrange(-1, 2)
        d.line((x - 2, y + 5, x + w + 1, y + 5), fill="#689a96")
        d.ellipse((x, y, x + w, y + 5), fill="#466d57")
        d.ellipse((x, y - 1, x + w, y + 3), fill="#74885d")
        d.line((x+w//2, y+1, x+w-1, y-1), fill="#3d7680")
        d.point((x+2, y), fill="#a1a47b")
    if flower:
        for x, y in ((15, 8), (9, 20)):
            d.line((x, y+2, x, y+6), fill="#5f846c")
            d.polygon([(x-4,y), (x-3,y-4), (x-1,y-2), (x,y-5), (x+2,y-2),
                       (x+4,y-4), (x+4,y), (x+1,y+3), (x-2,y+2)], fill="#c38294")
            d.line((x-2,y,x+2,y), fill="#e3aeb0")
            d.point((x,y-1), fill="#e4c38f")


if __name__ == "__main__":
    for i,name in enumerate(PALETTES):
        for variant in range(2):
            cell((i % 8)*2+variant, i//8, f"{name}_{variant}", lambda d,r,n=name,v=variant: floor(d,r,n,v), PALETTES[name][0])
    for row,style in ((2, "shore"), (3, "path"), (4, "cliff")):
        for mask in range(1,16):
            cell(mask,row,f"{style}_nesw_{mask}",lambda d,r,m=mask,s=style:sides(d,r,m,s))
    for x in range(4):
        cell(8+x,1,f"shore_inner_{x}",lambda d,r,x=x:cut_corner(d,r,x))
    building_parts = "roof_left roof_middle roof_right roof_ridge wall_left wall_lattice wall_right wall_door table stone_lodge lodge_window lodge_door roof_low_left roof_low_right drying_table map_table".split()
    plants = "tea_start tea_middle tea_end tea_start_dark tea_middle_dark tea_end_dark reeds reeds_gold reed_cluster granite_boulder granite_sliver granite_cluster pine pine_lean pine_low pine_large".split()
    bridge_parts = "bridge_left bridge_deck bridge_right stair_left stair_deck stair_right rail_start rail_run rail_end rail_aged_start rail_aged_run rail_aged_end step_left step_mid step_join step_right".split()
    for row, names, fn in ((5, building_parts, wall),(6,plants,foliage),(7,bridge_parts,crossing)):
        for x,name in enumerate(names):
            base = PALETTES["summit_slabs" if x>=3 else "slabs"][0] if row==7 and x<6 else (0,0,0,0)
            cell(x,row,name,lambda d,r,x=x,fn=fn:fn(d,r,x),base)
    for pos, side in [((12,1),"E"), ((13,1),"S"), ((14,1),"W")]:
        cell(*pos,"jixian_coping_"+side.lower(),lambda d,r,side=side:jixian_coping(d,r,side))
    for pos, name in [((15,1),"bridge"), ((0,2),"landing")]:
        cell(*pos,"jixian_"+name,lambda d,r,name=name:jixian_stone(d,r,name=="bridge"),(0,0,0,0) if name=="bridge" else "#758478")
    cell(0,3,"jixian_lotus",lambda d,r:jixian_lotus(d,r,True))
    cell(0,4,"jixian_pads",lambda d,r:jixian_lotus(d,r,False))
    # Register occupied cells only. No margin or spacing.
    (ROOT/"assets/art/props/hangzhou").mkdir(parents=True, exist_ok=True)
    willow()
    ATLAS.save(DIR/"hangzhou_native.png", optimize=True)
    (DIR/"hangzhou_native_index.json").write_text(json.dumps({"cell_size":32,"columns":COLS,"rows":ROWS,"mask":"N=1, E=2, S=4, W=8. Inner corners NW, NE, SW, SE.","tiles":INDEX}, indent=2)+"\n")
    tres = ['[gd_resource type="TileSet" format=3]', '', '[ext_resource type="Texture2D" path="res://assets/art/tilesets/hangzhou_native.png" id="1"]', '', '[sub_resource type="TileSetAtlasSource" id="Cells"]', 'texture = ExtResource("1")', 'texture_region_size = Vector2i(32, 32)']
    for x,y in sorted(INDEX.values(),key=lambda xy:(xy[1],xy[0])):
        tres.append(f"{x}:{y}/0 = 0")
    tres += ['', '[resource]', 'tile_size = Vector2i(32, 32)', 'sources/0 = SubResource("Cells")']
    (ROOT/"assets/tilesets/hangzhou_native.tres").write_text("\n".join(tres)+"\n")
