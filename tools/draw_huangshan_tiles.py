"""Source of the Huangshan pixel art. Run explicitly from the project with Pillow."""
import json
from pathlib import Path
from random import Random

from PIL import Image, ImageDraw

ROOT = Path(__file__).resolve().parents[1]
ART = ROOT/'assets/art'
COLS, ROWS = 16, 6
atlas = Image.new("RGBA", (32*COLS, 32*ROWS))
tiles = {}


def cell(name, painter, *args):
    n = len(tiles)
    x, y = n % COLS, n // COLS
    tile = Image.new('RGBA', (32, 32))
    painter(ImageDraw.Draw(tile), Random(577+n), *args)
    assert name not in tiles and tile.getbbox() and y < ROWS, name
    atlas.paste(tile, (x*32, y*32))
    tiles[name] = [x, y]


grounds = {
    "flag": ("#a69f8b", "#a9a18e", "#b5ae9a", "#878574"),
    "dust": ("#b7986e", "#c1a178", "#c7ac7e", "#947e60"),
    "wood": ("#ad7853", "#b77e56", "#c89062", "#85543d"),
    "slab": ("#9da6a2", "#a7aca5", "#b4b9ad", "#778587"),
    "moss": ("#335648", "#426351", "#658056", "#294b42"),
    "granite": ("#5d6d77", "#72808a", "#8d999c", "#404e60"),
    "porcelain": ("#c2cfcb", "#c0cecd", "#d2dcd5", "#9bacac"),
    "mist": ("#aac9d2", "#b9d2d9", "#c5ddd9", "#a2bfcd"),
}


def ground(d, r, key):
    base, main, light, dark = grounds[key]
    d.rectangle((0, 0, 31, 31), base)
    if key in ('flag', 'slab', 'wood', 'porcelain'):
        h = 8 if key == 'wood' else 16
        w = 16 if key == 'porcelain' else 32
        for y in range(0, 32, h):
            for x in range(-(y//h % 2)*w//2, 32, w):
                d.rectangle((x, y, x+w-1, y+h-1), r.choice((base, main)))
                d.line((x, y, x+w-1, y), light)
                d.line((x, y+h-1, x+w-1, y+h-1), dark)
                d.line((x, y+1, x, y+h-2), dark)
                if key == 'wood':
                    d.line((x+4, y+2, x+22, y+2), main)
                    d.point((x+2, y+4), dark)
                elif key != "porcelain":
                    for _ in range(4):
                        px, py = x+r.randrange(3, w-4), y+r.randrange(2, h-2)
                        d.line((px, py, px+2, py), r.choice((main, light, base)))
        return
    if key == 'granite':
        for x in (0, 9, 23):
            w = (9, 14, 9)[(0, 9, 23).index(x)]
            mid = r.randrange(6, 22)
            d.polygon(((x, 0), (x+w-1, 0), (x+w-5, mid), (x+2, mid+3), (x, 31)), main)
            d.line(((x+w-1, 0), (x+w-4, mid), (x+w-1, 31)), dark, 2)
            d.line(((x+2, 0), (x+2, mid-2), (x+5, mid-4)), light)
    for _ in range(16 if key != 'moss' else 50):
        x, y = r.randrange(2, 29), r.randrange(2, 30)
        hue = r.choice((base, main, main, light, dark))
        if key == 'moss':
            d.rectangle((x-1, y-1, x+2, y+1), hue)
            d.line((x-1, y, x-2, y-2), hue)
        else:
            d.line((x, y, min(x+r.randint(4, 13) if key == 'mist' else x+2, 30), y), hue)


def trim(d, r, style, mask):
    palette = ('#725940', '#967952', '#d2b384') if style == 'earth' else ('#394858', '#68757d', '#d2cbaa')
    if mask < 0:
        i = -1-mask
        for k, colour in enumerate(palette):
            points = []
            for x, y in [(0, k+1), (k+1, 0)]:
                points.append((31-x if i%2 else x, 31-y if i >= 2 else y))
            d.line(points, colour)
    else:
        for i in range(4):
            if not mask & 1 << i:
                continue
            for t in range(32):
                for k, colour in enumerate(palette):
                    b = k + (k == 2 and style == "earth" and t%8 in (3,4))
                    d.point(((t, b), (31-b, t), (t, 31-b), (b, t))[i], colour)


def steps(d, r, side, section):
    for y in range(0, 32, 8):
        d.rectangle((0, y, 31, y+7), "#a6a899")
        d.rectangle((0, y+5, 31, y+7), "#667174")
        d.line((0, y+4, 31, y+4), "#dddbc4")
        d.line((0, y+7, 31, y+7), "#444f57")
        d.line((17, y, 17, y+4), "#929a90")
    if section != 'run':
        y = 0 if section == 'top' else 28
        d.rectangle((0, y, 31, y+3), "#dbbd86")
        d.line((0, y, 31, y), "#694d3c")
    if side != 'mid':
        x = 0 if side == "l" else 26
        d.rectangle((x, 0, x+5, 31), "#4e565e")
        d.rectangle((x+1, 0, x+3, 31), "#bbb9a5")
        y = 3 if section == 'top' else 24
        d.rectangle((x, y, x+5, y+5), "#686356", "#424646")
        d.rectangle((x+1, y, x+4, y+1), "#f4d49c")


def rail(d, r, side):
    x0, x1 = 4 if side == 'l' else 0, 27 if side == 'r' else 31
    for y in (16, 23):
        d.rectangle((x0, y, x1, y+3), "#513a34")
        d.line((x0, y, x1, y), "#ca8650")
    for x in ([4, 26] if side == 'r' else [4]):
        d.rectangle((x-3, 10, x+3, 30), "#523a32")
        d.rectangle((x-2, 10, x, 29), "#a36648")
        d.rectangle((x-4, 9, x+4, 12), "#e5c889", "#695447")


def house(d, r, key):
    if key.startswith("roof"):
        for x in range(0, 32, 4):
            rise = (7-x//4 if key == 'roof_l' else x//4 if key == 'roof_r' else 0)
            for y in range(6, 33, 6):
                d.rectangle((x, y-rise, x+3, y+5-rise), "#2d3645")
                d.line((x+1, y-rise, x+1, y+4-rise), "#596878")
                d.line((x+1, y-rise, x+1, y+2-rise), "#829095")
            d.rectangle((x, 6-rise, x+3, 10-rise), "#445264")
            d.line((x, 6-rise, x+3, 6-rise), "#98a4a4")
            d.rectangle((x, 28-rise, x+3, 31-rise), "#292b36")
            d.line((x, 28-rise, x+3, 28-rise), "#9d8b71")
        return
    d.rectangle((0, 0, 31, 31), "#d2c5a3" if key not in ("clinic","plus") else "#d6e0da")
    d.rectangle((0, 0, 31, 4), "#574441")
    d.rectangle((0, 24, 31, 31), "#6f6355" if key not in ("clinic","plus") else "#448488")
    d.line((0, 25, 31, 25), "#9e967c")
    if key == "partition":
        d.rectangle((0, 0, 31, 31), "#879b96")
        d.rectangle((4, 0, 27, 31), "#bdd2cb")
        d.rectangle((7, 0, 9, 31), "#d6e1d3")
    elif key in ("post_l", "post_r", "panel"):
        x = 25 if key == 'post_r' else 0
        d.rectangle((x, 0, x+6, 31), "#533839")
        d.rectangle((x+1, 5, x+3, 29), "#945b3d")
    elif key in ("window", "lightbox", "clinic"):
        d.rectangle((2, 5, 29, 23), "#624444")
        d.rectangle((4, 7, 27, 21), "#f4bc73" if key == "window" else "#8ec4c1")
        for x in (4, 12, 19, 26):
            d.line((x, 7, x, 21), "#553839")
            d.line((x+2, 7, x+2, 12), "#ffdda2" if key == "window" else "#d0e9d6")
        d.line((4, 13, 27, 13), "#614b44")
    elif key == "plus":
        d.rectangle((7, 11, 24, 16), "#29816d")
        d.rectangle((13, 5, 18, 22), "#29816d")
    elif key == 'door':
        d.rectangle((2, 3, 29, 31), "#774731")
        d.rectangle((5, 5, 26, 29), "#353b46")
        d.rectangle((4, 29, 27, 31), "#bf9765")


def detail(d, r, key):
    if key in ('bench', 'shelf', 'supplies', 'books', 'packs', 'cabinet', 'medical', 'counter', 'food'):
        wood = key not in ('cabinet','medical','bench')
        shade, panel, edge = ("#563634", "#a86343", "#e9af68") if wood else ("#325767", "#577e84", "#adcbc3")
        d.rectangle((0, 3, 31, 31), shade)
        d.rectangle((1, 4, 30, 28), panel)
        d.rectangle((0, 3, 31, 7), edge)
        d.rectangle((2, 12, 29, 25), shade)
        if key in ('counter','food','medical','cabinet','bench'):
            d.rectangle((0, 10, 31, 17), edge)
            d.line((0, 19, 31, 19), shade)
            d.rectangle((2, 21, 29, 27), panel)
            d.line((15, 21, 15, 27), shade)
        if key == "bench":
            d.rectangle((0, 3, 31, 28), "#414b51")
            for y in (4, 9, 17, 21):
                d.rectangle((0,y,31,y+2), "#996144")
                d.line((0,y,31,y),"#dfaa67")
            for x in (3,27):
                d.rectangle((x,3,x+1,15), "#4d5554")
        if key in ('shelf','books','supplies'):
            for x in range(3, 28, 5):
                d.rectangle((x, r.randint(11, 15), x+3, 24), r.choice(("#baa676","#ce683b","#7aa9a1","#5e7f7a")))
                d.line((x, 21, x+2, 21), "#f4d799")
        if key == "packs":
            for x, c in ((4,"#497e7c"),(17,"#cf653d")):
                d.rounded_rectangle((x, 10, x+10, 24), 2, c, shade)
                d.rectangle((x+2, 18, x+8, 22), "#c7ac7a")
                d.point((x+5, 19), shade)
        if key in ('medical','food'):
            for x in (4, 12, 20):
                d.rectangle((x, 6, x+5, 13), "#e8e4ce")
                d.rectangle((x+1, 4, x+4, 6), "#64a996" if key == 'medical' else "#ba543a")
    elif key in ("shrubs","flowers","rock"):
        d.ellipse((2, 12, 30, 31), "#213e3c")
        if key == "rock":
            d.polygon(((2,20),(4,10),(15,4),(25,6),(30,19),(23,26),(12,28)), "#626977", "#374653")
            d.polygon(((4,12),(15,4),(25,6),(19,14),(12,17)), "#969995")
            d.line(((13,27),(13,17),(19,13),(24,7)), "#4d5664")
        else:
            for _ in range(36):
                x, y = r.randint(3,26),r.randint(5,24)
                d.rectangle((x-2,y,x+3,y+4),r.choice(("#53774c","#345c4c","#739456")))
            if key == "flowers":
                for _ in range(13):
                    x, y = r.randint(3,26),r.randint(6,23)
                    d.rectangle((x,y,x+2,y+1),"#f8be75")
    elif key.startswith("arrow"):
        up = key == "arrow_up"
        for y in (7,14):
            verts = [(6,y+7),(15,y),(25,y+7)] if up else [(6,y),(15,y+7),(25,y)]
            d.line(verts,"#634d3d",6)
            d.line(verts,"#ffba54" if up else "#f7e9bf",3)
    elif key == "lantern":
        d.line((16,0,16,31),"#713f30",3)
        d.rectangle((11,6,21,25),"#edac4b")
        d.rounded_rectangle((7,8,25,23),6,"#bf3e32","#632d33")
        d.rectangle((10,10,12,20),"#f7713a")
        d.line((17,9,17,22),"#e76033")
    elif key == "map":
        for x in [3,25]:
            d.rectangle((x, 6, x+3, 31), "#603f30")
        d.rectangle((0, 3, 31, 23), "#885739", "#4e3933")
        d.rectangle((3, 6, 28, 20), "#b0b77a")
        d.line(((6,19),(15,16),(11,12),(22,8)), "#ffefbd",2)
        d.rectangle((21,7,23,9), "#c04338")


def pine():
    im = Image.new("RGBA", (96,96))
    d, r = ImageDraw.Draw(im), Random(846)
    trunk = [(41,93),(38,80),(48,59),(47,50),(40,42),(55,29),(61,16)]
    for width, shift, color in [(9,0,"#203434"),(6,-1,"#66483b"),(2,-3,"#a57953")]:
        d.line([(x+shift,y) for x,y in trunk], color, width, joint='curve')
    for points in [[(47,54),(60,56),(76,50),(88,41)],[(46,59),(36,61),(19,52)],
                   [(40,44),(29,39),(22,28)],[(54,32),(70,30),(80,17)],[(42,87),(26,93)],[(39,78),(47,89),(62,94)]]:
        d.line(points,"#273a36",5)
        d.line(points,"#926445",2)
    for x,y,w in [(14,50,15),(30,53,11),(71,47,20),(85,38,9),(20,26,17),(41,34,14),(77,15,13),(53,12,18)]:
        for k,(c,yy) in enumerate([("#193f3a",4),("#275646",1),("#417252",-2),("#678b53",-5)]):
            for dx in range(-w+k*2,w-k*2,3):
                q = y+yy+round(5*(dx/w)**2)+r.randint(-2,1)
                d.rectangle((x+dx,q-2,x+dx+4,q+2),c)
                d.point((x+dx+1,q-3),c)
    path = ART/"props/huangshan"
    path.mkdir(parents=True,exist_ok=True)
    im.save(path/"ridge_pine.png", optimize=True)


def sunrise():
    """One uninterrupted horizon, rising sun over the eastern shoulder."""
    width, height = 1088, 128
    im = Image.new("RGB", (width,height))
    d, r = ImageDraw.Draw(im), Random(9582)
    for y, colour in enumerate(["#8eabbf","#a9bbc3","#c9c6bf","#efcda6","#f3d59e","#f3debb","#f5e2bd","#f8e2c8"]):
        d.rectangle((0,16*y,width,height), colour)
    d.ellipse((723,18,773,68), "#fff5cd")
    for _ in range(76):
        x,y = r.randrange(width),r.randrange(14,80)
        d.line((x,y,x+r.randrange(12,81),y), r.choice(("#f3d5bc","#ffe5bf")))
    for depth,(base,lit,mist) in enumerate([("#9e98a6","#cbb2a7","#c5c1bf"),
            ("#657f91","#b59c86","#bac7ce"),("#405c70","#718788","#a6bfce")]):
        x = -40
        while x < width:
            w = r.randint(46,118)
            apex = r.randint(8,60) + 18*depth
            if abs(x+w//2-748) < 80:
                apex += 38
            cx = x+w//2
            points = [(x-22,128),(cx-23,apex+37),(cx-16,apex+29),(cx-13,apex+12),
                      (cx-7,apex+3),(cx+5,apex),(cx+9,apex+11),(cx+16,apex+20),
                      (cx+17,apex+37),(cx+27,apex+41),(x+w+28,128)]
            d.polygon(points,base)
            # Broken secondary needles and weathered ledges.
            for _ in range(r.randint(2,5)):
                px = cx + r.randint(-22,21)
                py = apex+r.randint(13,39)
                d.polygon(((px-6,py+34),(px-3,py+3),(px+2,py),(px+5,py+18),(px+12,py+38)),base)
                d.line(((px,py+1),(px+2,py+1),(px+3,py+11)),lit)
            side = 1 if cx < 748 else -1
            for dx in [0,6,11]:
                px = cx+side*dx
                yy = apex+(2*dx if dx else 3)
                d.polygon([(px,yy),(px+side*5,yy+4),(px+side*9,yy+27),(px,yy+13)],lit)
            x += w
        for _ in range(250):
            x,y = r.randrange(-50,width),r.randint(75+depth*14,128)
            d.ellipse((x,y,x+r.randrange(42,141),y+r.randint(6,18)), mist)
    im.save(ART/"backgrounds/huangshan_dawn.png", optimize=True)


if __name__ == "__main__":
    for kind in grounds:
        for i in range(2):
            cell(f"{kind}_{i}",ground,kind)
    for style in ["earth","rim"]:
        for mask in range(1,16):
            cell(f"{style}_{mask}",trim,style,mask)
        for corner in range(4):
            cell(f"{style}_inner_{corner}",trim,style,-corner-1)
    for side in ["l","mid","r"]:
        for section in ["top","run","foot"]:
            cell(f"step_{section}_{side}",steps,side,section)
        cell("rail_"+side,rail,side)
    for name in "roof_l roof_mid roof_r post_l post_r panel window lightbox door clinic plus partition".split():
        cell(name,house,name)
    for name in "bench shelf supplies books packs cabinet medical counter food shrubs flowers rock arrow_up arrow_down lantern map".split():
        cell(name,detail,name)
    for name,(x,y) in tiles.items():
        alpha = atlas.getchannel('A').crop((x*32,y*32,(x+1)*32,(y+1)*32))
        if name.split('_')[0] in grounds or name.startswith("step_"):
            assert alpha.getextrema() == (255,255)
        if name.startswith(('rail_','earth_','rim_','roof_')):
            assert alpha.getextrema() == (0,255)
    assert len(tiles)==94
    # Pack only occupied cells; the remaining two cells stay transparent.
    atlas.save(ART/"tilesets/huangshan_native.png", optimize=True)
    index = dict(cell_size=32, columns=COLS, rows=ROWS, mask="N=1 E=2 S=4 W=8; inner NW NE SW SE", tiles=tiles)
    (ART/"tilesets/huangshan_native_index.json").write_text(json.dumps(index,indent=2)+"\n")
    body = ['[gd_resource type="TileSet" format=3]', '',
            '[ext_resource type="Texture2D" path="res://assets/art/tilesets/huangshan_native.png" id="1"]', '',
            '[sub_resource type="TileSetAtlasSource" id="Cells"]', 'texture = ExtResource("1")',
            'texture_region_size = Vector2i(32, 32)']
    body.extend(f"{x}:{y}/0 = 0" for x,y in tiles.values())
    body.extend(['','[resource]', 'tile_size = Vector2i(32, 32)', 'sources/0 = SubResource("Cells")'])
    (ROOT/'assets/tilesets/huangshan_native.tres').write_text('\n'.join(body)+'\n')
    pine()
    sunrise()
