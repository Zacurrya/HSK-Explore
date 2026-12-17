"""Native, reusable Yuzhong street materials, separators and markings.

Opaque ground, then alpha curb/marking layers. Every cell is 32 px at 1:1.
Generate together with build_yuzhong_link.py; the atlas index is exported too.
"""
import base64
import json
import struct
from pathlib import Path
from random import Random
from PIL import Image, ImageDraw

ROOT = Path(__file__).resolve().parents[2]
S = 32
WIDTH = 12
STONE = ["#999390", "#918f90", "#939395", "#969298"]
WHITE = "#e6ddc2"
YELLOW = "#f6be68"
INK = "#222e41"
TRACK = "#426b69"
KERB = "#c8b9a6"
REF = '[ext_resource type="TileSet" path="res://assets/tilesets/yuzhong.tres" id="Yuzhong"]'
TILES = {}


def tile(name, base=None):
    im = Image.new("RGBA", (S, S), base)
    TILES[name] = im
    return ImageDraw.Draw(im)


def speckle(d, r, palette, n, w=3):
    for i in range(n):
        x, y = r.randrange(32), r.randrange(32)
        d.line((x, y, x + r.randrange(w), y), r.choice(palette))


def grounds():
    r = Random(875)
    for i in range(4):
        d = tile(f'paving{i}', '#706f78')
        for y in (0, 16):
            for x in ([0] if y == 0 else [-16, 16]):
                d.rectangle((x+1, y+1, x+31, y+15), r.choice(STONE))
                d.line((x+1, y+1, x+31, y+1), '#ada69f')
                d.line((x+1, y+1, x+1, y+14), '#a29d99')
        speckle(d, r, ['#8b8787', '#7c797e', '#a9a7a1'], 19)
        if i == 1:
            d.line([(0,6),(3,7),(4,10),(8,12)], '#78757c')
            d.point((3,9),'#cbc4b0')
        d = tile(f'asphalt{i}', '#434958')
        speckle(d, r, ['#3e4554', '#404655', '#484e5c', '#4b505e'], 32)
        if i == 2:
            d.line([(1,26),(10,24),(12,21),(18,21),(24,17)], '#303949')
            d.line([(1,27),(10,25)], '#535863')
        d = tile(f'track{i}', TRACK)
        speckle(d, r, ['#3f6666', '#446d69', '#466d6a', '#49716e'], 28)
        d = tile(f'rock{i}', '#404151')
        for y in (0,8,16,24):
            for x in range(-(y//8%2)*8,32,16):
                d.rectangle((x,y,x+14,y+6),r.choice(['#525667','#656271','#625e65','#585765']))
                d.line((x,y,x+14,y), '#79717b')
        speckle(d, r, ['#484e60','#796f73','#50505a'], 14)
        d = tile(f'brick{i}', '#64606a')
        for y in range(0,32,8):
            for x in range(-(y//8%2)*8,32,16):
                d.rectangle((x,y,x+14,y+6),r.choice(['#83767b','#867778','#857a7d','#79707b']))
                d.line((x,y,x+14,y), '#93868a')
        speckle(d, r, ['#615e6e','#9b8984','#776b70'], 17)
        d = tile(f'garden{i}', '#36535a')
        for j in range(55):
            x,y=r.randrange(32),r.randrange(32)
            d.polygon([(x-2,y),(x+2,y-2),(x+1,y+1)],r.choice(['#273f4b','#4f6b65','#607960','#456560']))
    d = tile('steps', INK)
    for y in range(0,32,8):
        for i,c in enumerate(('#c2b599','#938e89','#938e89','#898686','#797380','#555461','#4c4d5b')):
            d.line((0,y+i,31,y+i), c)
    for sign,x in [('left',26),('right',2)]:
        d = tile('handrail_'+sign)
        for k,c in enumerate((INK,'#a49c90','#cfc3af','#817b75',INK)):
            d.line((x+k,0,x+k,31), c)
        d.rectangle((x-1,1,x+5,6), '#b1aba3',outline=INK)
    d = tile('terrace_cap')
    for i,c in enumerate(('#e0cbb1','#998f88','#aca29b','#aca29b','#786d73','#373748','#343342')):
        d.line((0,i,31,i),c)
    d.line((0,1,0,4), '#5d555b')
    d = tile('fence')
    for x in range(3,32,8):
        d.rectangle((x,8,x+2,29),INK)
        d.line((x,9,x,28),'#83888d')
    for y in (4,21,28):
        d.rectangle((0,y,31,y+3),INK)
        d.line((0,y,31,y),'#a5a4a0')
        d.line((0,y+1,31,y+1),'#6c7881')
    d.rectangle((0,1,4,31), '#414e60',outline=INK)
    d.rectangle((0,2,4,4), '#ebae6a')
    d = tile('utility_cover')
    d.ellipse((4,6,27,24), '#363c47',outline='#656275',width=2)
    d.ellipse((7,8,24,21),'#565663',outline='#242c3c')
    for i in range(9,22,4):
        d.line((i,16,i+3,12),'#292f3d')
    d = tile('tactile')
    d.rectangle((0,10,31,20),'#b39160')
    for x in range(2,32,8):
        for y in range(11,20,3):
            d.line((x,y,x+5,y),'#e4b675')
            d.line((x,y+1,x+5,y+1),'#997857')
    d = tile('tactile_end')
    d.rectangle((0,10,31,20),'#b39160')
    for x in range(1,32,4):
        for y in range(11,20,3):
            d.rectangle((x,y,x+1,y+1),'#e4b675')


def lines():
    r = Random(735)
    def turn(key, im):
        for n,a in zip('NESW',[0,-90,180,90]):
            TILES[key+n] = im.rotate(a)
    for shape in ('kerb','grate','separator','dashes','broken','double','zebra','yield','symbol','arrow','stud','bay','stop'):
        im = Image.new("RGBA",(32,32))
        d = ImageDraw.Draw(im)
        if shape in ('kerb','grate','separator'):
            d.rectangle((0,0,31,8),'#303b4a')
            for k,c in enumerate((KERB,'#a29d98','#a29d98','#857f81','#62616b','#424550')):
                d.line((0,k,31,k),c)
            d.line((0,0,0,4),'#616472')
            if shape=='grate':
                d.rectangle((4,5,28,12), '#696770', outline=INK)
                for x in range(6,28,3):
                    d.line((x,6,x,11),INK,width=2)
            if shape=='separator':
                d.rectangle((0,0,31,4), '#797a77')
                d.line((0,0,31,0), '#abaea5')
                for x in (11,):
                    d.rectangle((x,1,x+4,4),YELLOW)
                d.line((17,0,17,4), '#515565')
                d.rectangle((0,8,31,8),'#aaa99c')
        if shape in ('dashes','broken'):
            for x in range(2,32,16):
                d.rectangle((x,2,x+9,4), WHITE if shape=='dashes' else '#74b4a0')
        if shape=='double':
            d.rectangle((0,0,31,1),YELLOW)
            d.rectangle((0,4,31,5),YELLOW)
        if shape=='zebra':
            for y in (2,18):d.rectangle((0,y,31,y+6),'#d6d0ba')
            for _ in range(20):
                d.point((r.randrange(32),r.randrange(6)+r.choice([2,18])), '#c8bfb2')
        if shape=='yield':
            d.line((0,0,31,0),WHITE,2)
            for x in (4,20):
                d.polygon([(x,4),(x+10,4),(x+5,10)],WHITE)
        if shape=='symbol':
            for x in (7,24):
                d.ellipse((x-5,15,x+5,25),outline=WHITE,width=2)
            d.line([(7,20),(11,11),(16,20),(7,20),(16,20),(21,11),(11,11)],WHITE,width=2)
            d.line([(9,8),(14,8)],WHITE,width=2)
            d.line([(24,20),(20,7),(25,7)],WHITE,width=2)
        if shape=='arrow':
            d.polygon([(13,27),(13,14),(8,14),(15,4),(23,14),(18,14),(18,27)],WHITE)
        if shape=='stud':
            d.line((0,0,31,0),'#97a49a')
            d.line((12,1,16,1),'#b7aa85')
        if shape=='bay':
            d.rectangle((0,0,31,2),YELLOW)
        if shape=='stop':
            d.rectangle((0,0,31,3),WHITE)
        turn(shape+'_',im)
    # Asphalt and trimmed corners. The walking side is outside the painted turn.
    for kind, surface in [('cycle',TRACK),('street','#434958')]:
        for curve in ('in','out'):
            im=Image.new("RGBA",(32,32))
            d=ImageDraw.Draw(im)
            if curve=='in':
                d.rectangle((0,0,31,31),surface)
                for radius, color in ((21,INK),(18,'#968e87'),(14,KERB),(12,'#98918d')):
                    d.ellipse((-radius,-radius,radius,radius), color)
            else:
                d.rectangle((0,0,31,31),'#98918d')
                for radius,color in ((33,KERB),(30,'#786f6c'),(27,INK),(25,surface)):
                    d.ellipse((31-radius,31-radius,31+radius,31+radius),color)
            turn(kind+'_'+curve+'_',im)


def junction_kit():
    """Appended atlas entries keep IDs used by other authored rooms intact."""
    r=Random(191)
    for i in range(4):
        # At a conflict a flush muted resin treatment replaces raised islands.
        d=tile('conflict'+str(i),'#4a6162')
        speckle(d,r,['#4f6564','#485c60','#465b60','#526566'],34)
        d=tile('apron'+str(i),'#62756f')
        speckle(d,r,['#64766f','#596c69','#677973'],28)
    for key in ('warning','cross_edge','teeth','cycle_zebra','arterial','market_mid','cycle_mid',
                'cycle_offset','bike','small_arrow','apron_edge','cycle_radius','street_radius'):
        im=Image.new('RGBA',(32,32))
        d=ImageDraw.Draw(im)
        if key=='warning':
            d.rectangle((0,0,31,6),'#b19770')
            for x in range(2,32,4):
                for y in (1,4): d.rectangle((x,y,x+1,y+1),'#dac19a')
        elif key=='cross_edge':
            for x in (3,20):
                d.rectangle((x,1,x+6,3),'#ced6c4')
        elif key=='teeth':
            for x in (4,19):
                d.polygon([(x,4),(x+8,4),(x+4,10)],'#d9d2bc')
        elif key=='cycle_zebra':
            for y in (2,18): d.rectangle((0,y,31,y+4),'#b6c7b6')
        elif key=='arterial':
            for y in (0,4): d.line((0,y,31,y),'#d7ac68',2)
        elif key=='market_mid':
            d.line((7,16,24,16),'#c6a76a',2)
        elif key in ('cycle_mid','cycle_offset'):
            y=1 if key=='cycle_mid' else 16
            d.line((7,y,21,y),'#7b9c91',2)
        elif key in ('small_arrow','bike'):
            c='#cfcdb7' if key=='small_arrow' else '#c3d0bd'
            d.polygon([(14,25),(14,13),(9,13),(16,6),(22,13),(18,13),(18,25)],c)
        elif key=='apron_edge':
            d.line((0,0,31,0),'#b7b5a0',2)
        elif key.endswith('_radius'):
            # Only replace a convex, road-side outside corner. The mask is
            # transparent on the inside, so it cannot leave a square stamp.
            curve=12
            mask=Image.new('L',(32,32))
            m=ImageDraw.Draw(mask);m.rectangle((0,0,curve,curve),255)
            m.ellipse((0,0,2*curve,2*curve),0)
            im.paste('#929090',(0,0,32,32),mask)
            d.arc((1,1,2*curve-1,2*curve-1),180,270,fill='#b5aea2',width=2)
        for n,a in zip('NESW',(0,-90,180,90)):
            dst=im.rotate(a)
            if key=='bike' and n in 'EW':
                # Keep the road glyph upright, then add a small chevron AT
                # the correct end, not a bicycle silhouette pointing north.
                dst=Image.new('RGBA',(32,32)); b=ImageDraw.Draw(dst)
                c='#bed0bd'
                for x in (7,19): b.ellipse((x-4,14,x+4,22),outline=c)
                b.line([(7,18),(10,11),(14,18),(7,18),(15,11),(10,11)],c)
                b.line([(19,18),(16,9),(19,9)],c,2);b.line((8,9,12,9),c,2)
                b.line([(25,12),(29,16),(25,20)],c,2)
                if n=='W': dst=dst.transpose(Image.Transpose.FLIP_LEFT_RIGHT)
            TILES[key+'_'+n]=dst
    for code,vertical in [('H',False),('V',True)]:
        im=Image.new('RGBA',(32,32));d=ImageDraw.Draw(im)
        d.line((2,6,2,26),'#c1c6b0',2)
        d.line((2,26,8,26),'#c1c6b0',2)
        TILES['stall_'+code]=im.rotate(-90) if vertical else im


    # Quarter-turn track divider at a 32 px radius. Split the painted sweep
    # at grid lines: edits stay in TileMapLayer, not a baked road background.
    # x_shift=16 is for the wider outer/east protected track.
    for corner,angles in {'NW':(180,270),'NE':(270,360),'SE':(0,90),'SW':(90,180)}.items():
        for shift in (0,16):
            plate=Image.new('RGBA',(96,96));dr=ImageDraw.Draw(plate)
            cx=(32 if 'W' in corner else 0)+shift
            cy=32 if 'N' in corner else 0
            for start in range(angles[0],angles[1],30):
                dr.arc((cx-32,cy-32,cx+32,cy+32),start,start+13,'#7b9c91',2)
            for i in range(3):
                for j in range(2):
                    patch=plate.crop((i*32,j*32,(i+1)*32,(j+1)*32))
                    if patch.getbbox(): TILES[f'curve_{corner}_{shift}_{i}_{j}']=patch

def export():
    TILES.clear()
    grounds()
    lines()
    junction_kit()
    folder = ROOT/'assets/art/tilesets'
    atlas=Image.new('RGBA',(S*WIDTH,S*((len(TILES)+WIDTH-1)//WIDTH)))
    index={}
    for n,(key,im) in enumerate(TILES.items()):
        x,y=n%WIDTH,n//WIDTH
        index[key]=[x,y]
        assert im.size==(S,S) and im.getbbox()
        if key[:-1] in ['paving','asphalt','track','rock','brick','garden']:
            assert im.getchannel('A').getextrema()==(255,255)
        atlas.paste(im,(x*S,y*S))
    atlas.save(folder/'yuzhong.png',optimize=True)
    (folder/'yuzhong_index.json').write_text(json.dumps(index,indent=1)+'\n')
    config='''[gd_resource type="TileSet" format=3]

[ext_resource type="Texture2D" path="res://assets/art/tilesets/yuzhong.png" id="Art"]

[sub_resource type="TileSetAtlasSource" id="Pavement"]
texture = ExtResource("Art")
texture_region_size = Vector2i(32, 32)
'''
    config += ''.join(f'{x}:{y}/0 = 0\n' for x,y in index.values())
    config += '\n[resource]\ntile_size = Vector2i(32, 32)\nsources/0 = SubResource("Pavement")\n'
    (ROOT/'assets/tilesets/yuzhong.tres').write_text(config)
    return index


def layer(label, group, pos=(0,0)):
    index={name:divmod(n,WIDTH)[::-1] for n,name in enumerate(TILES)}
    raw=b"\x00\x00"+b"".join(struct.pack("<6h",x,y,0,*index[material],0)
                            for (x,y),material in sorted(group.items()))
    return f'''[node name="{label}" type="TileMapLayer" parent="Environment"]
position = Vector2{pos}
texture_filter = 1
tile_set = ExtResource("Yuzhong")
tile_map_data = PackedByteArray("{base64.b64encode(raw).decode()}")

'''


def repeat(label, kind, w, h, x=0,y=0):
    rng=Random(842)
    return layer(label,{(i,j):kind+str(rng.randrange(4)) for i in range(w) for j in range(h)},(x,y))
