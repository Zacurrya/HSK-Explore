"""Original native-pixel pieces for the Shuangta back lanes. Run the alley builder."""
from random import Random
from PIL import Image, ImageDraw

INK = '#212635'
W = '#ffefc5'
WOOD = '#633631'
JADE = '#316665'


def art(w,h):
    pic=Image.new('RGBA',(w,h))
    return pic,ImageDraw.Draw(pic)


def tiles(d,w,y):
    for j in range(4):
        t=y+j*8
        d.rectangle((0,t,w-1,t+7),['#465468','#485669','#415169','#364457'][j])
        for x in range(0,w,8):
            d.rectangle((x,t,x+3,t+7),'#2c3548')
            d.line((x+1,t+1,x+1,t+6),'#5b6c7d')
            d.line((x+4,t,x+7,t),'#263244')
            d.line((x+5,t+1,x+7,t+1),'#687985')
            d.point((x+1,t),'#91a1a6')


def ground(i,r):
    pic,d=art(32,32)
    if i==8:
        tiles(d,32,0)
    elif i in (9,10,11,12):
        d.rectangle((0,0,31,31),JADE)
        for j in range(8):
            x,y=r.randrange(29),r.randrange(32)
            d.line((x,y,x+r.randint(3,10),y),r.choice(['#377879','#387372','#538883','#2b5e63']))
    elif i==13: # shadowed courtyard or window well
        d.rectangle((0,0,31,31),'#455357')
        for _ in range(18):
            x,y=r.randrange(32),r.randrange(32)
            d.rectangle((x,y,x+3,y+1),r.choice(['#4e605c','#394749','#475e4c']))
    else:
        d.rectangle((0,0,31,31),'#6a7475')
        for y in (0,16):
            ends=[0,32] if not y else [0,16,32]
            for x,end in zip(ends,ends[1:]):
                c=r.choice(['#b6b5a6','#b1b2a7','#b7b7ac','#b3b2a4']) if i<4 else r.choice(['#909d98','#889692','#99a49e'])
                d.rectangle((x+1,y+1,end-1,y+15),c)
                d.line((x+1,y+1,end-1,y+1),'#cac7b7' if i<4 else '#acb6aa')
                for _ in range((end-x)//6):
                    a,b=r.randrange(x+1,end),y+r.randint(3,14)
                    d.line((a,b,min(end-1,a+r.randint(0,3)),b),r.choice(['#9faaa1','#8e9791','#a9af9e']))
    return pic


def lantern(d,x,y):
    d.line((x,y-9,x,y+24),INK)
    d.rounded_rectangle((x-9,y,x+9,y+21),8,'#b93d2b',INK)
    d.rounded_rectangle((x-6,y+1,x+5,y+18),6,'#e76732')
    d.rectangle((x-3,y+2,x+1,y+16),'#ffac4d')
    for t in (y,y+19):
        d.rectangle((x-5,t-1,x+5,t+2),'#71362d')
        d.line((x-4,t,x+4,t),'#e9a948')
    d.rectangle((x-1,y+22,x+1,y+28),'#c6462c')


def wall(kind,r):
    # Painted plaster and wooden shop bays, same sill and post scale across all widths.
    w,h=192,160
    pic,d=art(w,h)
    def box(x,y,a,b,c): d.rectangle((x,y,a,b),c)
    box(0,0,w-1,159,INK)
    box(1,48,190,154,['#e6dec8','#d4d3c0','#e1dfcc','#dfd0b3','#e7debf','#e6ddca'][kind])
    for j in range(3):
        for x in range(-24+(j%2)*12,191,24):
            box(x,135+j*8,x+23,142+j*8,'#474e50')
            box(x,135+j*8,x+22,141+j*8,['#939791','#7a8280','#606e70'][j])
    for j in range(120):
        x,y=r.randint(0,190),r.randint(65,154)
        box(x,y,x+r.randrange(3),y+1,r.choice(['#c5c2ae','#ede8d5','#ccbfaa']) if y<135 else '#727975')
    for x in (3,181):
        box(x,55,x+5,152,WOOD)
        box(x,56,x+1,148,'#aa6245')
        box(x-2,141,x+7,153,'#66747b')
        box(x-2,142,x+7,143,'#a6afaa')
    for x in [25,139]:
        box(x-2,82,x+30,122,'#9f9078')
        box(x,81,x+28,119,WOOD)
        for i in range(3):
            for j in range(3):
                a=x+3+i*8; b=84+j*11
                box(a,b,a+6,b+8,['#58908b','#d69356','#486576','#e6ad66','#f2b35e','#567c84'][kind])
                box(a,b,a+6,b+1,'#30394a')
                box(a,b+3,a+1,b+7,'#ffde92' if kind%2 else '#749e9d')
        box(x-4,119,x+32,124,'#596163')
        box(x-4,119,x+32,120,'#c8c3a7')
    box(71,77,121,155,INK)
    box(74,80,118,152,WOOD)
    for j in range(6):
        x=76+j*7
        box(x,84,x+5,149,['#8f563b','#32716d','#86513b','#824a3c','#925538','#4d686c'][kind])
        box(x,85,x,148,'#b3754c' if kind not in [1,5] else '#5a8c82')
        box(x+1,89,x+4,105,'#3b3338')
        box(x+1,91,x+4,99,'#c8935a' if kind!=5 else '#607988')
    for x in [91,100]:
        d.ellipse((x-2,116,x+2,121),'#d8a75b',INK)
    for j in range(2):
        box(69-3*j,150+4*j,123+3*j,154+4*j,'#6c716d')
        box(69-3*j,150+4*j,123+3*j,152+4*j,'#c7c4aa')
    # Sloped tile courses, capstone, shallow cast under the eaves.
    box(0,51,191,76,'#bcb9ac')
    tiles(d,192,21)
    box(0,52,191,59,INK)
    for x in range(0,192,8):
        d.ellipse((x,50,x+6,56),'#748291',INK)
        d.point((x+2,52),'#c1c5bb')
    box(0,59,191,64,WOOD)
    box(1,60,190,60,'#ae6944')
    box(0,17,191,20,'#838e91')
    box(0,0,191,15,'#36485e')
    for x in range(0,192,8):
        box(x,0,x+3,15,'#2a3547')
        box(x,0,x,15,'#586a7b')
    for x in [0,182]:
        for j in range(3):
            box(x,j*12,x+9,11+j*12,'#dcdac7')
            box(x,j*12,x+9,2+j*12,INK)
            box(x,j*12,x+9,j*12,'#889596')
    if kind in (1,3):
        for x in [65,126]:
            lantern(d,x,78)
    if kind in (2,4):
        # Dyed doorway curtains above a recessed counter; ivory bowls and large soup pot.
        box(62,78,130,149,'#3e2a2e')
        box(67,80,125,147,'#58332d')
        box(70,86,123,111,'#d2743c')
        for x in range(67,125,15):
            box(x,79,x+13,97,'#1b485b' if kind==2 else '#ab392d')
            box(x,96,x+13,96,'#eba956')
            box(x+10,80,x+11,94,'#347480' if kind==2 else '#d96641')
        box(61,119,130,123,'#bd7447')
        box(62,124,129,126,INK)
        box(65,127,127,148,'#8b4331')
        for x in range(69,129,7):
            box(x,128,x,146,'#b7623d')
        for x in [72,85,98]:
            d.pieslice((x,108,x+11,119),0,180,W,'#afbeac')
            box(x,113,x+11,113,'#eff4d1')
        box(108,106,121,118,'#3e4650')
        box(106,106,123,108,'#858882')
        box(112,104,117,105,INK)
    if kind in [2,3,4]:
        box(64,57,128,77,INK)
        box(66,59,126,75,'#c98c45')
        box(67,60,125,74,'#543334')
        # A tiny tea cup / noodle-bowl seal, not an English location label.
        box(88,66,104,67,W)
        if kind==2:
            box(90,66,102,72,W)
            d.arc((102,66,107,71),270,100,W,2)
            d.line((96,64,94,62),'#cf9152')
        else:
            d.pieslice((88,62,104,72),0,180,W)
            d.line((100,66,107,61),W)
            d.line((102,66,110,63),W)
        d.line((89,73,103,73),'#cf9152')
        for x in [71,119]:
            d.polygon([(x-2,67),(x,65),(x+2,67),(x,69)],'#e0a558')
    if kind==4:
        for x in [58,134]:
            lantern(d,x,78)
    if kind in [0,5]:
        box(9,85,10,146,'#758b8d')
        box(11,85,12,146,'#b7b8a3')
        box(10,133,17,135,'#758b8d')
        for j in range(16):
            x=r.randint(130,174); y=r.randint(137,156)
            box(x,y,x+4,y+1,'#556d51')
    return pic


def laundry(phase):
    pic,d=art(160,64)
    for x in range(160):
        d.point((x,3+x*(159-x)//630),INK)
    for i,(x,col,hi,lo) in enumerate([(21,'#d76b4c','#ffbc82','#933d36'),(44,'#f9e8bc','#fff7dc','#c5b594'),
                                     (72,'#3b7896','#75b4c2','#2c455e'),(100,'#96b9a4','#d6dfb1','#486d66'),
                                     (124,'#ce9460','#fbd890','#9b563c')]):
        y=3+x*(159-x)//630
        k=phase*(2 if i%2==0 else 1)
        if i%2==0:
            shape=[(-6,0),(-14,6),(-10,13),(-7,11),(-7+k,24),(8+k,24),(7,11),(10,13),(14,6),(6,0),(3,0),(1,3),(-2,3),(-4,0)]
        else:
            shape=[(-8,0),(7,0),(7+k,30),(-8+k,30)]
        d.polygon([(x+a,y+b) for a,b in shape],col,INK)
        d.line((x-5,y+5,x-5+k,y+21),hi,2)
        d.line((x+4,y+7,x+4+k,y+22),lo,2)
        if i in [1,2]:
            for t in [14,18]:
                d.line((x-6+k,y+t,x+6+k,y+t),hi)
        for t in [x-5,x+4]:
            d.rectangle((t,y-2,t+1,y+3),'#b1763f')
            d.point((t,y-1),'#f2ce7d')
    for x in [1,156]:
        d.rectangle((x,0,x+2,9),WOOD)
    return pic


def plant(r):
    pic,d=art(64,64)
    d.ellipse((11,52,56,63),(24,30,41,120))
    d.polygon([(15,39),(49,39),(45,58),(21,58)],'#a95d3b',INK)
    d.rectangle((13,37,50,43),'#db9359',INK)
    d.line((21,45,24,55),'#df9a63',3)
    d.line((44,45,42,55),'#734033',3)
    for j in range(52):
        x,y=r.randrange(6,55),r.randrange(14,36)
        if (x-31)**2+(y-25)**2>495: continue
        d.ellipse((x-4,y-3,x+4,y+6),r.choice(['#285548','#347254','#548549']),'#22433e')
        d.line((x-1,y-1,x+2,y-2),'#91b65b',2)
    for x,y in [(23,17),(31,26),(39,16),(16,27)]:
        d.rectangle((x-3,y-2,x+3,y+2),'#de6750')
        d.rectangle((x-1,y-3,x+1,y+3),'#f68a66')
        d.point((x,y),W)
    return pic


def cat():
    pic,d=art(32,32)
    d.ellipse((1,25,29,29),(29,31,43,125))
    d.line([(20,22),(26,24),(29,20),(29,16)],INK,5)
    d.line([(20,22),(26,24),(29,20),(29,16)],'#d8863d',3)
    d.ellipse((6,11,22,27),'#c97437',INK)
    d.polygon([(4,7),(4,1),(10,5),(15,5),(22,1),(22,11),(19,16),(13,18),(7,16),(4,13)],'#df883b',INK)
    d.ellipse((8,12,17,17),W)
    for x in (8,16):
        d.rectangle((x,9,x+1,11),INK)
        d.line((x,22,x,25),W,2)
    d.point((12,13),INK)
    for x in (10,13,16): d.line((x,6,x,7),WOOD)
    return pic


def bridge_edge():
    # Elevated stone parapet island. Deck slopes gradually, the stair edge is for feet.
    im,d=art(32,352)
    for t in range(352):
        k=min(14,t//8,(351-t)//8)
        d.line((2,t,29,t),'#414b54')
        d.line((3+k//2,t,26,t),'#80888b')
        d.line((17,t,26,t),'#acafa0')
        d.point((27,t),'#e1dcc4')
        if t%9 ==0 and (t<96 or t>256):
            d.line((16,t,26,t),'#575d5d')
        if t%9 ==1 and (t<96 or t>256):
            d.line((16,t,26,t),'#e5dfca')
    for t in range(0,335,42):
        d.rectangle((6,t,17,t+19),'#3a424d')
        d.rectangle((7,t+1,15,t+15),'#909797')
        d.rectangle((4,t,20,t+8),'#b5b7ac',INK)
        d.line((5,t+1,19,t+1),'#ece5d0')
    return im


def quay():
    im,d=art(64,64)
    for j in range(4):
        y=23+j*10
        for x in range(-16*(j%2),64,32):
            d.rectangle((x,y,x+31,y+9),['#a8ad9f','#838b82','#60787b','#465b61'][j],'#384a52')
    for x in [4,35]:
        d.rectangle((x,6,x+8,23),'#a2a494',INK)
        d.rectangle((x-2,4,x+10,9),'#cecbb6',INK)
    for y in [12,19]:
        d.rectangle((0,y,63,y+3),'#9faaa1',INK)
        d.line((0,y,63,y),'#d2d2be')
    d.rectangle((0,23,63,27),'#a3a999',INK)
    d.line((0,24,63,24),'#dfd9c6')
    d.line((0,61,63,61),'#418283')
    return im


def ramp(i):
    im,d=art(32,32)
    shade=['#8e9c9b','#a8ada2','#b9bcaa','#c6c6ae'][i]
    d.rectangle((0,0,31,31),shade)
    for x in [2,28]:
        d.line((x,0,x,31),'#70797b')
        d.line((x+1,0,x+1,31),'#dbd7c2')
    for y in [0,16]:
        d.line((0,y,31,y),'#838880')
        d.line((0,y+1,31,y+1),'#e3dcc4')
    return im


def atlas():
    r=Random(367)
    sheet,d=art(1024,768)
    refs={}
    def piece(name,x,y,im):
        sheet.paste(im,(x,y))
        refs[name]=(x,y,im.width,im.height)
    for i in range(14):
        sheet.paste(ground(i,r),(i*32,0))
    for i in range(4):
        sheet.paste(ramp(i),((14+i)*32,0))
    for i in range(6):
        piece('Home'+str(i),192*(i%3),32+(i//3)*160,wall(i,r))
    for i in [-1,0,1]:
        piece('Laundry'+str(i+1),(i+1)*160,352,laundry(i))
    piece('Quay',576,32,quay())
    piece('Terrace',576,96,bridge_edge())
    piece('Potted',640,32,plant(r))
    piece('Resident',704,32,cat())
    im,p=art(32,32)
    p.pieslice((3,10,27,28),0,180,'#c3d7d1',INK)
    p.ellipse((3,14,27,21),'#c1a455',INK)
    p.line((6,22,24,22),'#427c90')
    piece('Dish',736,32,im)
    im,p=art(32,32)
    for y in (2,15):
        p.ellipse((4,y,23,y+7),'#ef9f56')
        p.polygon([(19,y+4),(28,y),(28,y+7)],'#e46d39')
        p.rectangle((9,y+1,11,y+5),'#f5e9cc')
        p.point((6,y+3),INK)
        p.line((1,y+8,23,y+8),'#6aacab')
    piece('Koi',768,32,im)
    # Soft-edged native pixel shadows; one shared cast for walkable thresholds.
    im,p=art(192,32)
    p.polygon([(0,0),(191,0),(191,8),(165,11),(154,17),(10,17)],(28,34,54,63))
    piece('Shadow',608,96,im)
    im,p=art(160,32)
    for i in range(8):
        p.rectangle((0,4*i,159,4*i+3),(28,31,52,74-i*9))
    piece('Shade',608,128,im)
    im,p=art(128,96)
    for j in range(130):
        x,y=r.randint(0,125),r.randint(5,79)
        if ((x-64)/65)**2+((y-43)/45)**2>1: continue
        p.ellipse((x-9,y-7,x+10,y+10),r.choice(['#204942','#2d6252','#39724c']),'#213e40')
        p.line((x-5,y-5,x,y-6,x+4,y-4),r.choice(['#73a749','#91af53','#4f8848']),3)
        p.line((x-4,y-1,x-2,y-2),'#a5bb53')
    piece('Garden',640,160,im)
    im,p=art(192,128)
    p.rectangle((0,34,191,127),'#505860')
    p.rectangle((2,35,189,44),'#bbaf98')
    p.polygon([(2,41),(190,41),(187,120),(4,120)],'#e5dec2',INK)
    p.rectangle((2,88,189,124),'#717d7f')
    for y in range(91,125,8):
        p.line((2,y,188,y),'#58636a')
    for x in [42,138]:
        p.ellipse((x-18,42,x+16,78),WOOD,INK)
        p.ellipse((x-15,45,x+13,75),'#2a4540','#c89361')
        for i in range(-9,10,9):
            p.line((x+i,49,x+i,71),'#a75739',3)
            p.line((x-11,60+i,x+10,60+i),'#a75739',3)
    tiles(p,192,1)
    p.line((0,33,191,33),INK,3)
    piece('Lattice',640,256,im)
    im,p=art(192,64)
    p.rectangle((0,26,191,61),'#43525d')
    for x in range(0,192,24):
        p.rectangle((x,26,x+22,60),'#808986')
        for j in range(5):
            y=27+j*7
            p.rectangle((x,y,x+22,y+1),'#b2b6a8')
    p.line((0,28,191,28),'#dedcc6',2)
    for x in range(0,192,48):
        p.rectangle((x+3,5,x+10,28),'#c2bda9',INK)
        p.rectangle((x+1,3,x+12,8),'#eee1bf',INK)
    p.rectangle((0,15,191,19),'#c7c4ae',INK)
    piece('Stair',608,384,im)
    im,p=art(64,64)
    for i in range(2):
        p.line((7,7+i*5,58,7+i*5),'#473928',2)
    for x in [5,55]:
        p.rectangle((x,5,x+3,39),'#53403b',INK)
        p.rectangle((x-2,39,x+7,42),'#757d7a',INK)
    for x in [18,27,36,45]:
        p.arc((x,18,x+8,40),180,360,INK,2)
        p.line((x,28,x,40),INK,2)
    piece('Rack',800,384,im)
    # Alternating rows use another palette, and face the opposite direction.
    for i in range(3):
        alt=sheet.crop((i*160,352,(i+1)*160,416)).transpose(Image.Transpose.FLIP_LEFT_RIGHT)
        swap={'#d76b4c':'#6597a2','#ce9460':'#ad4541','#3b7896':'#887593','#96b9a4':'#f3d590'}
        change={bytes.fromhex(a[1:]):tuple(bytes.fromhex(b[1:])) for a,b in swap.items()}
        alt.putdata([(*change.get(bytes(col[:3]),col[:3]),col[3]) for col in alt.getdata()])
        piece('Drying'+str(i),160*i,416,alt)
    im,p=art(128,32)
    for x,w in [(7,13),(28,16),(60,15),(89,12),(110,16)]:
        p.polygon([(x,13),(x+w,12),(x+w-8,24),(x-6,24)],(19,31,51,29))
        p.line((x,12,x+w,12),(21,27,45,44))
    piece('Cast',480,448,im)
    im,p=art(96,96)
    for i in range(12):
        x,y=r.randrange(0,68),r.randrange(0,68)
        p.ellipse((x,y,x+24,y+26),(16,37,47,26))
    for i in range(55):
        x,y=r.randrange(8,84),r.randrange(9,87)
        p.rectangle((x,y,x+6,y+4),(16,37,47,19))
    piece('Leaves',608,448,im)
    im,p=art(64,128)
    for y in range(128):
        width=r.randint(20,27)
        p.line((0,y,width,y),(13,38,41,95))
        p.line((width,y,width+r.randint(8,25),y),(13,38,41,35))
    piece('WaterShade',0,480,im)
    for frame in range(6):
        im,p=art(32,32)
        for i in [0,1,2]:
            for j in range(19):
                y=(j+frame*3)%19
                x=9+i*6+round((y/5+1)*[0,1,1,.5,0,-.5,-1,-1][((y+i*2-frame)+16)%8])
                if j%5:
                    p.line((x,31-y,x+1,31-y),(255,241,215,max(0,210-10*y)))
        piece('Steam'+str(frame),64+32*frame,480,im)
    return sheet.crop((0,0,864,608)),refs
