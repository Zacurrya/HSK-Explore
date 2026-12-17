"""Author S08's native 32px cabin kit, sprite layers and Godot scene.

Run manually from the project root with Python + Pillow, then import in Godot.
The committed scene is authoritative: normal map regeneration never rewrites it.
"""
import argparse
from pathlib import Path
from base64 import b64encode
from struct import pack
from random import Random
from PIL import Image, ImageDraw, ImageFont

ROOT = Path(__file__).resolve().parents[1]
TILE = 'assets/art/tilesets/maglev_cabin.png'
SET = 'assets/tilesets/maglev_cabin.tres'
PARTS = 'assets/art/props/maglev_cabin/'
WINDOW = 'assets/art/backgrounds/maglev_cabin_lights.png'
SCENE = 'scenes/chapter_01_arrival/maglev_cabin.tscn'
SHELL = 'scripts/chapter_01_arrival/maglev_cabin.gd'
GLASS = 'scripts/chapter_01_arrival/maglev_window.gdshader'
R = Random(202)
INK, DARK, MID = '#151831', '#293454', '#495875'
STEEL, SILVER, WARM, IVORY = '#7d90ac', '#bcc8d1', '#f5e8cb', '#fff6df'
GOLD, SUN, CREAM = '#c26d3f', '#ffb957', '#ffe192'
JADE, MINT, AQUA = '#188393', '#5fc6bd', '#b7f1da'


def canvas(w, h, c=None):
    global im, rect, line, poly, mark
    im = Image.new("RGBA", (w, h), c)
    d = ImageDraw.Draw(im)
    rect = lambda x, y, u, v, color: d.rectangle((x, y, u, v), color)
    line = lambda pts, color, weight=1: d.line(pts, color, weight)
    poly = lambda pts, color: d.polygon(pts, color)
    mark = lambda x, y, color: d.point((x, y), color)


def save(name):
    path = ROOT / name
    path.parent.mkdir(exist_ok=True, parents=True)
    im.save(path)


def bevel(x, y, u, v, color, t=2):
    poly([(x+t,y),(u-t,y),(u,y+t),(u,v-t),(u-t,v),(x+t,v),(x,v-t),(x,y+t)],color)


def panel(x,y,u,v,colors,t=3):
    for i,c in enumerate(colors):
        bevel(x+i,y+i,u-i,v-i,c,max(0,t-i))


def tilekit():
    atlas=Image.new("RGBA",(8*32,32))
    for n in range(8):
        carpet=n in (1,2,3,4,5,6)
        canvas(32,32,'#395578' if carpet else '#67778d')
        for a in range(0,32,2):
            for b in range(0,32,2):
                col=R.choice(['#364f74','#43607f','#395578'] if carpet else ['#5d6e86','#6f8093','#667589'])
                if a%4==b%4: mark(a,b,col)
        if n in (1,6):
            for x,col in enumerate([DARK,INK,STEEL,SILVER,STEEL,DARK,JADE,MINT,JADE,DARK]):
                xx=x if n==1 else 31-x
                line([(xx,0),(xx,31)],col)
        if n in (2,5):
            for x,col in enumerate([DARK,MID,MID,MID,MID,DARK,INK,'#46647e',GOLD,SUN,'#46647e']):
                xx=x+11 if n==2 else 20-x
                line([(xx,0),(xx,31)],col)
        if n==7:
            for x,c in enumerate([INK,DARK,MID,STEEL,SILVER,STEEL,MID,DARK]):
                line([(x,0),(x,31)],c)
        atlas.paste(im,(n*32,0))
    atlas.save(ROOT/TILE)
    (ROOT/SET).write_text(f'''[gd_resource type="TileSet" format=3]

[ext_resource type="Texture2D" path="res://{TILE}" id="1"]

[sub_resource type="TileSetAtlasSource" id="Carpet"]
texture = ExtResource("1")
texture_region_size = Vector2i(32, 32)
''' + ''.join(f'{n}:0/0 = 0\n' for n in range(8)) + '''
[resource]
tile_size = Vector2i(32, 32)
sources/0 = SubResource("Carpet")
''')


def armchairs():
    canvas(60,86)
    bevel(4,62,59,85,'#171f4377',6)
    panel(16,54,44,78,[INK,MID,STEEL,DARK])
    rect(15,76,45,79,DARK)
    rect(15,78,45,80,INK)
    panel(2,0,57,57,[INK,DARK,'#7a98b2','#2e5274','#286580'],6)
    panel(6,5,53,50,['#1d4467','#38899b','#29768a'],4)
    # Blue-green cloth weave and stitched bolsters, not rigid silver buckets.
    for y in range(16,48,4):
        for x in range(11+(y//4%2)*3,49,6):
            line([(x,y),(x+1,y+1)],'#49949f')
            mark(x+2,y,'#25647d')
    for x in [8,50]:
        rect(x,12,x+1,48,'#195173')
        line([(x+1,14),(x+1,39)],JADE)
    panel(10,2,49,16,['#385471','#d5d3c3',IVORY],3)
    rect(12,13,47,16,'#d2d4c8')
    rect(14,13,45,14,'#eee6d3')
    line([(25,10),(29,7),(35,7),(31,9),(26,9)],JADE)
    line([(31,10),(34,10)],GOLD)
    panel(4,48,55,69,[INK,'#195173','#358e9f','#2d778e'],4)
    rect(9,52,50,52,'#61b6bc')
    rect(8,64,51,67,'#215274')
    bevel(10,45,49,57,'#205673',4)
    rect(12,56,47,58,'#328598')
    save(PARTS+'seat.png')
    canvas(60,30)
    for x in (0,51):
        panel(x,1,x+8,27,[INK,MID,STEEL])
        rect(x+2,11,x+6,20,DARK)
        panel(x,7,x+8,17,[DARK,SILVER,IVORY])
        rect(x+2,15,x+6,15,STEEL)
        rect(x+3,22,x+5,23,JADE)
    save(PARTS+'armrests.png')
    # Bent knees beneath the seated torso; short legs leave a child's feet dangling.
    for kind in ('adult','small'):
        canvas(22,16)
        bevel(0,2,21,9,INK,3)
        bevel(2,2,19,7,'#414667',2)
        for x in (1,11):
            panel(x,0,x+9,12,[INK,'#43466b'],2)
            rect(x+2,1,x+6,3,'#626581')
            rect(x+2,5,x+7,7,'#272946')
            panel(x,8,x+9,15,[INK,'#583a47'],3)
            rect(x+3,9,x+6,9,'#94635c')
            rect(x+1,12,x+8,12,'#c69675')
            rect(x+2,13,x+7,14,'#2f243c')
        if kind=='small':
            im.thumbnail((17,13),Image.Resampling.NEAREST)
        save(PARTS+kind+'_pose.png')
    canvas(28,16)
    for x in (1,14):
        panel(x,0,x+12,15,[INK,'#a8424c','#dd775e'],2)
        rect(x+2,3,x+9,4,WARM)
        rect(x+2,6,x+8,6,SUN)
    save(PARTS+'book.png')
    canvas(24,17)
    poly([(23,10),(23,16),(14,16),(10,9),(7,7),(7,5),(14,5),(19,9)],INK)
    poly([(22,11),(22,14),(15,14),(11,8),(14,7)],MINT)
    line([(17,10),(14,12)],JADE)
    line([(1,0),(9,3),(9,8)],INK,4)
    line([(1,0),(9,3),(9,6)],'#f6ba8d',2)
    save(PARTS+'gesture.png')


def luggage(x,y,w,h,color):
    panel(x+4,y-4,x+w-4,y+4,[INK,STEEL,DARK],2)
    panel(x,y,x+w,y+h,[INK,DARK,color],4)
    rect(x+4,y+2,x+w-5,y+2,'#d6bbaa')
    for xx in (x+5,x+w-6):
        rect(xx,y+1,xx+2,y+h-1,DARK)
        rect(xx+1,y+1,xx+1,y+h-3,STEEL)
    rect(x+w-12,y+5,x+w-8,y+10,WARM)
    rect(x+w-11,y+7,x+w-9,y+7,GOLD)


def shelf():
    global im
    for side in (0,1):
        canvas(248,92)
        # The top of the bulkhead sweeps into the sidewall. The open racks
        # stand clear of the central gangway; the front lip holds each bag.
        poly([(0,0),(247,0),(247,51),(222,76),(0,87)],'#bccbd0')
        poly([(0,0),(247,0),(247,12),(0,11)],'#e5e4d8')
        line([(0,13),(247,14)],'#e8efeb',2)
        line([(7,20),(242,22)],'#a0afb7',2)
        bevel(16,27,233,71,'#647983',9)
        panel(21,30,230,65,['#72858d','#3c4e60','#45596d'],7)
        poly([(26,48),(224,48),(228,62),(24,66)],'#9daeb4')
        line([(27,61),(221,60)],'#758895',2)
        for x in range(32,226,15):
            line([(x,51),(x+3,59)],'#778c98',1)
        if side == 0:
            luggage(48,39,29,21,'#79615e')
            luggage(90,43,46,16,'#49818a')
            luggage(181,45,25,15,'#8667a0')
        else:
            luggage(35,43,36,17,'#9d7554')
            luggage(136,39,42,21,'#607692')
        for x in (18,105,227):
            line([(x,46),(x-4,68)],'#8598a5',3)
            line([(x+1,47),(x-3,67)],'#cbd7d9')
        poly([(20,60),(225,58),(229,64),(222,72),(25,75),(18,70)],'#667f91')
        poly([(24,62),(222,60),(223,64),(218,67),(28,70),(23,68)],'#bad0d6')
        line([(29,71),(217,68)],'#dfebe5')
        line([(26,77),(219,74)],'#748a96',2)
        # Shadow and washed ceiling illumination appear on the bulkhead,
        # not on the glass or inside the open shelf.
        line([(0,87),(224,77),(246,55)],'#7e95a0',2)
        if side: im = im.transpose(Image.Transpose.FLIP_LEFT_RIGHT)
        save(PARTS+('left' if not side else 'right')+'_rack.png')
    canvas(144,104)
    panel(0,14,143,103,['#7d919e','#a8b9bf','#d3ded8'],11)
    panel(6,20,137,99,['#8a9fa7','#879ca3','#41596b',INK,'#37556d'],9)
    for x in (14,73):
        panel(x,29,x+56,93,['#536b78','#cfdbd8','#b2c5c6','#cad6d1'],3)
        panel(x+7,36,x+49,69,['#728c99','#2a415a','#426383','#4d6886'],5)
        poly([(x+10,43),(x+35,37),(x+47,38),(x+14,53)],'#708da2')
        line([(x+13,62),(x+47,54)],'#648aa2')
        line([(x+4,82),(x+52,82)],'#87a0aa')
        rect(x+5,90,x+51,92,'#91a7ae')
    rect(71,28,72,94,'#465f70')
    panel(61,71,82,78,['#657e8c','#dfebdf','#b1cbd3'],2)
    rect(67,73,69,75,'#405970')
    rect(74,73,76,75,'#405970')
    rect(8,96,135,97,'#4b697d')
    rect(11,98,132,98,'#a3b3b7')
    rect(18,100,125,101,'#455f7a')
    panel(11,1,132,25,['#a1b3ba','#67818f','#293b50',INK],5)
    d=ImageDraw.Draw(im)
    d.fontmode='1'
    d.text((20,14),'龙阳路',anchor='lm',fill=AQUA,font=ImageFont.truetype(str(ROOT/'assets/art/ui/fonts/fusion/hanzi.otf'),12))
    d.text((70,14),'300',anchor='lm',fill=SUN,font=ImageFont.truetype(str(ROOT/'assets/art/ui/fonts/pixelify_sans.ttf'),15))
    d.text((99,14),'km/h',anchor='lm',fill=CREAM,font=ImageFont.truetype(str(ROOT/'assets/art/ui/fonts/pixelify_sans.ttf'),10))
    save(PARTS+'vestibule.png')


def windows():
    # A repeating original night strip with two independent depth planes.
    canvas(640,152,'#23234d')
    for y,c in ((8,'#2e2d58'),(20,'#484073'),(30,'#654b7e'),(39,'#b16980'),(48,'#ed9076'),(57,'#f5ad83')):
        rect(0,y,639,75,c)
    for n in range(120): mark(R.randrange(640),R.randrange(30),'#607497')
    for i in range(0,640,7): rect(i,R.randrange(25,53),i+6,74,'#503f6b')
    for x in range(1,640,22):
        y=R.randrange(15,58)
        rect(x,y,x+17,75,DARK)
        rect(x+3,y-3,x+14,y,INK)
        rect(x,y+1,x+3,71,'#434568')
        for dy in range(y+4,71,4):
            for dx in range(x+2,x+17,4):
                line([(dx,dy),(dx+1,dy)],R.choice([STEEL,MID,DARK,DARK,CREAM,'#bc8e88']))
    rect(0,76,639,151,'#00000000')
    for x in range(0,640,16):
        y=R.randrange(119,138)
        rect(x,y,x+16,151,INK)
        rect(x+2,y+2,x+14,y+3,MID)
        for dx in range(x+2,x+16,4): rect(dx,y+6,dx+1,y+7,R.choice([AQUA,SUN,STEEL]))
    rect(0,140,639,141,STEEL)
    rect(0,143,639,145,MID)
    for x in range(8,640,64):
        rect(x,115,x+1,141,INK)
        rect(x-2,113,x+3,114,GOLD)
        rect(x-1,112,x+2,113,IVORY)
        rect(x+19,148,x+46,148,SUN)
    save(WINDOW)
    canvas(88,98,'#718592')
    # A continuous off-white wall moulding, not six free-floating picture
    # frames. The glass recess is deeper on the aisle-facing edge.
    rect(0,0,5,97,'#445e73')
    rect(5,0,75,97,'#a7bbc1')
    poly([(12,0),(78,0),(77,97),(12,97)],'#d8e1d9')
    poly([(77,0),(87,0),(87,97),(78,97)],'#9bafb5')
    rect(84,0,87,97,'#566f83')
    rect(86,0,87,97,'#3e5770')
    line([(6,0),(80,0)],'#c6d1cf')
    line([(8,97),(84,97)],'#879ca7')
    poly([(15,11),(25,7),(69,17),(77,24),(76,73),(70,80),(24,91),(14,86),(10,77),(10,21)],'#879ca6')
    poly([(17,14),(25,10),(66,20),(73,26),(73,71),(67,77),(24,87),(17,82),(13,75),(13,23)],'#394e64')
    poly([(20,18),(26,14),(64,23),(69,27),(69,70),(64,74),(25,83),(19,79),(16,74),(16,25)],'#00000000')
    # Glints live on the pane. Neither these nor the walls scroll with terrain.
    line([(19,44),(38,20)],'#bcd5ee30',2)
    line([(21,51),(45,23)],'#a7c6e61b')
    line([(53,76),(68,62)],'#98bacd29')
    line([(20,82),(25,85),(65,76)],'#598092')
    line([(22,91),(72,81)],'#f5f0dd',2)
    save(PARTS+'sill.png')


def provisions():
    canvas(14,24)
    bevel(4,1,9,6,INK,1)
    rect(5,2,8,4,MINT)
    panel(1,5,12,23,[INK,'#84d3e0','#53a9cb'],3)
    rect(4,6,6,20,'#dff7ee')
    rect(2,11,11,16,IVORY)
    rect(4,13,9,15,JADE)
    save(PARTS+'bottle.png')
    bottle=im
    canvas(22,19)
    panel(1,3,20,16,['#573348',GOLD,SUN],6)
    line([(5,10),(9,5),(11,5)],IVORY,2)
    line([(11,10),(15,5)],CREAM,2)
    poly([(0,9),(10,12),(20,9),(18,18),(3,18)],INK)
    poly([(1,10),(10,13),(19,10),(17,17),(4,17)],IVORY)
    rect(8,14,13,16,GOLD)
    save(PARTS+'roll.png')
    bread=im
    canvas(64,60)
    bevel(3,50,63,59,'#10152f91',3)
    for x in [7,48]:
        panel(x,42,x+9,57,[INK,MID,DARK])
        rect(x+5,51,x+6,54,STEEL)
    panel(4,4,59,51,[INK,DARK,STEEL,SILVER])
    panel(8,24,55,47,[MID,'#14405b',JADE])
    rect(11,27,52,29,MINT)
    rect(10,44,53,45,'#176181')
    for x in [13,43]:
        rect(x,31,x+6,41,'#116076')
        rect(x,32,x+6,33,AQUA)
    poly([(21,39),(31,33),(43,33),(35,37),(22,37)],IVORY)
    rect(31,39,37,39,SUN)
    panel(1,12,62,23,[INK,DARK,'#b37946',CREAM])
    for x in (5,17,29): im.alpha_composite(bottle.resize((10,17),Image.Resampling.NEAREST),(x,2))
    im.alpha_composite(bread,(37,3))
    rect(5,19,58,20,WARM)
    rect(4,21,59,22,'#b36f4a')
    save(PARTS+'cart.png')
    canvas(24,16)
    poly([(9,10),(15,10),(12,15)],INK)
    panel(0,0,23,12,[INK,SUN],4)
    poly([(10,11),(14,11),(12,13)],SUN)
    for x in [6,11,16]: rect(x,5,x+1,7,INK)
    save(PARTS+'speech.png')
    canvas(42,21)
    luggage(2,5,38,14,'#b45345')
    save(PARTS+'satchel.png')
    canvas(26,15)
    for x in [2,9,16]:
        rect(x,11,x+6,13,INK)
    panel(1,0,24,11,[INK,'#29395c','#42597e'],3)
    rect(2,7,23,9,GOLD)
    rect(5,11,20,12,'#11182c')
    rect(11,3,14,7,CREAM)
    save(PARTS+'cap.png')
    canvas(20,12)
    panel(1,0,9,9,['#68284a','#e54d4b',SUN])
    panel(10,0,18,9,['#68284a','#e54d4b',SUN])
    bevel(7,3,12,7,'#b13d44',1)
    save(PARTS+'ribbon.png')


def scene():
    resources = {'Kit':('TileSet',SET), 'Stage':('Script',SHELL),'WindowShader':('Shader',GLASS),'Lights':('Texture2D',WINDOW)}
    body = ['''[node name="MaglevCabin" type="Node2D"]
texture_filter = 1
script = ExtResource("Stage")
metadata/native_chunks = PackedStringArray("airport_floor", "native_maglev_cabin")
metadata/world_origin_x = 0
metadata/scroll_x = false''']
    shades=[]
    def node(name,parent=".",kind="Node2D",x=0,y=0,extra=''):
        s=f'[node name="{name}" type="{kind}" parent="{parent}"]'
        if x or y: s += f'\nposition = Vector2({x}, {y})'
        if extra: s+='\n'+extra
        body.append(s)
    def part(parent,name,asset,x,y,extra=''):
        resources[asset]=('Texture2D',PARTS+asset+'.png')
        node(name,parent,"Sprite2D",x,y,f'texture = ExtResource("{asset}")\ncentered = false'+ ('\n'+extra if extra else ''))

    node('Environment')
    data = bytearray(pack("<h",0))
    for y in range(12):
        for x,idx in enumerate([7,0,0,0,0,0,0,0,2,3,4,5,0,0,0,0,0,0,0,0]):
            data.extend(pack('<hhhhhh',x,y,0,idx,0,0))
    node('Carpet','Environment','TileMapLayer',extra=f'tile_map_data = PackedByteArray("{b64encode(data).decode()}")\ntile_set = ExtResource("Kit")')
    for name,x,part_name in [('PortRack',0,'left_rack'),('StarboardRack',392,'right_rack')]:
        part('Environment',name,part_name,x,0)
    for row in range(3):
        for side,start in (('Left',0),('Right',552)):
            name=f'{side}Window{row+1}'
            mirror=side=='Right'
            shades.append(f'''[sub_resource type="ShaderMaterial" id="{name}"]
shader = ExtResource("WindowShader")
shader_parameter/phase = {(row*89+315*int(mirror))/640.0}
shader_parameter/motion = {1.0 if mirror else -1.0}''')
            node(name,'Environment','Node2D',start,84+row*98)
            parent='Environment/'+name
            node('Pudong',parent,'Sprite2D',18 if mirror else 16,14,f'''material = SubResource("{name}")
texture = ExtResource("Lights")
centered = false
region_enabled = true
region_rect = Rect2(0, 0, 54, 70)''')
            part(parent,'Frame','sill',0,0,'flip_h = true' if mirror else '')
    node('NPCs')
    seats=[
        ('Girl',[1,0,3,0,1,0,3]), ('Mother',[1,0,1,0,4,1,0]), ('Player',[]),
        (None,None),('Reader',[2,0,5,0,0,2,1]),('Grandpa',[1,0,2,4,1,1,0]),
        ('Student',[2,0,4,1,2,2,2]), (None,None),('Commuter',[1,0,5,0,1,1,2]),
        ('Passenger',[4,0,8,0,2,0,0]), (None,None), ('Visitor',[0,0,0,1,3,1,0]),
        (None,None), ('Visitor2',[1,0,1,1,3,1,1]), (None,None),
        (None,None), ('Passenger2',[3,0,2,0,4,1,2]), (None,None),
    ]
    for n,(actor,look) in enumerate(seats):
        name=actor or f'Empty{n}'
        x=(118,178,238,402,462,522)[n%6]
        y=90+(n//6)*98
        meta='metadata/pedestrian_solid = false'
        if actor: meta+=f'\nmetadata/look = {look}'
        node(name,'NPCs','Node2D',x,y,meta)
        p='NPCs/'+name
        part(p,'Seat','seat',-30,0)
        if actor:
            small=name=='Girl'
            scale=.5 if small else .625
            node('Sprite',p,'Sprite2D',-16 if small else -20,15 if small else 5,f'''scale = Vector2({scale}, {scale})
centered = false
region_enabled = true
region_rect = Rect2(0, 0, 64, 76)''')
            part(p,'Pose','small_pose' if small else 'adult_pose',-8 if small else -11,49 if small else 48)
            if small:
                part(p,'Bow','ribbon',-8,16)
                part(p,'Point','gesture',-25,31)
                part(p,'Roll','roll',1,36,'visible = false\nscale = Vector2(0.75, 0.75)')
            if name=='Reader': part(p,'Book','book',-14,40)
            if name in ('Girl','Mother','Player'):
                part(p,'Speech','speech',-12,-12,'visible = false')
            if name=='Player':
                part(p,'Water','bottle',3,35,'visible = false')
                part(p,'Bread','roll',-3,42,'visible = false')
        elif n==3:
            part(p,'Satchel','satchel',-22,38)
        part(p,'Armrests','armrests',-30,36)
    node('Service','NPCs','Node2D',320,98,'visible = false\nmetadata/pedestrian_solid = false\nmetadata/look = [1,0,4,0,0,1,1]')
    node('Sprite','NPCs/Service','Sprite2D',-20,-17,'''scale = Vector2(0.625, 0.625)
centered = false
region_enabled = true
region_rect = Rect2(0, 0, 64, 96)''')
    part('NPCs/Service','Cap','cap',-13,-19)
    part('NPCs/Service','Cart','cart',-32,21)
    part('NPCs/Service','Speech','speech',-40,-13)
    part('.','Connector','vestibule',248,0)
    for name in ['Collisions','SpawnPoints','Objectives','Exits']: node(name)
    node('PlayerSeat','SpawnPoints','Marker2D',238,155)
    node('FromVestibule','SpawnPoints','Marker2D',320,-88)
    node('ServeRow','Objectives','Marker2D',320,124)
    node('ContinueDownAisle','Exits','Marker2D',320,425)
    header = ['[gd_scene format=3 uid="uid://brfewc45g6o30"]','\n'.join(f'[ext_resource type="{kind}" path="res://{path}" id="{tag}"]' for tag,(kind,path) in resources.items())]
    (ROOT/SCENE).write_text('\n\n'.join(header+shades+body)+'\n')


if __name__=='__main__':
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument('--replace', action='store_true', help='Overwrite the saved carriage layout and its art.')
    if not parser.parse_args().replace and (ROOT/SCENE).exists():
        parser.error(f'{SCENE} exists. Use --replace only to intentionally rebuild the cabin.')
    tilekit()
    armchairs()
    shelf()
    windows()
    provisions()
    scene()
