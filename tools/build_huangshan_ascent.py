"""Create missing, editable terrain sub-scenes for the five Huangshan walking rooms.
No gameplay generation. Pass --replace to intentionally repaint saved terrain.
The retired rail option remains on the original atlas. Rooms retain hand-editable
NPCs, spawns, waypoints, collision bodies and doors outside of the paint layers.
"""
from pathlib import Path
from random import Random
import base64
import json
import struct
import sys

ROOT = Path(__file__).resolve().parents[1]
PARTS = ROOT/'scenes/chapter_05_huangshan/parts'
REGIONS = json.loads((ROOT/'assets/art/tilesets/huangshan_ascent.json').read_text())
PLANS = json.loads((ROOT/'tools/recipes/huangshan_tiles.json').read_text())
WALK = '.:+=o_'
STEPS = ((0,-1),(1,0),(0,1),(-1,0))
CORNERS = ((-1,-1),(1,-1),(-1,1),(1,1))

def tilemask(rows, x, y):
    if y<0 or y>=len(rows) or x<0 or x>=len(rows[y]):
        return '#'
    return rows[y][x]

def masks(rows):
    # Horizontal runs merged vertically into native solids. No collision on
    # atlas entries; the navigation host reads these authored rectangles.
    import itertools
    active = {}
    for y, row in enumerate(rows+['']):
        next_row = {}
        x = 0
        for open_path, cells in itertools.groupby(row, key=lambda c:c in WALK):
            w = len(list(cells))
            key = (open_path,x,w)
            next_row[key] = active.pop(key,y)
            x+=w
        for (open_path,start,w),top in active.items():
            yield open_path, start, top, w, y-top
        active = next_row

def make_shapes(key, rows):
    for iswalk,group in [(False,'Collisions'),(True,'Walkable')]:
        file = PARTS/f'{key}_{group.lower()}.tscn'
        if file.exists() and '--replace' not in sys.argv:
            continue
        shapes, bodies = {},[f'[node name="{group}" type="Node2D"]','']
        for path,x,y,w,h in masks(rows):
            if path!=iswalk:
                continue
            rid = shapes.setdefault((w,h),'Box_'+str(len(shapes)))
            tag = f'Cell_{x}_{y}'
            bodies.extend([f'[node name="{tag}" type="StaticBody2D" parent="."]',
                    f'position = Vector2({x*32+w*16}, {y*32+h*16})',
                    f'collision_layer = {int(not path)}','collision_mask = 0','',
                    f'[node name="Shape" type="CollisionShape2D" parent="{tag}"]',
                    f'shape = SubResource("{rid}")',''])
        lines = ['[gd_scene format=3]','']
        for (w,h),rid in shapes.items():
            lines += [f'[sub_resource type="RectangleShape2D" id="{rid}"]',
                      f'size = Vector2({w*32}, {h*32})','']
        file.write_text('\n'.join(lines+bodies))

def build(key, plan):
    rows = plan['rows']
    if key in ('trailhead','summit'):
        make_shapes(key,rows)
    file = PARTS/f'{key}_terrain.tscn'
    if file.exists() and '--replace' not in sys.argv:
        return
    assert len(set(map(len,rows)))==1
    rng = Random('cloud:'+key)
    floor = {'m':'scrub','r':'board','w':'board','c':'hall','a':'clinic',
             'g':'clinic','h':'crag',':':'earth','=':'flag','_':'clinic',
             '+':'board' if key=='shelter' else 'deck','k':'deck','p':'board',
             'o':'summit' if key=='summit' else 'hall','~':'crag','.':'flag'}
    stair, stone = 'Stairs','Ground'
    layers = {name:{} for name in (stone,'Coping','Corners',stair)}
    sprites = []
    def at(x,y):
        return tilemask(rows,x,y)
    def sprite(tag,x,y,z=0,offset=0):
        sprites.append((tag,round(x*32),round(y*32),z,offset))
    def rail(start,y,length):
        for i in range(length):
            kind='left' if not i else 'right' if i==length-1 else 'mid'
            sprite('rail'+kind,start+i+.5,y+1)
    def line_run(x,y,c):
        if at(x-1,y)==c:
            return
        length=0
        while at(x+length,y)==c:
            length+=1
        for j in range(length):
            px=x+j+.5
            base=y+1
            if c=='w':
                door = ((key=='lodge' and y==1 and x+j==26) or
                        (key=='trailhead' and y==2 and x+j==28) or
                        (key=='shelter' and y==2 and x+j==24))
                tile='gate' if door else ('wall' if j%4 in (0,3) or j==length-1 else 'screen')
                sprite(tile,px,base)
                roof='left' if not j else 'right' if j==length-1 else 'mid'
                sprite('roof'+roof,px,base,offset=-49)
                if j in (0,length-1) and length>2:
                    sprite('lantern',px,base,offset=-6)
            elif c=='c':
                if length==1:
                    sprite('divider',px,base)
                else:
                    tile='door' if x+j==26 and y==1 else ('plaster' if j%4==0 else 'aid')
                    sprite(tile,px,base)
            elif c=='p':
                if at(x,y+1)!=c:
                    sprite(('rucksack','boots','rack','rucksack')[j%4],px,base)

            elif c=='k':
                if at(x,y+1)!=c:
                    dishes = ['pot','steamer','table','tea_flask']
                    if key=='lodge' and y>10:
                        dishes = ['steamer','table','steamer'] if y==14 else ['pot','table','tea_flask']
                    sprite(dishes[j],px,base)
            elif c=='a':
                if y==17 or (y==3 and x>19):
                    sprite('aidbed',px,base)
                    if not j:
                        sprite('pillow',px,base,offset=-3)
                elif y==15 and j<2:
                    if not j:
                        sprite('firstaid',px+.5,base)
                else:
                    sprite('meds' if j in (0,length-1) else 'supply',px,base)
            elif c=='b':
                sprite('bench',px,base)
    for y,row in enumerate(rows):
        for x,c in enumerate(row):
            k=floor.get(c,'clinic' if key=='clinic' else 'summit' if key=='summit' else 'board')
            if c in 'awbkpfc' and key=='clinic':
                k='clinic'
            elif c=='b' and key in ('lodge','shelter'):
                k=floor['+']
            elif c=='f' and key=='trailhead':
                k='scrub'
            layers[stone][x,y]=k+str(rng.randrange(4))
            if c in 'bkpa' and at(x,y+1)!=c:
                sprite('furniture_shade',x+.5,y+1+3/32,-1)
            if c=='=':
                part = 'top' if at(x,y-1)!='=' else 'end' if at(x,y+1)!='=' else 'flight'
                side = 0 if at(x-1,y)!='=' else 2 if at(x+1,y)!='=' else 1
                layers[stair][x,y]=f'step{part}{side}'
            elif c in WALK:
                mask=sum(1<<i for i,(u,v) in enumerate(STEPS) if at(x+u,y+v) not in WALK)
                if mask:
                    layers['Coping'][x,y]='edge'+str(mask)
                for i,(u,v) in enumerate(CORNERS):
                    if not mask&(9,3,12,6)[i] and at(x+u,y+v) not in WALK:
                        layers['Corners'][x,y]='join'+str(i)
                        break
            elif c in 'wckpab':
                line_run(x,y,c)
            elif c=='f':
                sprite('bed'+str(rng.choice([1,2])),x+.5,y+1)
            elif c in 'mh' and at(x,y+1) in WALK and key!='clinic':
                sprite('border'+str(rng.randrange(3)),x+.5,y+1)
            elif c=='h' and y>0 and at(x,y-1) in WALK:
                sprite('bed'+str(rng.randrange(2)),x+.5,y+1)
            if c=='h' and at(x,y+1)=='~':
                sprite('ridgefoot',x+.5,y+1)
    for start,y,n in plan['rails']:
        rail(start,y,n)
    for tag,x,y,*extra in plan['decor']:
        sprite(tag,x,y,*extra)
    lines=['[gd_scene format=4]','',
        '[ext_resource type="TileSet" path="res://assets/tilesets/huangshan_ascent.tres" id="Tiles"]',
        '[ext_resource type="Texture2D" path="res://assets/art/tilesets/huangshan_ascent.png" id="Atlas"]']
    if key in ('summit','shelter'):
        lines += [f'[ext_resource type="Texture2D" path="res://assets/art/backgrounds/huangshan_{key}_mist.png" id="Clouds"]']
    if key=='summit':
        lines += ['[ext_resource type="Texture2D" path="res://assets/art/backgrounds/huangshan_sunrise.png" id="Ridge"]']
    lines += ['',f'[node name="{key.title()}Terrain" type="Node2D"]','texture_filter = 1',
              'y_sort_enabled = true','']
    if key in ('summit','shelter'):
        # Pass mist between isolated foreground outcrops, never above a path.
        lines += ['[node name="CloudBanks" type="Sprite2D" parent="."]','centered = false',
                  'texture = ExtResource("Clouds")','z_index = -12','']
    if key=='summit':
        lines += ['[node name="EasternHorizon" type="Sprite2D" parent="."]','centered = false',
                  'texture = ExtResource("Ridge")','z_index = -11','region_enabled = true',
                  'region_rect = Rect2(0, 0, 1088, 128)','']
    for i,(layer,cells) in enumerate(layers.items()):
        buf=bytearray(2)
        for (x,y),tag in cells.items():
            if layer==stone and at(x,y)=='~':
                continue
            u,v,w,h=REGIONS[tag]
            assert w==h==1
            buf+=struct.pack('<6h',x,y,0,u,v,0)
        lines+=[f'[node name="{layer}" type="TileMapLayer" parent="."]',f'z_index = {-10+i}',
                'tile_map_data = PackedByteArray("'+base64.b64encode(buf).decode()+'")',
                'tile_set = ExtResource("Tiles")','collision_enabled = false','']
    lines+=['[node name="Fittings" type="Node2D" parent="."]','y_sort_enabled = true','']
    for i,(tag,x,y,z,offset) in enumerate(sprites):
        u,v,w,h=[a*32 for a in REGIONS[tag]]
        lines+=[f'[node name="{tag.title()}{i}" type="Sprite2D" parent="Fittings"]',
                f'position = Vector2({x}, {y})',f'z_index = {z}','texture = ExtResource("Atlas")',
                f'offset = Vector2(0, {-h//2+offset})','region_enabled = true',
                f'region_rect = Rect2({u}, {v}, {w}, {h})','']
    file.write_text('\n'.join(lines))

if __name__=='__main__':
    for key,plan in PLANS.items():
        if 'decor' in plan:
            build(key,plan)
