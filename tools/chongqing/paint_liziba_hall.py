"""Explicit editor recipe: original modular 32px Liziba hall tiles + passenger-scale fixtures.
The sprites are individual editable instances. No runtime procedural layout or baked room.
"""
from pathlib import Path
import base64
import random
import struct
from PIL import Image, ImageDraw

ROOT = Path(__file__).resolve().parents[2]
ASSETS = ROOT/'assets'
TILE_PATH = 'art/tilesets/liziba_hall_stone.png'
PROP_PATH = 'art/props/chongqing_streets/liziba_hall_fixtures.png'
KIT_PATH = 'tilesets/liziba_hall_stone.tres'
PART = ROOT/'scenes/chapter_09_chongqing/parts/liziba_concourse_shell.tscn'
FONT = 'res://assets/art/ui/fonts/noto_sc.otf'

class Paint:
    def __init__(self,size):
        self.im=Image.new('RGBA',size)
        self.d=ImageDraw.Draw(self.im)
    def box(self,x,y,X,Y,c):
        self.d.rectangle((x,y,X,Y),fill='#'+c)
    def line(self,points,c,width=1):
        self.d.line(points,fill='#'+c,width=width)
    def poly(self,points,c):
        self.d.polygon(points,fill='#'+c)
    def dot(self,x,y,c):
        self.d.point((x,y),fill='#'+c)

def stone_tiles():
    sheet=Image.new('RGBA',(256,128))
    def tile(col,row):
        t=Paint((32,32)); rng=random.Random(170+col+row*9)
        if row==0:
            # One grout at 32 px; alternating half joints form a quiet stretcher bond.
            t.box(0,0,31,31,('aaa99c','adac9e','aca99c','aeac9e')[col%4])
            for n in range(27):
                x,y=rng.randrange(32),rng.randrange(1,31)
                t.line([(x,y),(min(31,x+rng.randrange(2)),y)],rng.choice(('b7b3a5','a4a397','aeaa9b')))
            t.line([(0,31),(31,31)],'999b91')
            if col//4: t.line([(15,0),(15,30)],'999c92')
        elif row==1:
            # Coated panels, independent base, decorative dado strip and black sill.
            t.box(0,0,31,31,('d4d3c2','d4d3c2','b8c4bc','b8c4bc','a5b0a8','a5b0a8','dddccd','dddccd')[col])
            if col%2==1:
                t.line([(31,0),(31,31)],'9da8a1')
            t.line([(0,31),(31,31)],'a8b1a8')
            if col in (2,3):
                t.box(0,11,31,13,'48766d');t.line([(0,14),(31,14)],'a9c2ab')
            if col in (4,5):
                t.box(0,21,31,28,'555e5c');t.line([(0,20),(31,20)],'838b83');t.box(0,29,31,31,'414f4e')
        elif row==2:
            # Cool slatted ceiling converges onto a warm fascia, stripped light insert.
            t.box(0,0,31,31,'525e63' if col<4 else '939d96')
            if col<4:
                for x in range(-16,45,5):
                    t.poly([(x,0),(x+2,0),(x+12,31),(x+10,31)],'778681')
                    t.line([(x+2,0),(x+12,31)],'63736f')
                if col==1:
                    t.poly([(5,2),(17,2),(25,25),(12,25)],'364649')
                    t.poly([(7,4),(15,4),(22,22),(14,22)],'ebdfb0')
                    for x in (9,12): t.line([(x,5),(x+6,19)],'fff3cd')
            else:
                t.box(0,0,31,5,'39464a');t.line([(0,6),(31,6)],'a5afa2');t.box(0,7,31,18,'bec5b7')
                t.box(0,19,31,24,'5d706c');t.line([(0,25),(31,25)],'4a5b59');t.box(0,26,31,31,'b9c1b3')
                if col%2: t.line([(31,8),(31,18)],'a1ada2')
        elif row==3:
            if col in (0,1):
                t.box(0,10,31,16,'838b80');t.box(0,10,31,14,'c7b683')
                for j in (11,14):t.line([(0,j),(31,j)],'ddcb94')
                if col:t.line([(15,10),(15,15)],'ab9f7f')
            elif col==2:
                t.box(0,5,31,22,'c4b383')
                for y in (7,12,17):
                    for x in range(2,31,5):
                        t.box(x,y,x+2,y+2,'ded19d');t.line([(x+1,y+2),(x+2,y+2)],'ab9b77')
            elif col==3:
                for x in (13,16,19):
                    t.line([(x,0),(x,31)],'b9ab83',2);t.line([(x,0),(x,31)],'ddcb98')
        sheet.alpha_composite(t.im,(col*32,row*32))
    for y in range(4):
        for x in range(8 if y<3 else 4):
            tile(x,y)
    sheet.save(ASSETS/TILE_PATH,optimize=True)
    entries='\n'.join(f'{x}:{y}/0 = 0' for y in range(4) for x in range(8 if y<3 else 4))
    (ASSETS/KIT_PATH).write_text(f'''[gd_resource type="TileSet" format=3]

[ext_resource type="Texture2D" path="res://assets/{TILE_PATH}" id="Stone"]

[sub_resource type="TileSetAtlasSource" id="Kit"]
texture = ExtResource("Stone")
texture_region_size = Vector2i(32, 32)
{entries}

[resource]
tile_size = Vector2i(32, 32)
sources/0 = SubResource("Kit")
''')

def stairs():
    t=Paint((140,132))
    # Outer jambs and a stair rising away from the passenger into the paid platform.
    t.box(2,3,136,127,'414b4e');t.box(5,5,132,122,'566366')
    t.box(13,8,124,45,'596969');t.box(15,9,122,12,'687876')
    t.box(15,13,121,15,'73817a')
    for j in range(4):
        t.line([(16,18+j*5),(120,18+j*5)],'4c5f61')
    t.box(46,19,91,22,'a1a997');t.box(48,20,88,21,'e1d7af')
    t.poly([(15,13),(29,40),(29,54),(0,121),(0,50)],'899891')
    t.poly([(124,13),(110,40),(110,54),(139,121),(139,50)],'768881')
    t.poly([(34,42),(105,42),(136,120),(3,120)],'697776')
    for j in range(11):
        top=44+j*6+j*j//8;left=max(4,31-j*2);right=139-left
        if top>=124:break
        t.box(left,top,right,min(124,top+6),'8f9a91')
        t.line([(left,top),(right,top)],'b9bba5')
        t.line([(left+4,top+1),(right-4,top+1)],'d4c396' if j in (0,9) else 'abb2a4')
        t.line([(left,top+4),(right,top+4)],'768780')
    for j in ((2,114,30,43,10,86,35,36),(137,114,109,43,129,86,104,36)):
        bx,by,tx,ty,mx,my,ex,ey=j
        t.line([(bx,by),(tx,ty)],'495d5e',4);t.line([(bx,by-3),(tx,ty-3)],'c2c8b5',2)
        t.line([(mx,my),(mx,my+15)],'536968',2)
        t.line([(bx,by-17),(ex,ey)],'435b5d',4);t.line([(bx,by-19),(ex,ey-2)],'d8d9bc',2)
    t.box(0,123,138,125,'7e8985');t.line([(0,126),(138,126)],'c0bca3')
    return t.im

def pier():
    t=Paint((34,144))
    t.poly([(2,4),(24,1),(31,4),(31,134),(25,138),(2,135)],'536264')
    t.box(3,5,23,95,'c6c7b9');t.box(5,5,7,93,'e0dbca');t.box(21,5,24,94,'adb6ac')
    t.poly([(25,5),(30,3),(30,92),(25,96)],'9eaaa3')
    for y in (29,59,88):
        t.line([(3,y),(24,y),(30,y-2)],'a3afa6')
    t.box(2,94,24,133,'465151');t.box(4,96,7,131,'66716c')
    t.poly([(25,94),(31,91),(31,132),(25,137)],'384548')
    for a,b in [((5,104),(12,101)),((13,102),(17,99)),((17,99),(21,98)),((7,124),(17,117)),((17,117),(22,115)),((8,122),(10,123))]:
        t.line([a,b],'5c6661')
    t.line([(2,93),(24,94),(31,91)],'b7b6a2')
    t.line([(2,134),(25,137),(31,132)],'929a8d')
    return t.im

def gate():
    t=Paint((34,48))
    t.poly([(2,34),(27,34),(32,38),(30,42),(13,45),(2,42)],'858d83')
    t.poly([(4,18),(15,6),(24,7),(24,35),(15,44),(4,43)],'404e51')
    t.poly([(6,18),(17,9),(22,9),(22,34),(14,41),(6,40)],'8a9f9f')
    t.poly([(15,21),(23,11),(23,34),(15,41)],'687f81')
    t.poly([(3,17),(14,4),(23,4),(25,8),(15,21),(4,21)],'354a50')
    t.poly([(4,16),(14,5),(22,5),(23,7),(14,18),(4,18)],'cad1c5')
    t.poly([(9,14),(13,9),(19,9),(16,14)],'39585e')
    t.line([(11,13),(13,11),(16,11)],'8baaa0')
    t.box(6,24,12,30,'48625e');t.line([(7,27),(9,25),(11,27)],'9bcc85')
    t.line([(17,22),(17,38)],'adc0b6');t.line([(5,36),(13,37)],'6b8280')
    return t.im

def glass_booth():
    t=Paint((100,80))
    t.box(1,9,96,74,'536867');t.box(2,4,93,69,'465856')
    t.box(3,5,91,12,'426f61');t.line([(3,5),(91,5)],'86aa82')
    t.box(4,14,90,49,'526b70');t.box(6,16,87,46,'849b98')
    for x in (8,48):
        t.box(x,16,x+28,19,'a3b5ad')
        t.poly([(x+14,17),(x+21,17),(x+6,40),(x,40)],'93aaa4')
    t.box(18,39,40,44,'43565a');t.box(26,32,40,41,'374c52');t.box(28,34,38,38,'70928e')
    t.box(48,26,60,44,'576e6c');t.box(50,28,58,34,'bac8b6')
    for x in (4,44,88):
        t.box(x,15,x+2,48,'5b7776');t.line([(x,16),(x,47)],'c4cfbd')
    t.box(1,48,95,52,'bcc4ac');t.box(1,53,95,55,'516965')
    t.box(4,56,92,69,'9aafa1');t.line([(4,69),(92,69)],'778e84')
    t.box(4,70,93,74,'586b65')
    for x in range(12,82,4):t.box(x,60,x+1,65,'7f978b')
    return t.im

def river_print():
    t=Paint((150,61));t.box(1,1,148,59,'777e73');t.box(0,0,146,56,'52605c')
    t.box(2,2,144,54,'cabfa4');t.box(4,4,142,52,'e3d7b7')
    p=Paint((133,43));p.box(0,0,132,42,'f0dcba');p.box(0,14,132,22,'d0cdb4')
    p.poly([(0,19),(9,15),(18,14),(23,10),(33,11),(42,16),(49,17),(65,13),(73,8),(83,10),(91,13),(104,13),(117,7),(132,6),(132,30),(0,30)],'aab7a3')
    p.poly([(0,25),(11,20),(24,22),(33,20),(43,23),(57,21),(67,18),(78,20),(84,17),(91,18),(107,11),(127,13),(132,10),(132,30),(0,30)],'718c83')
    for x,h in [(4,8),(8,10),(13,11),(35,6),(69,4),(92,6),(97,8),(100,9),(108,6),(116,8),(124,6)]:
        p.box(x,29-h,x+3,29,'627d76')
    p.box(0,29,132,42,'8dada4')
    for x,y,w in [(2,32,15),(19,34,6),(24,33,17),(55,31,9),(63,36,22),(99,34,18),(113,32,11),(6,39,31)]:
        p.line([(x,y),(x+w,y)],'b6c5ad')
    p.line([(0,26),(88,26)],'845e54',2)
    p.line([(10,26),(12,23),(18,17),(24,14),(30,12),(37,11),(43,12),(50,14),(55,17),(63,23),(65,26)],'805a50',2)
    for x,h in [(16,20),(23,16),(31,13),(39,13),(47,14),(55,18),(61,22)]:
        p.line([(x,h),(x,26)],'9a7563')
    p.box(11,28,14,30,'676d60');p.box(62,27,65,31,'676d60')
    t.im.alpha_composite(p.im,(7,7))
    return t.im

def signboard():
    t=Paint((134,33)); t.box(17,0,19,6,'64716e');t.box(116,0,118,6,'64716e')
    t.box(0,6,133,31,'35494a');t.box(2,8,130,28,'2d5551')
    t.box(2,8,24,28,'438262');t.line([(2,7),(131,7)],'abb9a0')
    t.line([(2,28),(131,28)],'74937a');t.line([(3,32),(131,32)],'8d9b8c')
    return t.im

def street_passage():
    t=Paint((65,112))
    t.box(0,3,62,106,'3c4c4c');t.box(3,7,58,103,'607775')
    # Sunlit return through a louvred window onto the lower entrance landing.
    t.box(8,14,49,48,'879b93');t.box(10,16,48,40,'b8c9b7')
    t.poly([(11,35),(18,30),(22,29),(28,32),(33,27),(39,28),(44,25),(48,24),(48,39),(11,39)],'8fa99b')
    for x in (22,36):t.box(x,16,x+1,41,'778f85')
    t.line([(10,29),(48,29)],'8fa49a')
    t.poly([(1,4),(9,13),(10,72),(0,100)],'89988e')
    t.poly([(59,6),(49,15),(49,67),(60,103)],'71877e')
    for y,w in ((51,37),(57,40),(65,43),(73,46),(82,50),(92,54)):
        x=(62-w)//2;t.box(x,y,x+w,y+5,'7f9186');t.line([(x,y+1),(x+w,y+1)],'a0aa96')
    t.line([(2,86),(12,54)],'c4c6ac',2);t.line([(50,51),(60,85)],'b6bda8',2)
    t.box(2,1,59,12,'3f6557');t.line([(2,1),(59,1)],'8da68b');
    t.box(3,103,60,105,'aead98');t.box(2,106,62,108,'738079')
    return t.im

def fire_cabinet():
    t=Paint((28,41));t.box(1,2,25,39,'818a7e');t.box(0,0,24,37,'606d66')
    t.box(2,2,22,35,'b7b9a7');t.box(4,4,20,31,'905e50')
    for x in (8,15):
        t.box(x,16,x+3,28,'733f38');t.box(x+1,16,x+2,26,'c8886a')
        t.line([(x+1,16),(x+1,13),(x+3,13)],'e0b796')
    t.line([(5,7),(18,7)],'d5ae90');t.line([(19,12),(19,17)],'dbb797')
    return t.im

def fixtures():
    images={'stairs':stairs(),'pier':pier(),'gate':gate(),'booth':glass_booth(),'print':river_print(),'sign':signboard(),'street':street_passage(),'fire':fire_cabinet()}
    origin={'stairs':(0,0),'pier':(144,0),'gate':(184,0),'booth':(224,0),'print':(0,144),'sign':(152,144),'street':(0,212),'fire':(70,212)}
    sheet=Image.new('RGBA',(352,336)); bounds={}
    for k,img in images.items():
        xy=origin[k];sheet.alpha_composite(img,xy);bounds[k]=(*xy,*img.size)
    sheet.save(ASSETS/PROP_PATH,optimize=True)
    return bounds

def write():
    stone_tiles(); bounds=fixtures()
    lines=['[gd_scene format=4]','',f'[ext_resource type="TileSet" path="res://assets/{KIT_PATH}" id="Hall"]',
           f'[ext_resource type="Texture2D" path="res://assets/{PROP_PATH}" id="Fixtures"]',
           f'[ext_resource type="FontFile" path="{FONT}" id="Font"]','',
           '[node name="LizibaPaidConcourse" type="Node2D"]','texture_filter = 1','']
    def layer(name,items,offset=0):
        raw=b'\0\0'+b''.join(struct.pack('<hhhhhh',x,y,0,a,b,0) for x,y,a,b in items)
        lines.extend([f'[node name="{name}" type="TileMapLayer" parent="."]',f'position = Vector2(0, {offset})',
            'tile_set = ExtResource("Hall")',f'tile_map_data = PackedByteArray("{base64.b64encode(raw).decode()}")',
            'collision_enabled = false',''])
    def sprite(name,key,x,y):
        r=', '.join(str(v) for v in bounds[key])
        lines.extend([f'[node name="{name}" type="Sprite2D" parent="."]',f'position = Vector2({x}, {y})',
            'texture = ExtResource("Fixtures")','centered = false','region_enabled = true',f'region_rect = Rect2({r})',''])
    def label(name,string,x,y,w,h,size):
        lines.extend([f'[node name="{name}" type="Label" parent="."]',f'offset_left = {x}.0',f'offset_top = {y}.0',
          f'offset_right = {x+w}.0',f'offset_bottom = {y+h}.0','mouse_filter = 2','theme_override_fonts/font = ExtResource("Font")',
          f'theme_override_font_sizes/font_size = {size}','theme_override_colors/font_color = Color(0.94, 0.94, 0.83, 1)',
          f'text = "{string}"','horizontal_alignment = 1','vertical_alignment = 1',''])
    layer('PolishedTerrazzo',[(x,y,(x*7+y*3)%4+(4 if (x+y)%2==0 else 0),0) for y in range(5,12) for x in range(20)])
    layer('CladdingAndSoffit',[(x,y,(1 if (x+1)%4==0 else 0) if y==0 else (4+x%2 if y==1 else (2+(x%2) if y==3 else (4+x%2 if y==5 else x%2))),2 if y<=1 else 1) for y in range(6) for x in range(20)],-4)
    # Physical tactile strip goes from the street lift to the first stair; it is not a HUD arrow.
    layer('TactileWay',[(x,0,0 if x%2 else 1,3) for x in range(2,16)]+[(16,0,2,3)],246)
    layer('StairTactileApproach',[(16,0,3,3)],222)
    sprite('PlatformStairFlight','stairs',465,93)
    sprite('StreetReturnPassage','street',13,109)
    label('ExitOne','出口  1',17,105,54,19,10)
    sprite('WestStonePier','pier',67,53);sprite('EastStonePier','pier',610,55)
    sprite('ServiceWindow','booth',102,112)
    sprite('ConcourseRiverPrint','print',263,97)
    sprite('MidStonePier','pier',215,54)
    sprite('FireSafetyCupboard','fire',427,139)
    for idx,x in enumerate([158,192]):
        sprite('FareReader'+str(idx),'gate',x,165)
    sprite('LizibaIdentityBoard','sign',86,54);label('Line2','2',88,61,22,23,14);label('Liziba','李子坝  Liziba',112,59,104,25,12)
    sprite('PlatformDestinationBoard','sign',466,55);label('Line2Platform','2',468,62,22,23,14);label('Jiaochangkou','较场口方向',492,59,102,25,13)
    PART.write_text('\n'.join(lines))

if __name__=='__main__':
    write()
