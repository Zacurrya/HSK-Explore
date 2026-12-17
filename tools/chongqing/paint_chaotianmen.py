"""Original 1:1 pixel art for the Chaotianmen draft; offline, never at startup."""
from math import sin
from pathlib import Path
from random import Random
from PIL import Image, ImageDraw, ImageFont
import argparse
import json

ROOT = Path(__file__).resolve().parents[2]
ART = ROOT / 'assets/art'
PROPS = ART / 'props/chaotianmen'
INK, NAVY, CREAM = '#282b37', '#334455', '#fff1c1'
SLATE = ['#424655','#626575','#878283','#a09b94','#c5b9a2','#ebdebd']
RUST = ['#563438','#893d36','#be5136','#ed8641','#ffc65e','#ffe59b']
JADE = ['#233945','#275563','#26747b','#41988f','#83be9c','#cdd495']
PALETTE = [RUST, JADE, ['#3d3a49','#63405a','#925469','#b66b71','#de9277','#f2bd80'],SLATE]
CJK = ImageFont.truetype(str(ART/'ui/fonts/fusion/hanzi.otf'),12)


def new(w,h,color=None):
    im = Image.new('RGBA',(w,h),color)
    d = ImageDraw.Draw(im)
    d.fontmode='1'
    return im,d


def save(im,name):
    im.save(PROPS / (name+'.png'))


def caption(d,pos,copy,ink=CREAM):
    d.text(pos,copy,ink,CJK,anchor='mm')


def tiles():
    # Eight by six, 32px cells, no spacing. No collision or peering inferred.
    rng = Random(1948)
    atlas = Image.new('RGBA',(256,192))
    key = [
        'Sandstone paving 0-3; cool overlook 4-7',
        'Slate paving 0-3; 4 tactile line, 5 stop, 6 stair, 7 stair landing',
        'Retaining masonry 0-3; 4 cornice, 5 plinth, 6 stair left, 7 stair right',
        'Balustrade 0 start, 1 middle, 2 end, 3 corner; 4-7 trailing ivy',
        'Jialing water 0-3; Yangtze water 4-7',
        'Floor inlay 0-3 N/E/S/W, 4-7 NE/SE/SW/NW',
    ]
    for y in range(6):
        for x in range(8):
            im,d=new(32,32)
            r,l=d.rectangle,d.line
            if y==0 or (y in [1,2] and x<4) or y==5:
                if y==0:
                    shades=['#998978','#bca889','#c4ae8e','#ccb697','#e6caa5'] if x<4 else ['#7d8483','#a6aea5','#adb5a9','#b5bcb4','#ccd2c2']
                elif y==2:
                    shades=['#3c3b48','#635b5b','#6b6361','#746a66','#8d7e71']
                else:
                    shades=['#5b6168','#767c80','#7a8386','#838a8b','#9ba19e']
                for v in [0,16]:
                    for i in range(-v,32,32):
                        r((i,v,i+31,v+15),shades[0])
                        r((i+1,v+1,i+31,v+15),rng.choice(shades[1:4]))
                        l((i+1,v+1,i+29,v+1),shades[4])
                        if y==2:
                            l((i+1,v+14,i+31,v+14),'#565059')
                            l((i+2,v+2,i+2,v+10),shades[4])
                        for _ in range(11 if y==2 else 4):
                            xx,yy = rng.randrange(i+2,i+29),rng.randrange(v+2,v+15)
                            l((xx,yy,xx+rng.choice([0,0,1,2]),yy),rng.choice(shades[1:]))
                if y==5:
                    for side in ['N','E','S','W','NE','SE','SW','NW'][x]:
                        for j,c in enumerate([SLATE[0], SLATE[3], CREAM, SLATE[4], SLATE[1]]):
                            l({'N':(0,j,31,j),'S':(0,31-j,31,31-j),'E':(31-j,0,31-j,31),'W':(j,0,j,31)}[side],c)
            elif y==1:
                if x<6:
                    r((0,0,31,31),'#80603e')
                    r((0,1,30 if x==5 else 31,30),'#bd8f4a')
                    for j in range(4,31,6):
                        for i in (range(4,31,6) if x==5 else [0]):
                            w=3 if x==5 else 31
                            r((i,j,i+w,j+3),'#88633b')
                            r((i,j,i+w,j+2),'#dfb557')
                            l((i,j,i+w,j),'#f7d983')
                else:
                    for j in range(0,32,8 if x==6 else 32):
                        for h,c in enumerate([SLATE[5],SLATE[4],SLATE[4],SLATE[4],SLATE[3],SLATE[1],SLATE[1],SLATE[0]]):
                            l((0,j+h,31,j+h),c)
                        if x==7:
                            r((0,8,31,31),SLATE[3])
                            l((0,9,31,9),SLATE[4])
                        l((0,j,0,j+4),SLATE[2])
                        l((17,j+5,26,j+5),SLATE[2])
            elif y==2:
                if x in [4,5]:
                    for a,b,c in [(0,31,1),(0,21,2),(0,3,4),(5,5,0),(6,11,3),(7,7,4),(12,15,0),(22,24,1),(25,26,4),(28,29,0)]:
                        r((0,a,31,b),SLATE[c])
                    if x==5:
                        im=im.transpose(Image.Transpose.FLIP_TOP_BOTTOM)
                else:
                    for a,b,c in [(0,31,0),(1,29,2),(4,22,3),(5,19,4),(5,6,5),(23,25,1),(30,31,1)]:
                        r((a,0,b,31),SLATE[c])
                    l((3,0,20,0),SLATE[2])
                    if x==7:im=im.transpose(Image.Transpose.FLIP_LEFT_RIGHT)
            elif y==3:
                if x<4:
                    for i in range(5,32,8):
                        r((i,8,i+2,28),NAVY)
                        l((i,9,i,24),SLATE[3])
                    for a,b,c in [(25,31,0),(26,28,3),(26,26,5),(7,10,0),(7,7,4),(8,8,3),(19,20,1)]:
                        r((0,a,31,b),SLATE[c])
                    for i in ([0,22] if x==3 else [0 if x!=2 else 22]):
                        r((i,1,i+9,29),NAVY)
                        r((i+1,2,i+7,26),SLATE[3])
                        r((i,1,i+9,5),SLATE[4])
                        l((i,1,i+9,1),CREAM)
                        r((i+2,8,i+4,25),SLATE[4])
                        if x!=1:
                            r((i+1,8,i+7,12),RUST[4],RUST[0])
                            l((i+2,9,i+6,9),RUST[5])
                else:
                    for j in range(14):
                        i=rng.randint(0,29)
                        for k in range(0,rng.randint(5,29),3):
                            t=max(0,min(28,i+rng.randint(-2,2)))
                            r((t,k,t+3,k+2),rng.choice(['#293f45','#355243','#425748','#5e724b']))
                            if rng.randint(0,3)==1:l((t,k,t+1,k),'#839550')
            elif y==4:
                shades = ['#327885','#438d90','#70b799','#b0d5ae'] if x<4 else ['#9b7657','#b98a5a','#d4a86a','#f0cf8b']
                r((0,0,31,31),shades[1])
                for _ in range(15):
                    i,j=rng.randrange(32),rng.randrange(32)
                    l((i,j,i+rng.randrange(1,12),j),rng.choice(shades[:3]))
            assert im.getbbox() and (y==3 or im.getchannel('A').getextrema()==(255,255))
            atlas.paste(im,(32*x,32*y))
    base = ART/'tilesets/chongqing'
    atlas.save(base/'chaotianmen.png')
    (base/'chaotianmen_index.json').write_text(json.dumps({'cell_px':32,'spacing':0,'margin':0,'columns':8,'rows':key},indent=2)+'\n')
    resource='''[gd_resource type="TileSet" format=3]

[ext_resource type="Texture2D" path="res://assets/art/tilesets/chongqing/chaotianmen.png" id="T"]

[sub_resource type="TileSetAtlasSource" id="A"]
texture = ExtResource("T")
texture_region_size = Vector2i(32, 32)
'''
    resource+=''.join(f'{x}:{y}/0 = 0\n' for y in range(6) for x in range(8))
    (ROOT/'assets/tilesets/chaotianmen.tres').write_text(resource+'\n[resource]\ntile_size = Vector2i(32, 32)\nsources/0 = SubResource("A")\n')


def coat(d,x,y,p):
    line,r = d.line,d.rectangle
    line((x+9,y,x+12,y,x+12,y+3,x,y+10,x+22,y+10,x+12,y+3),SLATE[4])
    d.polygon([(x+2,y+8),(x+8,y+5),(x+13,y+5),(x+20,y+8),(x+23,y+19),(x+20,y+20),(x+18,y+15),(x+19,y+31),(x+4,y+31),(x+5,y+15),(x+2,y+20),(x,y+19)],p[2],INK)
    r((x+6,y+9,x+15,y+28),p[3])
    line((x+7,y+5,x+11,y+12,x+15,y+5),p[5],2)
    line((x+11,y+11,x+11,y+28),p[1])
    for j in range(14,29,4):d.point((x+12,y+j),p[5])
    for k in [5,14]:line((x+k,y+21,x+k+3,y+21),p[1])
    line((x+5,y+29,x+17,y+29),p[4])


def shop(variant):
    """224 x 224; local adjacent 2-storey bays, never a distant tower scale."""
    rng=Random(455+variant)
    im,d=new(224,224)
    r,l=d.rectangle,d.line
    p=PALETTE[variant]
    wall=['#c1997a','#b8afb1','#d7ac87','#95a29c'][variant]
    r((0,0,223,223),wall,INK,2)
    for y in range(1,220,8):
        l((2,y,218,y),'#756563' if variant==0 else '#746765')
        for x in range(0 if y%16==1 else 11,221,22):
            l((x,y,x,y+7),'#807069')
    for x in [8,78,148]:
        r((x,8,x+60,78),SLATE[4],INK,2)
        r((x+4,12,x+55,72),'#455566',SLATE[2])
        for i in range(x+6,x+54,16):
            r((i,15,i+12,68),rng.choice(['#698485','#597583','#738a8c']))
            r((i,39,i+12,67),'#41505e')
            l((i+1,33,i+11,23),SLATE[4])
            l((i+1,36,i+11,26),SLATE[4])
            if rng.choice([0,1]):
                r((i,43,i+3,66),p[2])
                l((i+4,43,i+4,66),p[3])
        r((x-3,74,x+63,82),SLATE[0],INK)
        l((x,75,x+62,75),SLATE[5],2)
        for i in range(x,x+61,9):r((i,57,i+2,77),SLATE[1],INK)
        r((x,55,x+61,58),SLATE[4],INK)
    for x in [4,217]:
        r((x-2,4,x+2,215),SLATE[2],INK)
        l((x,4,x,215),SLATE[4])
    x=(16,88,158,81)[variant]
    r((x,47,x+45,72),SLATE[4],INK)
    d.ellipse((x+4,49,x+23,69),SLATE[1],SLATE[3],2)
    for i in range(20):
        l((x+6+i%3,51+i,x+20-i%3,51+i),SLATE[2])
    for i in range(6):l((x+27,51+i*3,x+41,51+i*3),SLATE[2])
    r((4,91,219,220),NAVY,INK,2)
    for x in range(9,212,6):l((x,116,x,217),INK)
    for x in [4,204]:
        r((x,94,x+15,218),p[1],INK)
        r((x+3,101,x+6,216),p[3])
        r((x+1,205,x+14,219),SLATE[2],INK)
    if variant==3:
        r((20,120,203,218),SLATE[2],INK,2)
        r((24,124,199,216),NAVY,INK)
        for i in range(26,196,44):
            r((i,132,i+38,214),'#426774',INK,2)
            r((i+3,136,i+34,196),'#699496')
            d.polygon([(i+3,136),(i+32,136),(i+3,189)],'#8ab3ac')
            r((i+1,168,i+36,173),SLATE[4])
            r((i+1,174,i+36,177),RUST[2])
            r((i+30,161,i+31,186),CREAM)
        # Two outer glass leaves frame a flight down to the paid concourse.
        r((66,131,154,216),INK)
        r((69,134,152,214),'#354959')
        for j in range(5):
            r((73,138+5*j,148,141+5*j),'#435a68')
        l((76,136,144,136),CREAM,2)
        r((88,144,132,156),JADE[1],JADE[4])
        caption(d,(110,150),'进 站')
        for j in range(7):
            yy=167+j*7
            r((87-j*3,yy,134+j*3,yy+5),SLATE[1])
            l((87-j*3,yy+2,134+j*3,yy+2),SLATE[3])
            l((87-j*3,yy+3,134+j*3,yy+3),SLATE[4])
        for a,b in ((69,86),(151,134)):
            l((a,213,b,166),INK,5)
            l((a,208,b,163),SLATE[4],3)
            l((a,208,b,163),CREAM)
        r((0,86,223,128),SLATE[0],INK,2)
        r((4,90,219,122),'#285467',INK)
        r((21,95,44,117),'#be413b')
        caption(d,(33,105),'1')
        caption(d,(115,105),'朝 天 门 站')
        r((4,118,219,119),SLATE[3])
        r((1,126,221,127),SLATE[4])
    else:
        # Real hanging clothes inside deep shade; 44 x 75 door opening.
        r((78,137,144,219),p[1],INK,2)
        r((87,142,134,219),'#191e29',SLATE[4],2)
        for i in range(3):
            r((91,144+i*4,131,147+i*4),SLATE[1],INK)
        r((123,161,130,217),p[0])
        l((125,161,125,213),p[3])
        # Tall glazed commercial leaf. A low, dark rail is part of the
        # glazing, not a chest-height or NPC-height separate doorway.
        d.polygon([(91,156),(121,156),(121,161),(91,189)],NAVY)
        l((91,192,119,164),SLATE[0])
        l((92,194,120,166),SLATE[0])
        r((91,203,121,214),SLATE[0],INK)
        r((116,175,118,193),p[4],p[1])
        l((117,175,117,193),CREAM)
        r((98,141,119,144),RUST[4 if variant==0 else 3],p[0])
        l((99,143,118,143),CREAM)
        l((94,216,128,216),SLATE[3])
        for i in [20,146]:
            r((i,139,i+56,141),SLATE[4],INK)
            if variant==1 and i>30:
                for j in range(2):
                    coat(d,i+6+j*23,141,PALETTE[1+j])
            elif variant==2 or (variant==0 and i<30):
                for j in range(5):
                    color=PALETTE[(j+variant+i//24)%4]
                    x=i+2+j*10
                    h=143+(j+variant)%3*3
                    r((x,h,x+10,176),color[1],INK)
                    r((x+1,h+1,x+7,175),color[3])
                    l((x+2,h+1,x+2,174),color[4])
                    r((x,h-2,x+10,h+1),color[5],color[2])
                    for b in [h+5,168]:
                        l((x+1,b,x+9,b+1),color[0])
                        l((x+1,b+1,x+9,b+2),color[4])
            else:
                for j in range(3):
                    coat(d,i+2+j*15,140+j%2,PALETTE[(j+variant+i//24)%4])
            for yy in [178,197]:r((i,yy,i+55,yy+17),p[0],INK)
            for k in range(3):
                for j in range(6):
                    fabric=PALETTE[(k+variant+j//2)%4]
                    r((i+2+k*18,178+j*6,i+17+k*18,182+j*6),fabric[2],INK)
                    l((i+4+k*18,179+j*6,i+14+k*18,179+j*6),fabric[4])
        r((0,83,223,110),p[1],INK,2)
        r((8,86,215,106),p[0],p[4])
        caption(d,(112,96),['锦 记 布 行','成 衣 批 发','丝 绸 商 行'][variant])
        for i in range(0,222,16):
            c=p[3] if i%32==0 else '#e1bc89'
            r((i,110,i+15,131),c)
            l((i,110,i,132),p[1])
            l((i+1,110,i+1,132),p[4])
            r((i,132,i+15,137),p[2] if i%32==0 else '#b49778',INK)
        l((0,109,223,109),INK)
        l((0,130,223,130),CREAM)
        if variant==1:
            r((1,110,222,134),p[2],INK)
            for j in [111,118,126,129]:
                l((2,j,221,j),p[3])
                l((2,j+2,221,j+2),p[1])
            for x in [4,209]:
                l((x+4,133,x+4,142),RUST[0])
                d.ellipse((x-2,141,x+11,156),RUST[2],INK)
                r((x,145,x+9,152),RUST[3])
                l((x+3,144,x+3,152),RUST[4])
                r((x+3,156,x+6,162),RUST[1])
        if variant==2:
            for j in range(0,214,16):
                d.polygon([(j,132),(j+15,132),(j+11,138),(j+5,138)],p[3],INK)
        for x in ([83,148] if variant==0 else [13]):
            for j in range(13):
                i=x+rng.randrange(0,46)
                k=rng.randrange(64,76)
                r((i,k,i+4,k+5),'#335141')
                l((i,k,i+3,k),'#709457',2)
                if j%4==0:l((i+1,k-1,i+3,k-1),RUST[4],2)
            r((x+3,76,x+47,81),RUST[1],INK)
            l((x+4,77,x+46,77),RUST[3])
    r((0,218,223,223),SLATE[1])
    l((0,218,223,218),SLATE[5],2)
    l((7,222,219,222),SLATE[2])
    save(im,['tailor','coats','silk','station'][variant])


def river():
    rng=Random(391)
    im,d=new(1152,224)
    for y,c in [(0,'#75a3b6'),(23,'#8eb7bf'),(40,'#aac7c4'),(64,'#bfd4c5'),(82,'#dedfbf'),(101,'#f4dfb1'),(120,'#f7cc99')]:
        d.rectangle((0,y,1151,223),c)
    d.ellipse((727,62,780,115),'#fff0be')
    for _ in range(78):
        x,y=rng.randrange(1152),rng.randrange(15,98)
        d.line((x,y,x+rng.randrange(8,70),y),rng.choice(['#d7dbbd','#eff0cf','#decfab']),rng.randint(1,2))
    for i,c in enumerate(['#94a4a6','#809799','#677d86']):
        pts=[(x,int(99+i*14+sin(x/83+2*i)*16+sin(x/31)*5+rng.randint(-2,2))) for x in range(0,1156,4)]
        d.polygon(pts+[(1151,223),(0,223)],c)
    save(im,'basin')
    im,d=new(1152,96)
    # A seasonal distinction, not a permanent boundary.
    for y in range(96):
        edge=round(662-y*.83+5*sin(y/7)+rng.randrange(-5,6))
        d.line((0,y,edge,y),'#458f92')
        d.line((edge,y,1151,y),'#ba8a60')
        for _ in range(102):
            x=rng.randrange(1152)
            colors=['#397485','#519a9a','#6ab6a2'] if x<edge else ['#b37b55','#cd9962','#d8ab71']
            if abs(x-754)<y*.6+rng.randint(13,37):colors+=['#e7be7e','#ffdc91','#fff1c5']
            d.line((x,y,x+rng.randrange(1,16),y),rng.choice(colors))
        d.line((edge-2,y,edge+7,y),'#b8c79d')
    for i in range(378):
        x,y=rng.randrange(1152),int(rng.random()**3*24)
        d.line((x,y,x+rng.randrange(3,32),y),'#496c7c' if x<630 else '#966e60')
    save(im,'confluence')
    # Double-deck through truss. Steel ribs and the opposite tie sit behind
    # the forward diagonal lattice. This is distant scenery, not a transit link.
    im,d=new(460,86)
    for x in [19,73,379,431]:
        d.rectangle((x,61,x+9,85),'#72565b',SLATE[0])
        d.rectangle((x+1,64,x+3,81),SLATE[3])
        d.rectangle((x-2,80,x+11,85),SLATE[1])
    for x in (2,450):
        d.rectangle((x,60,x+6,85),SLATE[1])
    d.rectangle((0,58,459,65),'#704453')
    d.line((0,58,459,58),'#e79360',2)
    d.line((0,64,459,64),'#b05c52')
    for i in range(0,456,6):
        d.line((i,60,i+2,63,i+5,60),'#b67461')
    for ox,oy,c in [(5,0,'#86515a'),(0,4,'#bf5a48')]:
        arc=[(x+ox,round(61+oy-59*(1-((x-228)/152)**2))) for x in range(76,381,8)]
        for (x,y),(a,b) in zip(arc,arc[1:]):
            d.line((x,y,a,b+6),c)
            if ox==0:d.line((x,y+5,x,57),'#86515a')
        for j in [0,6]:d.line([(x,y+j) for x,y in arc],c,2)
    save(im,'steel_arch')
    im,d=new(116,30)
    for x in range(10,102,22):
        p=PALETTE[x//22%4]
        d.rectangle((x,9,x+21,17),p[2],NAVY)
        d.line((x+1,10,x+20,10),p[4])
    d.polygon([(1,16),(113,16),(106,24),(8,24)],NAVY)
    d.line((5,21,108,21),RUST[2],2)
    d.rectangle((11,4,26,16),CREAM,NAVY)
    d.rectangle((9,4,27,6),RUST[1])
    d.rectangle((13,8,23,10),NAVY)
    for i in range(10):
        x=rng.randrange(110)
        d.line((x,24+i%4,x+rng.randint(2,16),24+i%4),'#eed9b1')
    save(im,'lighter')


def fittings():
    # Relief with two currents, shut market bays, the tailor's colour sample.
    im,d=new(128,112)
    r,l=d.rectangle,d.line
    for i,c in [(0,INK),(2,SLATE[3]),(5,SLATE[1]),(8,SLATE[0]),(11,INK)]:
        r((i,i,127-i,111-i),c)
    for i in range(3):
        for j in range(14,100):
            r((15+33*i,j,46+33*i,j),SLATE[1] if j%5 else NAVY)
            if j%5==1:l((15+33*i,j,46+33*i,j),SLATE[2])
        r((17+33*i,93,43+33*i,96),INK)
    for i in (18,107):
        r((i,21,i+3,94),SLATE[0],INK)
        for j in [23,90]:d.point((i+1,j),CREAM)
    r((13,12,114,29),JADE[0],SLATE[3])
    caption(d,(64,20),'货 仓')
    save(im,'depot')
    r((15,32,113,99),NAVY,INK,2)
    for i in range(16,108,16):
        r((i,36,i+11,91),SLATE[0])
    for i in range(2):
        l((22,36+i,101,36+i),SLATE[4])
    for x,y in ((18,79),(48,79),(80,79),(34,59),(69,59)):
        r((x,y,x+29,y+19),'#9b714c',INK)
        r((x+1,y+1,x+27,y+4),'#d2a26c')
        for i in [8,21]:l((x+i,y+1,x+i,y+18),RUST[0],2)
        r((x+11,y+6,x+18,y+10),SLATE[4])
    for i in range(6):
        l((16,40+i*2,109,40+i*2),SLATE[1])
    l((16,52,109,52),SLATE[3])
    save(im,'open_bay')
    im,d=new(18,126)
    d.rectangle((0,0,17,125),INK)
    for i in range(0,120,20):
        c=SLATE[5] if i%40 else RUST[2]
        d.rectangle((3,i+2,14,i+21),c)
        for j in range(4):
            d.line((3,i+5+j*5,9 if j==0 else 6,i+5+j*5),INK)
    save(im,'gauge')
    im,d=new(118,36)
    for x in [1,92]:
        d.ellipse((x,22,x+24,32),SLATE[0],INK)
        d.rectangle((x+6,10,x+18,25),INK)
        d.rectangle((x+7,12,x+10,24),SLATE[1])
        d.ellipse((x,3,x+24,14),SLATE[1],INK)
        d.ellipse((x+1,3,x+23,11),SLATE[2],INK)
        d.line((x+6,5,x+16,5),SLATE[4])
        for j in [14,18]:
            d.line((x+5,j,x+19,j),RUST[4],2)
    for k,col in enumerate([INK,SLATE[3],SLATE[4],INK]):
        d.line([(x,round(16+11*sin((x-19)*.039)+k)) for x in range(19,98)],col)
    save(im,'bollards')
    im,d=new(256,90)
    r,l=d.rectangle,d.line
    for i,c in enumerate([INK,SLATE[4],SLATE[3],SLATE[1],SLATE[0],INK,'#344350']):
        r((i,i,255-i,89-i),c)
    for i in range(12,244,16):
        r((i,10,i+3,12),SLATE[3])
        r((i,78,i+3,80),SLATE[3])
    for i,c in [(0,JADE[3]),(1,'#ebb474'),(2,JADE[4])]:
        for j in range(4):
            l([(x,round(47+(x/246-.5)*(i-1)*38+j*3+sin(x/14+i)*6)) for x in range(9,246)],c)
    d.polygon([(94,36),(156,36),(145,47),(109,47)],'#dcab6f')
    d.polygon([(123,17),(123,33),(106,33)],'#dcab6f')
    d.polygon([(126,17),(126,33),(144,33)],'#dcab6f')
    save(im,'relief')
    im,d=new(64,47)
    for x,y,p in [(16,2,RUST),(0,22,SLATE),(30,20,JADE)]:
        d.rectangle((x,y,x+29,y+21),p[2],INK)
        d.rectangle((x+1,y+1,x+26,y+5),p[4])
        d.rectangle((x+10,y,x+12,y+20),SLATE[4])
        d.rectangle((x+20,y,x+22,y+20),SLATE[4])
        d.rectangle((x+4,y+9,x+8,y+16),CREAM)
    save(im,'bales')
    im,d=new(52,63)
    d.polygon([(3,1),(49,1),(49,60),(26,51),(3,60)],JADE[2],INK)
    for k,col in enumerate([JADE[4],JADE[3],RUST[4],RUST[3]]):
        d.line([(x,int(27+3*k+5*sin(x*.13))) for x in range(5,48)],col,3)
    for x in [6,9,42,45]:
        d.line((x,3,x,54),CREAM)
    d.rectangle((0,0,51,3),RUST[5],INK)
    save(im,'sample')
    im,d=new(56,65)
    for x in [4,45]:d.line((27,1,x,61),RUST[0],5)
    d.rectangle((2,12,53,50),RUST[1],INK,2)
    d.rectangle((5,15,50,46),SLATE[5])
    for j in range(4):
        d.line([(x,round(26+j*3+3*sin(x/5))) for x in range(7,49)],JADE[2] if j<2 else RUST[2],2)
    save(im,'easel')
    im,d=new(64,84)
    for x in [4,57]:
        d.line((x,15,x,82),SLATE[0],3)
        d.line((x,15,x,82),SLATE[3])
    d.rectangle((0,1,63,27),JADE[0],INK)
    d.rectangle((2,3,61,25),JADE[1],JADE[5])
    caption(d,(32,14),'江 边')
    save(im,'river_sign')


def paint():
    PROPS.mkdir(exist_ok=True)
    tiles()
    river()
    fittings()
    for i in range(4):
        shop(i)


if __name__=='__main__':
    parser=argparse.ArgumentParser(description=__doc__)
    parser.add_argument('--replace',action='store_true',help="replace this draft's textures and atlas")
    if not parser.parse_args().replace and PROPS.exists():
        parser.error('Existing Chaotianmen art. Use --replace to rebuild deliberately.')
    paint()
