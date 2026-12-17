"""Editor-only native layout for the Hubin One Park walk. Run with --replace to reauthor.
The surrounding lesson, guide, and spawn nodes remain manually editable in the host.
"""
from pathlib import Path
import base64, json, struct, random, re, sys
from PIL import Image, ImageDraw

ROOT = Path(__file__).resolve().parents[1]
PART = ROOT/'scenes/chapter_04_hangzhou/parts'
ART = ROOT/'assets/art/tilesets'
INDEX=json.loads((ART/'hangzhou_native_index.json').read_text())['tiles']
PROPS=json.loads((ART/'hangzhou_courtyard.json').read_text())
W,H=52,24
rng=random.Random(53314)
WILLOWS=[(70,163),(99,371),(68,520),(205,664),(540,693),(714,687),(1037,702),(1292,699),(1525,703),(390,199),(558,197),(686,214)]

# Screen top looks across the water to the western hills. Hubin’s park path
# stays behind its planted bank. Only the narrow pavilion access projects into
# the lake: don’t stretch a second broad slab towards the pavilion.
land=set()
def band(y, l, r):
    land.update((x,y) for x in range(l,r))
for y in range(H):
    if 3<=y<=7:
        end=[12,17,20,21,20][y-3]
        band(y,2,end)
    if 8<=y<=14:
        band(y,2,7)
        if y<=13: band(y,14,19+(y in (8,9)))
        elif y==14: band(y,14,20)
    if 15<=y<=19: band(y,1,21)
    if y>=20: band(y,0,W)
for x in range(W):
    edge=16 if x<21 else (17 if x<32 else 18 if x<39 else 17 if x<47 else 16)
    for y in range(edge,H): land.add((x,y))
for y in (12,13): band(y,7,14)
# Stone platform & jetty. Preserve the actual native encounter on the jetty.
for y in range(12,18): band(y,33,36)
# Underlying platform is represented by the real mesh (not a second stone slab).
for y in range(9,12): band(y,32,37)

def pack(cells):
    return base64.b64encode(b'\0\0'+b''.join(struct.pack('<6h',x,y,0,*v) for (x,y),v in sorted(cells.items(),key=lambda e:(e[0][1],e[0][0])))).decode()
def layer(name,cells,tid,z=0):
    return f'\n[node name="{name}" type="TileMapLayer" parent="."]\nz_index = {z}\ntile_map_data = PackedByteArray("{pack(cells)}")\ntile_set = ExtResource("{tid}")\ncollision_enabled = false\n'
def v(key):return *INDEX[key],0
# Joints are sparse on open water; dense boundaries belong to the real paving.
# A small 8x4 set yields 24 seamlessly compatible water variants and 8 stone variants.
def atlas():
    img=Image.new('RGB',(256,128))
    for j in range(4):
        for i in range(8):
            tile=Image.new('RGB',(32,32),'#638e92' if j<3 else '#9b9e8c')
            d=ImageDraw.Draw(tile)
            if j<3:
                for n in range(3+(i+j)%4):
                    x=rng.randrange(-4,31);y=rng.randrange(2,30)
                    col=rng.choice(('#679497','#5f898c','#709a9d'))
                    d.line((x,y,x+rng.randrange(3,14),y), fill=col)
                    if n==2:d.line((x+2,y+1,x+6,y+1), fill=col)
            else:
                # Low, unrailed wet granite bridge stones.
                for y in (0,16):
                    d.line((0,y,31,y),fill='#757e78');d.line((0,y+1,31,y+1),fill='#b8b8a2')
                    x=(i*5+13+(10 if y else 0))%27+2;d.line((x,y+1,x,y+15),fill='#80877c')
                for n in range(13):
                    x=rng.randrange(32);y=rng.randrange(32);d.line((x,y,x+rng.randrange(1,4),y),fill=rng.choice(('#adb09e','#919684')))
            img.paste(tile,(i*32,j*32))
    img.save(ART/'jixian_waterfront.png')
    (ROOT/'assets/tilesets/jixian_waterfront.tres').write_text('[gd_resource type="TileSet" format=3]\n\n[ext_resource type="Texture2D" path="res://assets/art/tilesets/jixian_waterfront.png" id="1"]\n\n[sub_resource type="TileSetAtlasSource" id="Cells"]\ntexture = ExtResource("1")\ntexture_region_size = Vector2i(32,32)\n'+''.join(f'{x}:{y}/0 = 0\n' for y in range(4) for x in range(8))+'\n[resource]\ntile_size = Vector2i(32,32)\nsources/0 = SubResource("Cells")\n')
def terrain():
    ground={}; water={}; walls={}; paths={};rail={}; plant={}; stone={}
    for y in range(H):
        for x in range(W):
            p=x,y
            wet=p not in land
            border=sum(bit for dx,dy,bit in [(0,-1,1),(1,0,2),(0,1,4),(-1,0,8)] if 0<=x+dx<W and 0<=y+dy<H and (x+dx,y+dy) in land)
            pier=33<=x<=35 and 12<=y<17
            body=32<=x<=36 and 9<=y<=11
            planted=(y>=21 or (p in land and x<7 and y<10 and x in (2,6)) or (14<=x<19 and 8<=y<15 and x in (14,18) and (x,y) not in ((14,12),(14,13))))
            kind='lake' if wet or body else 'meadow' if planted else 'slabs'
            ground[p]=v(kind+'_'+str(rng.randrange(2)))
            if wet or body:
                water[p]=(rng.randrange(8),rng.randrange(3),0)
                if border and not body and not (31<=x<=37 and 8<=y<=12):walls[p]=v('shore_nesw_'+str(border))
                if wet and x<21 and border and rng.random()<.13:plant[p]=v('jixian_pads')
            elif pier:stone[p]=(rng.randrange(8),3,0)
            elif 7<=x<14 and y in (12,13):
                paths[p]=v('slabs_'+str(x%2));rail[x,11 if y==12 else 14]=v('rail_start' if x==7 else 'rail_end' if x==13 else 'rail_run')
            elif y in (19,20) and x>=17:stone[p]=(rng.randrange(8),3,0)
    hdr='[gd_scene format=4]\n\n[ext_resource type="TileSet" path="res://assets/tilesets/hangzhou_native.tres" id="Tiles"]\n[ext_resource type="TileSet" path="res://assets/tilesets/jixian_waterfront.tres" id="Water"]\n\n[node name="WestLakeTerrain" type="Node2D"]\ntexture_filter = 1\n'
    (PART/'west_lake_terrain.tscn').write_text(hdr+layer('Ground',ground,'Tiles')+layer('OpenLake',water,'Water')+layer('GroundEdges',walls,'Tiles')+layer('Crossings',paths,'Tiles')+layer('RailAndStructures',rail,'Tiles')+layer('Shallows',plant,'Tiles')+layer('StoneJettyAndPromenade',stone,'Water'))
def fittings():
    text='[gd_scene format=3]\n\n[ext_resource type="Texture2D" path="res://assets/art/tilesets/hangzhou_courtyard.png" id="Atlas"]\n\n[node name="JixianBanks" type="Node2D"]\ny_sort_enabled = true\ntexture_filter = 1\n'
    def add(name,key,x,y,z=0,flip=False):
        nonlocal text
        u,v,w,h=[n*32 for n in PROPS[key]]
        text+=f'\n[node name="{name}" type="Sprite2D" parent="."]\nposition = Vector2({x}, {y})\nz_index = {z}\ntexture = ExtResource("Atlas")\noffset = Vector2(0, {-h//2})\nregion_enabled = true\nregion_rect = Rect2({u}, {v}, {w}, {h})\n'
        if flip:text+='flip_h = true\n'
    for n,(x,y) in enumerate(WILLOWS):
        add(f'Willow{n}','willow'+str(n%3),x,y,0,n%2>0)
    for n,(x,y) in enumerate([(48,652),(212,726),(450,716),(705,743),(793,697),(1107,722),(1315,725),(1547,745),(995,707),(112,129),(490,199)]):
        add(f'Underplanting{n}','fern'+str(n%4),x,y)
    for n,(x,y) in enumerate([(189,340),(671,343),(1050,519),(1005,532),(1205,540),(1515,505),(1490,517),(1340,540),(1550,486),(369,488)]):
        add(f'LotusPatch{n}','lily'+str(n%4),x,y,-2)
    add('InletBoat','skiff',418,334,-2)
    text=text.replace('[node name="JixianBanks"', '[ext_resource type="Texture2D" path="res://assets/art/props/hangzhou/hubin_lakeside.png" id="Hubin"]\n\n[node name="JixianBanks"')
    for name,x,y,u,v,w,h in [('CoveredHandRowedBoat',1392,512,0,0,160,80),('BenchFacingTheWater',1242,647,0,80,96,40),('SecondBench',1361,643,0,80,96,40),('ParkDeparture',1519,654,0,120,112,56),('DuckAndWake',968,441,160,0,45,20),('QuietWake',1215,342,160,22,50,12)]:
        text+=f'\n[node name="{name}" type="Sprite2D" parent="."]\nposition = Vector2({x},{y})\ntexture = ExtResource("Hubin")\noffset = Vector2(0, {-h//2})\nregion_enabled = true\nregion_rect = Rect2({u},{v},{w},{h})\n'

    (PART/'jixian_banks.tscn').write_text(text)
def boxes(cells):
    rects=[];active={}
    for y in range(H+1):
        current={};x=0
        while x<W:
            if (x,y) not in cells:x+=1;continue
            l=x
            while (x,y) in cells:x+=1
            current[(l,x)]=active.get((l,x),y)
        for (l,r),start in active.items():
            if (l,r) not in current:rects.append((l*32,start*32,(r-l)*32,(y-start)*32))
        active=current
    return rects
def physics():
    walk={(x,y) for (x,y) in land if 1<=x<W-1 and y<21 and not (32<=x<=36 and 9<=y<=11)}
    waters={(x,y) for y in range(H) for x in range(W)}-walk
    blockers=boxes(waters)
    # Slightly tighter than grid: a traveller can reach the theatre-facing entry to the stone deck.
    # Main historic landmark is a tall object, never put a character inside its solid columns.
    blockers.extend([(1201,636,82,10),(1320,632,82,10),(1480,642,15,8),(1551,642,15,8)])
    blockers.extend((x-6,y-6,12,7) for x,y in WILLOWS if (x//32,y//32) in walk)
    for kind,rects in [('Collisions',blockers),('Walkable',boxes(walk))]:
        head='[gd_scene format=3]\n';body=f'\n[node name="{kind}" type="Node2D"]\n'
        for i,(x,y,w,h) in enumerate(rects):
            key=('Shore' if kind=='Collisions' else 'Paving')+str(i);head+=f'\n[sub_resource type="RectangleShape2D" id="{key}"]\nsize = Vector2({w}, {h})\n'
            body+=f'\n[node name="{key}" type="StaticBody2D" parent="."]\nposition = Vector2({x+w/2:g}, {y+h/2:g})\ncollision_layer = {int(kind=="Collisions")}\ncollision_mask = 0\n\n[node name="Shape" type="CollisionShape2D" parent="{key}"]\nshape = SubResource("{key}")\n'
        (PART/f'jixian_{kind.lower()}.tscn').write_text(head+body)
if __name__=='__main__':
    if '--replace' not in sys.argv: raise SystemExit('Use --replace to intentionally rebuild the Hubin shoreline parts; the host and actor edits are never overwritten.')
    atlas();terrain();fittings();physics()
    from apply_hubin_water import apply
    apply()
