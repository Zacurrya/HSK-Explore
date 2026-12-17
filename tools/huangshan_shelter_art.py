"""Original 32-pixel Huangshan rest-point kit; called by draw_huangshan_ascent.py.
Refs: UNESCO Mount Huangshan https://whc.unesco.org/en/list/547/ (granite, mist,
wind-shaped pines). This is a fictional rest point, not a specific medical facility.
"""
import math
from random import Random
from PIL import Image, ImageDraw

INK, SLATE, SHADE, STONE, LIT = '#2e3946','#475663','#62757d','#889b9e','#bdc8bb'
BLACK, TEAK, GRAIN = '#393136','#695245','#a98666'
PINE, JADE, MINT = '#284c47','#486a59','#8eab88'

def fittings():
    out={}
    def new(tag,w,h):
        im=Image.new('RGBA',(w,h));out[tag]=im
        return ImageDraw.Draw(im)
    # A single ridge/eave in three-quarter view over an open, timber-framed
    # rest bay. The far right bay is empty; the onward path lines up beneath it.
    d=new('trail_canopy',192,96)
    for x in (18,76,133,170):
        d.rectangle((x,25,x+4,77),fill=BLACK)
        d.rectangle((x+1,26,x+3,76),fill=TEAK)
    for y in (50,58):
        d.rectangle((20,y,130,y+2),fill=TEAK,outline=BLACK)
    d.polygon([(7,81),(169,81),(185,88),(27,88)],fill=STONE,outline=SLATE)
    d.line((27,89,185,89),fill=SHADE,width=2)
    for x in (27,86,146,178):
        d.rectangle((x-3,27,x+3,86),fill=BLACK)
        d.rectangle((x-2,29,x,80),fill=TEAK)
        d.line((x-2,32,x-2,79),fill=GRAIN)
        d.rectangle((x-5,81,x+5,85),fill=STONE,outline=SLATE)
        d.rectangle((x-4,80,x+4,81),fill=LIT)
        for k in (-1,1):
            d.line((x,48,x+k*12,34),fill=BLACK,width=3)
    # Sloping grey tiled roof with a thick shadow at the eave; no inn walls,
    # glowing lanterns or ornamental upturned eaves to confuse the vista.
    d.polygon([(2,26),(15,6),(164,6),(190,25),(185,32),(20,32)],fill=SLATE,outline=INK)
    d.polygon([(16,7),(163,7),(177,23),(7,23)],fill=SHADE)
    d.polygon([(162,8),(177,24),(187,24)],fill=STONE)
    for x in range(17,161,5):
        u=round((x-17)/146*20)-9
        d.line((x,8,x+u,24),fill=SLATE)
        d.line((x+1,9,x+u+1,22),fill=STONE)
    d.line((14,6,164,6),fill=LIT,width=2)
    d.line((6,24,183,24),fill=STONE,width=2)
    d.line((12,27,186,27),fill=INK,width=4)
    d.line((20,31,184,31),fill=GRAIN)
    # Windbreak / visible rescue cache on the sheltered side.
    d.rectangle((35,34,76,62),fill=BLACK)
    d.rectangle((37,36,74,60),fill=PINE,outline=MINT)
    d.rectangle((40,39,54,56),fill=JADE)
    d.rectangle((46,41,48,53),fill='#d8dfc9')
    d.rectangle((41,46,53,48),fill='#d8dfc9')
    d.rectangle((58,41,71,55),fill=JADE)
    d.line((61,45,68,45),fill=MINT);d.line((61,49,66,49),fill=MINT)
    for x in (39,69):
        d.rectangle((x,69,x+3,78),fill=BLACK)
    d.polygon([(36,65),(72,65),(78,69),(40,69)],fill=GRAIN,outline=BLACK)
    d=new('rescue_frame',64,64)
    # Folded canvas stretcher lashed upright beside a weatherproof first-aid
    # chest. Foot anchors are aligned to its 2-cell non-walkable plinth.
    for x in (5,22):
        d.line((x+7,4,x,58),fill=INK,width=3)
        d.line((x+7,5,x,56),fill=STONE)
        d.line((x,54,x-1,60),fill=BLACK,width=2)
    d.polygon([(11,10),(27,10),(22,50),(6,50)],fill=JADE,outline=PINE)
    d.line((12,11,8,47),fill=MINT)
    for y in (20,39):
        xx=round(12-y/7)
        d.line((xx,y,xx+15,y+1),fill=BLACK,width=3)
        d.point((xx+5,y),fill=STONE)
    d.polygon([(28,36),(53,34),(61,39),(34,42)],fill=MINT,outline=PINE)
    d.polygon([(28,37),(33,42),(33,58),(28,54)],fill=PINE,outline=INK)
    d.polygon([(33,42),(60,39),(60,56),(33,59)],fill=JADE,outline=INK)
    d.line((34,44,59,41),fill=MINT)
    d.rectangle((45,45,47,53),fill='#e0e4d1');d.rectangle((42,48,50,50),fill='#e0e4d1')
    d=new('rest_bench',32,32)
    for x in (4,25):
        d.rectangle((x,16,x+3,27),fill=INK)
        d.line((x+1,18,x+1,25),fill=SHADE)
    d.polygon([(1,13),(28,13),(31,17),(4,17)],fill=GRAIN,outline=BLACK)
    d.line((4,18,31,18),fill=TEAK,width=2)
    d.line((5,15,27,15),fill='#b19878')
    # Cut lightly weathered granite at the original 32px grid. Offset joints,
    # broken lichen seams and low highlight contrast keep the space walkable.
    for variant in range(4):
        d=new('miststone'+str(variant),32,32);rr=Random(903+variant)
        pale=['#9a9e92','#9ea197','#a0a297','#979c94','#a3a59a']
        d.rectangle((0,0,31,31),fill='#858e87')
        for y,split in [(0,[11,21,18,6][variant]),(16,[25,9,28,17][variant])]:
            for x,end in [(0,split-1),(split+1,31)]:
                d.rectangle((x,y,end,y+14),fill=rr.choice(pale))
                d.line((x,y,end,y),fill='#b1b2a3')
                d.line((x,y+14,end,y+14),fill='#91988d')
                if end-x>6:
                    for _ in range(6):
                        u=rr.randint(x+2,end-2);v=rr.randint(y+2,y+12)
                        d.line((u,v,min(end-1,u+rr.randrange(1,4)),v),fill=rr.choice(('#a8ac9e','#939b91')))
    d=new('stone_landing',64,64)
    # Recessed stone thresholds, not a runner floating in front of the gate.
    for i in range(3):
        y=32+i*9
        d.polygon([(7,y),(52,y),(56,y+5),(9,y+5)],fill='#a6aa9e',outline='#89938c')
        d.line((9,y+1,51,y+1),fill='#c1c4b5')
    return out

def weather_view():
    """Layers of stepped light/shade planes, never a tiled backdrop."""
    rr=Random(883)
    im=Image.new('RGBA',(896,704),'#c7d6cd');d=ImageDraw.Draw(im)
    def ridge(pts,base,col,light,tree):
        d.polygon(pts+[(914,base),(-24,base)],fill=col)
        for (x,y),(nx,ny) in zip(pts,pts[1:]):
            for u in range(x+1,nx-1,4):
                t=(u-x)/(nx-x);v=round(y+(ny-y)*t)
                if ny>y and rr.random()<.65:
                    dy=rr.randint(6,21);d.polygon([(u,v+1),(u+3,v+2),(u+2,v+dy),(u-3,v+dy+8)],fill=light)
                if tree and ny<y and rr.randrange(5)==0:
                    h=rr.randint(3,8)
                    d.line((u,v,u+1,v-h),fill=tree)
                    d.line((u-3,v-h+1,u+3,v-h),fill=tree)
                    d.line((u-2,v-2,u+4,v-3),fill=tree)
    def clouds(y,c1,c2,depth):
        pts=[];xx=-35
        while xx<936:
            v=round(y+4*math.sin(xx/59)+2*math.cos(xx/19));pts.append((xx,v));xx+=9
        d.polygon(pts+[(940,y+depth),(-35,y+depth)],fill=c1)
        for k in range(75):
            x=rr.randrange(896);v=rr.randint(y+7,y+max(8,depth-3));w=rr.randrange(7,41)
            d.line((x,v,x+w,v),fill=c2)
    ridge([(-24,36),(9,27),(22,31),(55,12),(70,8),(90,27),(135,42),(170,38),(183,22),(197,19),(209,25),(247,45),(287,37),(326,6),(338,3),(350,19),(368,28),(403,42),(426,37),(457,19),(469,21),(491,42),(556,47),(588,33),(617,10),(627,11),(645,24),(683,39),(712,30),(739,22),(764,28),(807,43),(834,29),(859,18),(896,26),(914,31)],106,'#9dafa9','#abbaae',None)
    clouds(51,'#c4d0c5','#d7ddce',40)
    ridge([(-24,31),(5,22),(20,26),(33,57),(48,60),(65,46),(83,42),(97,55),(120,85),(152,87),(181,60),(198,53),(209,59),(224,78),(261,94),(297,90),(314,77),(331,82),(351,70),(370,41),(381,31),(394,33),(401,47),(417,58),(426,54),(452,80),(489,95),(524,89),(542,74),(551,71),(572,91),(615,85),(647,57),(659,49),(674,51),(692,70),(716,92),(752,98),(785,82),(801,63),(817,67),(838,88),(873,92),(897,81),(914,65)],155,'#728987','#9eafa4','#617973')
    clouds(100,'#acbeb7','#c2cfc3',85)
    # A series of little pine-covered shoulders dropping through the clouds
    # on opposite sides below the paved terrace; not repeated summit art.
    for y in range(162,740,78):
        pts=[(-24,y)]
        for x in range(0,940,26):
            v=round(y+14*math.sin(x/61+y/121)+7*math.sin(x/19+y/87))
            pts.append((x,v))
        ridge(pts,y+60,'#8ca19d','#9fb1a7','#758e86')
        clouds(y+25,'#b8c8bf','#d6ddcf',52)
    return im
