"""Offline pixel modules for Yuzhong: 192 px bays, 68 px doors.

Everything is in the source art's 1:1 camera plane, including the quieter
mixed-use floors. The editor arranges floors and controls all live type.
"""
from pathlib import Path
from random import Random

from PIL import Image, ImageDraw

ROOT = Path(__file__).resolve().parents[2]
TARGET = ROOT/'assets/art/props/chongqing_streets/road_fronts.png'
REF = '[ext_resource type="Texture2D" path="res://assets/art/props/chongqing_streets/road_fronts.png" id="Fronts"]'
NIGHT = '#192537'
LINE = '#273342'
AMBER = '#f2ad55'
LIGHT = '#ffe6a2'
IVORY = '#d6c6a9'
HOT = '#ea6c3f'
CELLS = {}
DIMS = (1152,672)
# stucco, mortar, jamb, tile, fascia, lettering bar, light stripe, shop light
SHOPS = {
    'Noodle': ('#b49279','#8e6e62','#5f4647','#6a4840','#a84332','#722e30','#f68751','#de8146'),
    'Tea': ('#8d9a8f','#74807e','#4e6263','#385454','#387164','#1f4a47','#a4b87d','#96874e'),
    'Books': ('#ab8f79','#937769','#66535a','#484351','#676084','#363651','#b8a9bb','#cd8758'),
    'Bakery': ('#b79672','#997655','#725450','#62444a','#c9843f','#7a432e','#ffd68c','#d68842'),
    'Chemist': ('#9caaa8','#818f90','#525e68','#435761','#407684','#225060','#9bcebe','#86b3aa'),
    'Flower': ('#ac8a87','#936e65','#745062','#594556','#a35360','#6c3449','#f59888','#bc745d'),
}
TEXT = {'Noodle':'小面','Tea':'茶馆','Books':'书店','Bakery':'糕点','Chemist':'药房','Flower':'花店'}
for i,key in enumerate(SHOPS):
    CELLS[key] = (192*i,0,192,192)
    CELLS[key+'_base'] = (192*i,80,192,112)
    CELLS[key+'_roof'] = (192*i,192,192,32)
CELLS.update({
    'Metro': (0,224,192,128), 'Passage': (192,224,192,128),
    'Workshop': (384,224,192,128), 'Terrace':(576,224,192,128),
    'Arch':(768,224,192,128), 'End':(960,224,192,128),
    'Apartment':(0,352,192,96), 'Office':(192,352,192,96),
    'FlowerWall':(384,352,96,96), 'BrickEnd':(480,352,96,96),
    'Cab':(768,352,160,64),'Commuter':(928,352,160,64),
    'PlaneTree':(0,448,160,160),'NightTree':(160,448,160,160),
    'Lamp':(320,448,64,128), 'Parking':(384,448,32,96),
    'Signal':(576,448,32,96),
    'Sign':(608,448,128,96),'Planter':(736,448,96,32),
    'Eave':(928,448,192,96),
    'Northbound':(576,544,64,128),'Southbound':(640,544,64,128),
    'EastEntry':(736,544,96,128), 'EastStair':(832,544,96,128),
    'RepairDoor':(928,544,128,128),
})


def sprite(name, key, x, bottom, flip=False):
    a,b,w,h = CELLS[key]
    return f'''[node name="{name}" type="Sprite2D" parent="Environment"]
texture = ExtResource("Fronts")
centered = false
position = Vector2({x-w//2}, {bottom-h})
region_enabled = true
region_rect = Rect2({a}, {b}, {w}, {h})
flip_h = {str(flip).lower()}

'''


def slat(d,x,y,w,h,tint,shade):
    d.rectangle((x,y,x+w,y+h),shade,outline=NIGHT)
    for i in range(x+2,x+w-1,4):
        d.line((i,y+2,i,y+h-2),tint,width=2)
    d.line((x+1,y+1,x+w-1,y+1),IVORY)


def air(d,x,y):
    d.rectangle((x,y+1,x+30,y+18),'#444e5a',outline=LINE)
    d.rectangle((x+2,y,x+28,y+14),'#b9b4a4',outline='#5e6067')
    d.ellipse((x+4,y+2,x+15,y+13),'#545461',outline='#848285')
    for i in range(4,12,2):
        d.line((x+5,y+i,x+14,y+i),'#8b8c88')
        d.line((x+18,y+i,x+25,y+i),'#868783')
    d.line((x+19,y+2,x+23,y+2),'#9b5647')


def flowerbox(d,x,y,w,r):
    d.rectangle((x+2,y-1,x+w-2,y+6), '#805043', outline=LINE)
    d.line((x+2,y,x+w-2,y),'#c68a5e')
    for i in range(w//2):
        a,b=x+r.randrange(max(1,w-5)),y-r.randrange(8)
        d.polygon([(a,b+3),(a+5,b-1),(a+6,b+2),(a+2,b+4)], r.choice(['#384f48','#33555a','#52715b','#81935e']))
        if i%4==0:
            d.rectangle((a+1,b-1,a+2,b),r.choice(['#f19c64','#ffc187','#fff2bc','#c86556']))


def balcony(d,x,y,w,r):
    d.rectangle((x,y-1,x+w,y+6), '#61535b',outline=LINE)
    d.line((x,y,x+w,y), '#a38a7e',2)
    for a in range(x+2,x+w,7):
        d.rectangle((a,y-16,a+2,y-1), LINE)
        d.line((a+2,y-15,a+2,y-2),'#a08b80')
    d.rectangle((x,y-18,x+w,y-15), '#6f6262',outline=NIGHT)
    d.line((x+1,y-17,x+w-1,y-17), '#bc9780')
    flowerbox(d,x+6,y-16,26,r)


def window(d,x,y,w,h,r,lit,mullion):
    d.rectangle((x-2,y-1,x+w+2,y+h+3),mullion,outline=LINE)
    d.rectangle((x+1,y+1,x+w-1,y+h), '#303b4a')
    for off in (3,w//2+1):
        a=x+off; b=a+w//2-5
        glass=r.choice(['#d28352','#b87b56','#e5ac6c','#d99865']) if lit else r.choice(['#64717c','#59677a','#415567'])
        d.rectangle((a,y+3,b,y+h-2),glass)
        if lit:
            d.rectangle((a,y+3,b,y+h//2+2), '#fdc978')
            d.line((a,y+4,b,y+4),LIGHT)
            d.rectangle((a,y+h-7,b,y+h-2),'#aa6351')
            for n in range(4):
                k=r.randint(a,b-3)
                d.rectangle((k,y+h-r.randint(7,12),k+3,y+h-4),'#ac6849')
        else:
            d.polygon([(a,y+6),(b,y+3),(b,y+8),(a,y+h//2+5)],'#718390')
            d.rectangle((a,y+h//2+8,b,y+h-2),'#354454')
        d.line((a,y+11,b,y+11),LINE,2)
        d.line((a,y+13,b,y+13), '#968074' if lit else '#748995')
    d.rectangle((x-4,y+h+1,x+w+4,y+h+5), '#6d6265',outline=LINE)
    d.line((x-4,y+h+1,x+w+4,y+h+1),'#b1a390')


def house(name,i):
    plaster, mortar, jamb, tile, fabric, panel, trim, glow=SHOPS[name]
    im=Image.new("RGBA",(192,192))
    d=ImageDraw.Draw(im)
    r=Random(i*11+63)
    d.rectangle((0,0,191,190),plaster,outline=LINE,width=2)
    for y in range(0,80,8):
        d.line((1,y,190,y),mortar)
        for x in range(y%16,190,16):
            d.line((x,y,x,y+7),mortar)
    for j in range(80):
        x,y=r.randrange(2,184),r.randrange(80)
        d.line((x,y,x+r.randrange(6),y),mortar)
    d.rectangle((1,0,190,6),jamb)
    d.rectangle((171,2,190,188),jamb)
    for x in (6,175):
        d.rectangle((x,0,x+5,189),mortar,outline=LINE)
        d.line((x+1,0,x+1,188),plaster)
        for y in (21,68,143,178):
            d.rectangle((x-1,y,x+6,y+2),LINE)
    for n,x in enumerate((20,72,124)):
        window(d,x,14,40,43,r, bool((i+n)%3),jamb)
    if i in (1,5,2):
        balcony(d,16,68,102,r)
    if i in (3,4,0):
        d.line([(61,16),(99,20),(125,17)],LINE)
        for x in range(66,122,15):
            c=r.choice(['#c57764','#ded1ba','#566888','#e6ba7f'])
            d.polygon([(x,20),(x+6,20),(x+11,24),(x+9,28),(x+7,26),(x+7,37),(x,36),(x,26),(x-2,27),(x-4,23)],c)
            d.line((x+1,21,x+9,21),IVORY)
    air(d,137,53)
    d.rectangle((0,75,191,191),jamb,outline=LINE,width=2)
    d.rectangle((8,78,183,185),NIGHT)
    # Shop interior: back panels and a strip of lamps behind the transom.
    d.rectangle((16,114,175,183),glow)
    for n in range(12):
        x=17+n*13
        d.rectangle((x,124,x+11,179),r.choice([panel,tile,jamb]))
        for y in range(129,172,13):
            d.line((x,y+9,x+13,y+9), '#9d724e',2)
            for m in range(3):
                c=r.choice([IVORY,trim,plaster,mortar,fabric,glow])
                d.rectangle((x+1+4*m,y+r.randrange(5),x+3+4*m,y+8),c)
    # Every full-height glass or recessed doorway has its own threshold.
    centre=[112,73,124,70,96,91][i]
    x=centre-24
    d.rectangle((x-4,111,x+51,185),LINE)
    d.rectangle((x,115,x+47,182),'#393946')
    d.rectangle((x+2,119,x+45,144),glow)
    d.rectangle((x+2,119,x+45,123),LIGHT)
    for a in (x+2,x+26):
        if i in (1,2,4):
            d.rectangle((a,126,a+19,180),'#374858',outline=NIGHT)
            d.polygon([(a+1,128),(a+17,128),(a+17,153),(a+1,164)],'#65808b')
            d.line((a+2,152,a+16,142),'#8f9d9b',2)
            d.line((a+15,145,a+15,158),LIGHT,2)
        else:
            d.rectangle((a,152,a+18,158),jamb)
            d.line((a,152,a+18,152),trim)
            d.rectangle((a+1,162,a+16,177),tile)
            d.line((a+3,148,a+3,151),IVORY,3)
    for a,b in [(15,x-6),(x+53,175)]:
        if b-a<8:continue
        d.rectangle((a,155,b,182),tile,outline=LINE)
        d.rectangle((a-2,154,b+2,158),glow,outline=LINE)
        for u in range(a+2,b-1,6):
            d.line((u,159,u,181),jamb,width=2)
        for u in range(a+2,b,25):
            d.line((u,114,u,154),LINE,2)
        if i in (1,5):flowerbox(d,a,154,b-a,r)
    for a in (2,179):
        d.rectangle((a,81,a+10,190),mortar,outline=LINE)
        d.rectangle((a+1,122,a+3,181),plaster)
        d.rectangle((a,176,a+10,190), '#535363',outline=LINE)
    d.rectangle((13,184,178,191),'#666272',outline=LINE)
    d.line((13,185,178,185),plaster,width=2)
    d.rectangle((x-3,184,x+49,189), '#a89a8f',outline=LINE)
    d.line((x,185,x+47,185), IVORY)
    # Fascia ID, valance, brackets. Text is added to the scene using Noto SC.
    d.rectangle((2,77,189,104),panel,outline=NIGHT,width=2)
    d.rectangle((6,80,185,100),panel,outline=trim)
    for a in (17,146):
        d.line((a,88,a+28,88),fabric,2)
        d.line((a+4,92,a+24,92),trim)
    for a in range(1,188,10):
        c=trim if i in (0,3,5) and a%30==11 else fabric
        d.polygon([(a+2,103),(a+10,103),(a+10,114),(a,114)],c)
        d.rectangle((a,115,a+9,119),panel)
        d.line((a,114,a+9,114),trim)
        d.line((a,119,a+9,119),LINE)
    d.line((0,102,191,102),NIGHT,width=2)
    d.line((12,121,176,121),LIGHT)
    return im


def roof(key):
    im=Image.new("RGBA",(192,32));d=ImageDraw.Draw(im)
    tile,frame=SHOPS[key][3],SHOPS[key][2]
    d.polygon([(1,24),(10,2),(182,2),(190,24)],tile,outline=LINE)
    for x in range(12,181,6):
        dx=int((x-96)/16)
        d.line((x,3,x+dx,23),LINE,3)
        d.line((x+1,3,x+dx+1,23),'#78838c')
    d.rectangle((8,0,184,4), '#57616f',outline=NIGHT)
    d.rectangle((0,22,191,31),frame,outline=NIGHT)
    d.line((1,22,190,22),'#c6a183')
    for x in range(4,192,12):
        d.rectangle((x,25,x+3,30),NIGHT)
    return im


def station(portal=False):
    im=Image.new("RGBA",(192,128));d=ImageDraw.Draw(im)
    steel='#74848e'; base='#3d515f'
    d.rectangle((3,26,188,127),base,outline=NIGHT,width=2)
    d.rectangle((15,34,177,124),NIGHT)
    d.rectangle((24,50,168,120),'#303b51')
    for x in (28,68,108,148):
        d.rectangle((x,53,x+19,58),LIGHT)
        d.line((x,59,x+19,59),AMBER)
    for i in range(9):
        y=74+i*6
        x=42-i*3
        d.rectangle((x,y,191-x,y+5),'#485669',outline=LINE)
        d.line((x,y,191-x,y),'#afada3',2)
    for x in (1,-1):
        left=x==1
        off=0 if left else 191
        for a,w,c in [(7,12,base),(8,3,'#b4c3bc'),(14,3,'#4f6971')]:
            d.line((off+x*a,48,off+x*a,126),c,w)
        for q in (21,70):
            d.line([(off+x*(q+15),68),(off+x*q,104),(off+x*q,122)],NIGHT,6)
            d.line([(off+x*(q+15),68),(off+x*q,104),(off+x*q,122)],'#91a7ac',3)
            d.line([(off+x*(q+15),68),(off+x*q,104)],IVORY)
    d.polygon([(0,23),(21,2),(171,2),(191,23),(191,51),(0,51)],base,outline=NIGHT,width=2)
    d.line((22,3,170,3),'#b1bdb6',2)
    for a in range(28,167,24):
        dx=int((a-96)/5)
        d.line((a,5,a+dx,21),steel,width=4)
        d.line((a,6,a+dx,21),'#aabec1')
    d.rectangle((1,21,190,48),'#286454' if not portal else '#815335',outline=NIGHT,width=2)
    d.line((4,23,187,23), '#94c187' if not portal else AMBER,2)
    d.line((0,49,191,49),'#b9ced1')
    for x in (8,158):
        d.rectangle((x,26,x+23,44), '#264451',outline='#719282')
        if not portal:
            d.polygon([(x+5,30),(x+19,30),(x+12,38)],IVORY)
        else:
            d.line((x+4,35,x+20,35),LIGHT,2)
    d.line((0,125,191,125),IVORY)
    return im


def service(version):
    im=Image.new('RGBA',(192,128));d=ImageDraw.Draw(im)
    r=Random(version+17)
    d.rectangle((0,0,191,127), '#50515e',outline=LINE)
    for y in range(0,128,12):
        for x in range((y//12%2)*12-24,192,24):
            d.rectangle((x,y,x+22,y+10),r.choice(['#696576','#656879','#635e6c','#706975']))
            d.line((x,y,x+22,y),'#8b8183')
    d.rectangle((0,1,191,14), '#75737a',outline=LINE)
    d.line((0,2,191,2),IVORY)
    for x in (4,174):
        d.rectangle((x,15,x+13,126),'#4e5564',outline=NIGHT)
        d.line((x+1,16,x+1,123),'#a1a7a1',3)
    if version in (2,3):
        d.rounded_rectangle((19,18,171,171),radius=51,fill='#474b5b',outline=LINE,width=4)
        d.rounded_rectangle((26,23,165,174),radius=50,fill='#1e293e',outline='#8b8183',width=3)
        for i in range(6):
            d.rectangle((40+i*18,43,50+i*18,46),LIGHT if not version%2 else AMBER)
            d.line((27,63+i*9,33,63+i*9),AMBER,2)
            d.line((157,63+i*9,163,63+i*9),AMBER,2)
        d.rectangle((27,116,164,127),'#363c4e')
        for x in range(34,165,28):
            d.rectangle((x,94,x+6,126),'#445164',outline=NIGHT)
            d.line((x,97,x+6,97),YELLOW_TINT,3)
    else:
        d.rectangle((20,22,171,124),NIGHT,outline=LINE,width=3)
        d.rectangle((25,53,165,123),'#364556')
        for x in range(27,162,22):
            for y in range(66,101,13):
                d.rectangle((x,y,x+15,y+9),r.choice(['#9e6d58','#475c67','#b0855e','#688378']))
                d.line((x,y,x+15,y),IVORY)
                d.line((x-2,y+10,x+20,y+10),NIGHT,2)
        for x in (51,122):
            d.rectangle((x,55,x+23,58),LIGHT)
        for x in range(22,171,6):
            d.line((x,25,x,49),'#694d46',4)
            d.line((x,25,x,49),'#92684c')
        for y in range(48,60,3):
            d.line((21,y,168,y),'#82919a',2)
        if not version:
            for x in (51,139):
                d.ellipse((x-15,93,x+15,123),NIGHT,outline='#7c8790',width=2)
                d.ellipse((x-10,98,x+10,118),'#505b67',outline='#94a09f')
                d.ellipse((x-3,105,x+3,111),NIGHT,outline=IVORY)
            d.rectangle((79,84,111,123),'#b3443b',outline=NIGHT)
            for y in range(88,122,7):
                d.line((81,y,109,y),LINE)
                d.line((92,y+2,98,y+2),IVORY)
        else:
            for x in (45,128):flowerbox(d,x,112,21,r)
        d.rectangle((21,124,170,127),'#988e89')
    return im


YELLOW_TINT='#e4a751'


def floor(glass):
    im=Image.new('RGBA',(192,96));d=ImageDraw.Draw(im)
    r=Random(52 if glass else 8)
    d.rectangle((0,0,191,95),'#3f526a' if glass else '#997c71',outline=LINE)
    for x in (0,62,126,188):
        d.rectangle((x,0,x+3,94),'#668291' if glass else '#705654')
        if x<180:
            window(d,x+7,8,44,60,r,r.random()<.54,'#617484' if glass else '#7e6763')
    if glass:
        slat(d,4,78,183,13,'#668293','#304158')
    else:
        balcony(d,6,83,176,r)
        air(d,149,64)
    return im


def taxi(blue=False):
    im=Image.new('RGBA',(160,64));d=ImageDraw.Draw(im)
    c=('#476089','#769bbe','#b0c6cc') if blue else ('#d67933','#ffba38','#fff387')
    d.ellipse((1,52,158,63),(20,22,38,120))
    if not blue:
        d.rectangle((67,1,87,9), '#bee3cf',outline=NIGHT)
        d.line((70,5,84,5),'#34846f',2)
    d.polygon([(4,35),(10,26),(28,22),(49,6),(97,6),(123,24),(151,30),(157,37),(155,51),(3,51)], c[1],outline=NIGHT,width=2)
    d.polygon([(27,25),(50,9),(95,9),(118,25)], '#35485e',outline=NIGHT,width=2)
    d.polygon([(34,23),(50,11),(66,11),(53,23)],'#8db0b7')
    d.polygon([(82,23),(96,11),(109,23)],'#7898a0')
    d.line((69,9,69,25),LINE,4)
    d.line((49,7,95,7),c[2],2)
    d.rectangle((5,36,153,47),c[0])
    d.rectangle((5,46,153,51), '#41435a',outline=NIGHT)
    d.line((8,31,148,31),c[2],2)
    d.line((7,41,152,41), '#576371' if blue else '#895036',2)
    for x in (42,71,113):d.line((x,27,x,45),c[0],1)
    for x in (47,79):d.line((x,33,x+5,33),NIGHT,2)
    for x in (30,128):
        d.ellipse((x-13,35,x+13,60),NIGHT)
        d.ellipse((x-8,40,x+8,55),'#848a93',outline='#191f30')
        d.ellipse((x-4,44,x+4,51),'#445268')
    d.rectangle((6,31,16,36),'#ac3a38',outline=NIGHT)
    d.rectangle((146,32,155,37),LIGHT,outline=NIGHT)
    body=im.resize((105,42),Image.Resampling.NEAREST)
    im=Image.new('RGBA',(160,64)); im.paste(body,(27,19))
    return im


def tree(night):
    im=Image.new('RGBA',(160,160));d=ImageDraw.Draw(im)
    r=Random(5 if night else 19)
    d.ellipse((13,145,150,159),(17,21,34,76))
    d.rectangle((50,143,111,157),'#64545b',outline=LINE,width=2)
    d.rectangle((48,141,113,147),'#a09b8f',outline=LINE,width=2)
    for x in (24,116,59,98):
        d.line([(80,145),(72+x//10,93),(x,56)],LINE,14)
        d.line([(82,145),(71+x//10,91),(x,54)],'#705750',8)
        d.line([(77,145),(69+x//10,91),(x,58)],'#b38660',2)
    p=['#1e354a','#224754','#37605d','#417268','#719574','#a3ad76'] if not night else ['#212e43','#254158','#2f505f','#356367','#5a7968','#7d9575']
    for x,y,radius in [(76,24,22),(44,46,29),(108,44,27),(129,68,22),(68,68,33),(31,81,19),(97,77,28)]:
        d.ellipse((x-radius,y-radius,x+radius,y+radius),p[0],outline=LINE)
        for i in range(95):
            a,b=r.randint(-radius,radius),r.randint(-radius,radius)
            if a*a+b*b>radius*radius:continue
            v=max(0,min(5,int(2.3-b/radius*2.0-a/radius*.8+r.uniform(-1,1))))
            d.polygon([(x+a-5,y+b+1),(x+a,y+b-3),(x+a+6,y+b-3),(x+a+2,y+b+1),(x+a-2,y+b+3)],p[v])
            d.line((x+a-4,y+b,x+a,y+b-2),p[min(5,v+1)])
    return im


def kit(key):
    x,y,w,h=CELLS[key]
    im=Image.new('RGBA',(w,h));d=ImageDraw.Draw(im)
    if key in ('Parking','Signal','Sign','Lamp'):
        pole=9 if key=='Lamp' else w//2
        d.rectangle((pole-3,12,pole+3,h-5),'#555e70',outline=NIGHT)
        d.line((pole-1,15,pole-1,h-5),'#b3ad9e')
        d.rectangle((pole-5,h-9,pole+5,h-2),'#4f5261',outline=LINE)
        if key=='Parking':
            d.rounded_rectangle((1,13,30,43),3,fill='#24658f',outline=IVORY,width=2)
            d.rectangle((6,44,25,54),YELLOW_TINT,outline=LINE)
            for a in (9,15,21):
                d.line((a-1,51,a+2,46),NIGHT,2)
        elif key=='Signal':
            d.rounded_rectangle((3,2,28,49),4,fill='#3b4350',outline=NIGHT,width=2)
            d.ellipse((8,6,23,21),'#693940',outline=NIGHT)
            d.ellipse((8,27,23,42),'#82d79f',outline=NIGHT)
            d.ellipse((15,28,18,31),LINE)
            d.line([(16,32),(15,35),(12,39)],LINE,2)
            d.line([(15,35),(18,36),(19,40)],LINE,2)
            d.line([(15,32),(12,34),(10,34)],LINE)
            d.line([(16,32),(18,34),(21,34)],LINE)
        elif key=='Sign':
            d.rounded_rectangle((4,8,123,38),3,fill='#295867',outline=LINE,width=2)
            d.rectangle((7,11,120,35),outline='#9fbfb0')
        else:
            d.line([(pole,55),(pole,27),(34,11),(58,11)],NIGHT,6)
            d.line([(pole,55),(pole,27),(34,11),(58,11)],'#8f978e',2)
            d.polygon([(34,11),(56,11),(62,19),(26,19)],'#45465a',outline=LINE)
            d.rectangle((30,19,58,22),LIGHT)
            d.rectangle((pole-2,65,pole+1,95), '#d29850')
    elif key=='Planter':
        d.rectangle((1,17,94,31),'#83594d',outline=LINE,width=2)
        for x in range(6,93,9):d.line((x,20,x,29),'#a4785d',2)
        flowerbox(d,3,17,88,Random(36))
    elif key in ('Northbound','Southbound'):
        d.ellipse((2,7,63,127),(14,24,42,125))
        d.rounded_rectangle((4,2,59,121),14,fill='#dfa037',outline=NIGHT,width=2)
        d.rounded_rectangle((9,8,54,112),9,fill='#ffc149',outline='#a45f39',width=2)
        for y in (23,76):
            d.rounded_rectangle((9,y,54,y+25),6,fill='#344b5e',outline=LINE,width=2)
            d.polygon([(16,y+4),(38,y+4),(27,y+20),(13,y+20)],'#7098a5')
        for x in (8,43):
            d.rectangle((x,5,x+12,10),LIGHT,outline=LINE)
            d.rectangle((x,112,x+12,117),'#9c4641',outline=LINE)
        d.rectangle((9,52,54,72),'#ffcf59',outline='#b88342')
        d.rectangle((22,56,41,65),'#e4e4c7',outline=LINE)
        if key=='Southbound':im=im.rotate(180)
        body=im.resize((41,86),Image.Resampling.NEAREST)
        im=Image.new('RGBA',(w,h)); im.paste(body,(11,41))
    elif key=='Eave':
        d.rectangle((0,0,191,95),'#38445a')
        for y in range(0,96,12):
            for x in range(0,192,8):
                d.rectangle((x,y,x+7,y+11),'#475367',outline='#222e43')
                d.line((x+2,y+2,x+2,y+9),'#738090')
        d.rectangle((0,25,191,32),'#938778',outline=LINE)
        d.line((0,26,191,26),IVORY,2)
    return im


def eastern(key):
    # Narrow retaining walls and a single shop bay fit the actual block ends;
    # no half cut-off subway entrance at the end of the map.
    _,_,w,h=CELLS[key]
    im=Image.new('RGBA',(w,h))
    d=ImageDraw.Draw(im)
    r=Random(801)
    for b in range(0,h,12):
        for a in range((b//12%2)*12-24,w,24):
            d.rectangle((a,b,a+23,b+11),r.choice(['#736879','#796e79','#7e7278','#706973']),outline='#5d5767')
            d.line((a+1,b+1,a+22,b+1),'#96848b')
    for a in (0,w-9):
        d.rectangle((a,0,a+8,h-1),'#615869',outline=LINE)
        d.line((a+1,0,a+1,h-1),'#9a8a85',2)
    d.rectangle((0,0,w-1,10),'#505160',outline=NIGHT)
    d.line((0,1,w-1,1),IVORY)
    if key=='FlowerWall':
        window(d,22,16,49,46,r,True,'#716863')
        balcony(d,12,78,68,r)
    elif key=='BrickEnd':
        slat(d,17,20,59,48,'#8a8189','#434957')
        flowerbox(d,20,77,57,r)
    elif key=='RepairDoor':
        # Extend the service booth with compact walls, keeping a real door.
        im.paste(service(0).crop((40,0,152,128)),(8,0))
    else:
        d.rectangle((9,12,86,127),NIGHT)
        d.rectangle((11,27,84,127), '#323b4b')
        for x in (18,62):d.line((x,44,x+16,44),LIGHT,3)
        if key=='EastStair':
            for k in range(8):
                d.rectangle((13,62+8*k,82,66+8*k),'#8b8382')
                d.line((13,62+8*k,82,62+8*k),IVORY)
            for a,f in [(13,1),(82,-1)]:
                d.line([(a+f*8,55),(a,97),(a,125)],NIGHT,6)
                d.line([(a+f*8,55),(a,97),(a,125)],'#98a2a7',3)
            d.rectangle((0,16,95,40),'#7a4c36',outline=LINE,width=2)
            d.line((3,18,92,18),AMBER)
        else:
            slat(d,13,53,68,72,'#536273','#273849')
            d.line((11,123,83,123),IVORY)
            flowerbox(d,21,27,54,r)
    return im


def export():
    atlas=Image.new('RGBA',DIMS)
    def put(key,im):
        x,y,w,h=CELLS[key]
        assert im.size==(w,h) and im.getbbox()
        atlas.paste(im,(x,y))
    for i,key in enumerate(SHOPS):
        put(key,house(key,i))
        put(key+'_roof',roof(key))
    put('Metro',station())
    put('Passage',station(True))
    for i,k in enumerate(['Workshop','Terrace','Arch','End']):put(k,service(i))
    for i,k in enumerate(['Apartment','Office']):put(k,floor(i))
    for i,k in enumerate(['Cab','Commuter']):put(k,taxi(i))
    for i,k in enumerate(['PlaneTree','NightTree']):put(k,tree(i))
    for k in ('EastEntry','EastStair','FlowerWall','BrickEnd','RepairDoor'):put(k,eastern(k))
    for k in ('Parking','Signal','Sign','Lamp','Planter','Northbound','Southbound','Eave'):
        put(k,kit(k))
    atlas.save(TARGET,optimize=True)
