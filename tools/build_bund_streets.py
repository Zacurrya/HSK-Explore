"""Build the Bund's original 16 × 7 road atlas. Pillow, no external artwork.
Run with a NEW directory, then review before copying files into assets/.
"""
from pathlib import Path
from random import Random
import json
import sys

from PIL import Image, ImageDraw

N = 32
COLS, ROWS = 16, 7
rng = Random(1628)
atlas = Image.new('RGBA', (N*COLS, N*ROWS))
index = {}
ink = '#26384b'
white, yellow = '#edead9', '#efc259'


def cell(x, y, name, fill=None):
    key = x + COLS*y
    assert key not in index
    index[key] = name
    return Image.new('RGBA', (N,N), fill)


def lay(im, i):
    atlas.paste(im, (i%COLS*N,i//COLS*N))


def grain(d, colors, density):
    for _ in range(density):
        x, y = rng.randrange(N), rng.randrange(N)
        d.line((x,y,x+rng.randrange(3),y), rng.choice(colors))


def stone(d, scheme, phase):
    # Both rows wrap: the upper joins are offset from the lower.
    base, joint, sheen, variants = scheme
    d.rectangle((0,0,31,31),base)
    for band in range(2):
        y = band * 16
        x = (band*16 + phase) % N
        d.line((0,y+15,31,y+15),joint)
        d.line((0,y,31,y),sheen)
        d.line((x,y,x,y+15),joint)
        d.line((x+1,y+1,x+1,y+14),sheen)
    grain(d,variants,68)


def paving():
    granite = ('#cfbca5','#ad9b91','#e8d4b6',['#d7c3aa','#cbb6a4','#d2bfa8','#c4af9d'])
    limestone = ('#dbcdb7','#b6a9a0','#f3e1c7',['#e5d5bf','#d4c5b0','#d8c6b6'])
    blue = ('#a8a4a2','#878693','#c6c2b7',['#b2adaa','#b8b2aa','#a39e9e'])
    brick = ('#bf8f77','#986e65','#d9a289',['#c5957c','#b78871','#c2927e'])
    for i in range(16):
        im=cell(i,0,['quay','pale','stone','clay'][i//4]+str(i%4))
        d = ImageDraw.Draw(im)
        stone(d,[granite,limestone,blue,brick][i//4],0)
        lay(im,i)
    for i in range(16):
        names = ['post_shadow','bar_shadow','tactile_x','tactile_y','tactile_pad',
                 'north_curb','south_curb','ramp_top','ramp_bottom','curb_left',
                 'curb_right','turn_nw','turn_ne','turn_sw','turn_se','junction']
        im = cell(i,1,names[i])
        d = ImageDraw.Draw(im)
        stone(d,granite if i < 2 else limestone,0)
        if i<2:
            # The ornamental railing repeats at a 64-pixel interval.
            shade = Image.new('RGBA',im.size)
            sd = ImageDraw.Draw(shade)
            sd.rectangle((0,0,31,5),'#392e4640')
            sd.line((0,12,31,12),'#392e4638',2)
            for x in range(-8,42,8):
                sd.line((x,0,x-6,12),'#392e4638',2)
            if i==1:
                sd.polygon([(25,0),(33,0),(25,18),(18,18)],'#3e304d66')
            im=Image.alpha_composite(im,shade)
        if i in (2,3,4,11,12,13,14,15):
            for a in range(4):
                for b in range(4):
                    if i<4:
                        xy = (a*8,8+b*4,a*8+6,9+b*4)
                        if i==3:
                            xy=(xy[1],xy[0],xy[3],xy[2])
                    else:
                        if i in [11,12,13,14]:
                            if (i in [11,13] and a>2) or (i in [12,14] and a<1): continue
                            if (i in [11,12] and b>2) or (i in [13,14] and b<1): continue
                        xy = (a*8+2,b*8+2,a*8+5,b*8+5)
                    d.rectangle(xy,'#ad7643')
                    d.rectangle((xy[0],xy[1],xy[2],xy[3]-1),'#ffd777')
        if i in (5,6,7,8):
            top = 24 if i in (5,7) else 0
            for k, color in enumerate(['#fff2d3','#e5d7ba','#dfceaf','#c3b399','#948783','#938683','#7f7677','#595766']):
                d.line((0,top+k,31,top+k),color if i<7 else '#baaa9b')
            d.line((0,top,0,top+7),'#887f80')
        if i in (9,10):
            x=0 if i==9 else 26
            d.rectangle((x,0,x+5,31),'#887f80')
            d.rectangle((x+2,0,x+4,30),'#e6d8bc')
        lay(im,16+i)


def road():
    for i,name in enumerate(['asphalt0','asphalt1','asphalt2','asphalt3','dash','double_yellow',
                             'edge_n','edge_s','stop_e','stop_w','arrow_e','arrow_w',
                             'crosswalk','drain','manhole','yellow_box']):
        im=cell(i,2,name,'#515361')
        d=ImageDraw.Draw(im)
        grain(d,['#5b5d69','#585967','#464959','#545764'],92)
        if i==4: d.rectangle((0,0,27,2),white)
        if i==5:
            for y in (0,5): d.rectangle((0,y,31,y+1),yellow)
        if i==6: d.rectangle((0,5,31,7),white)
        if i==7: d.rectangle((0,24,31,26),white)
        if i==8: d.rectangle((16,0,20,31),white)
        if i==9: d.rectangle((11,0,15,31),white)
        if i in (10,11):
            d.polygon([(1,13),(18,13),(15,7),(31,16),(15,25),(18,19),(1,19)],white)
            if i==11: im=im.transpose(Image.Transpose.FLIP_LEFT_RIGHT)
        if i==12:
            for y in (0,16):
                d.rectangle((0,y+1,31,y+9),white)
                for _ in range(5):
                    x,dy=rng.randrange(32),rng.randrange(1,10)
                    d.point((x,y+dy),'#d4cfc3')
        if i==13:
            d.rectangle((0,5,31,7),white)
            d.rectangle((4,10,28,25),'#353947',outline='#807970')
            for x in range(6,28,4): d.line((x,12,x,22),'#666575',2)
        if i==14:
            d.ellipse((4,5,26,25),'#323849',outline='#797777')
            d.ellipse((7,8,23,22),'#464757',outline='#676572')
            for y in (12,16,20): d.line((10,y,20,y),'#323849',2)
        if i==15:
            d.line((0,0,31,31),yellow,2)
            d.line((31,0,0,31),yellow,2)
        lay(im,32+i)


def cycle():
    for i,name in enumerate(['track_n','track_s','cycle_w','cycle_e','pass_n','pass_s',
                            'bike_n','bike_s','median','left_tip','right_tip','guard',
                            'break','right_bollard','left_bollard','refuge']):
        im=cell(i,3,name,'#38867b' if i<8 else '#9a978e')
        d=ImageDraw.Draw(im)
        if i<8:
            grain(d,['#488f7e','#448c7c','#317b73','#2e7e72'],85)
            if i%2==0:
                d.rectangle((0,2,31,3),'#cbdfb8')
                d.rectangle((0,31,17,31),'#deedc8')
            else: d.rectangle((0,28,31,29),'#cbdfb8')
            if i in (2,3):
                d.polygon([(2,15),(19,15),(16,10),(30,16),(16,22),(19,17),(2,17)],white)
                if i==2: im=im.transpose(Image.Transpose.FLIP_LEFT_RIGHT)
            if i in (4,5):
                for k in (0,16): d.rectangle((0,5+k,31,10+k),'#c4ded0')
            if i in (6,7):
                for x in [8,24]: d.ellipse((x-5,16,x+5,24),outline=white,width=2)
                d.line([(8,20),(12,12),(20,12),(15,20),(8,20),(15,20),(11,9)],white,2)
                d.line([(24,20),(19,9),(23,9)],white,2)
                d.line((9,9,14,9),white,2)
                if i==6: im=im.transpose(Image.Transpose.FLIP_LEFT_RIGHT)
        else:
            d.rectangle((0,0,31,31),'#7b7073')
            d.rectangle((0,1,30,26),'#cfc5b1')
            d.rectangle((0,2,30,3),'#fbebd1')
            d.rectangle((0,25,30,28),'#ab9c95')
            if i in [8,9,10]:
                l=6 if i==9 else -1
                r=26 if i==10 else 32
                d.rectangle((l,5,r,23),'#4c4840')
                for _ in range(54):
                    x,y=rng.randint(l+2,r-2),rng.randint(5,18)
                    d.ellipse((x-3,y,x+3,y+4),rng.choice(['#254a42','#36734a','#608c45','#47834d']))
                    d.line((x-1,y,x+1,y),'#8caa56')
                for _ in range(8):
                    x,y=rng.randint(l+2,r-2),rng.randint(6,18)
                    d.rectangle((x-1,y-1,x+1,y+1),rng.choice(['#d84740','#df6860','#ffe0a0']))
            if i==11:
                for y in (9,13,17):d.line((0,y,31,y),ink,2)
                d.rectangle((12,5,17,22),ink)
                d.rectangle((13,6,15,19),'#bc954d')
            if i in [12,13,14,15]:
                d.rectangle((0,0,31,31),'#b9b3a5')
                for x in (1,9,17,25):
                    d.rectangle((x,3,x+4,29),'#d0c7af')
                for x in ([24] if i==13 else ([8] if i==14 else [])):
                    d.rectangle((x-3,2,x+3,26),ink)
                    d.rectangle((x-3,5,x+3,9),yellow)
                    d.rectangle((x-3,14,x+3,18),yellow)
        lay(im,48+i)


def overlays():
    # Layer these over any terrain; the deck and the pole shadow are separate.
    for i in range(16):
        im=cell(i,4,['rail','rail_end','light_green','light_red','bollard','stone_seat',
                    'stair','utility','corner_nw','corner_ne','corner_sw','corner_se',
                    'hedge_top','hedge_mid','hedge_bottom','stand'][i])
        d=ImageDraw.Draw(im)
        if i in (0,1):
            for x in range(0,32,8):
                d.rectangle((x,16,x+1,29),ink)
                d.line((x,16,x,26),'#927452')
            for y in (16,27,30):
                d.rectangle((0,y,31,y+2),ink)
                d.line((0,y,31,y),'#d0b27a' if y!=30 else '#867769')
            if not i:
                d.rectangle((0,12,6,31),ink)
                d.rectangle((1,13,5,15),yellow)
                d.rectangle((2,18,3,28),'#728082')
                d.ellipse((1,8,5,12),'#efbf65',outline='#795046')
        elif i in [2,3]:
            d.rectangle((12,0,18,31),ink)
            d.rectangle((6,1,25,24),ink)
            d.rectangle((7,2,24,22),'#182332',outline='#707780')
            color='#54f69d' if i==2 else '#ff7f57'
            d.ellipse((14,4,17,7),color)
            d.line([(11,13),(15,9),(20,13)],color,2)
            d.line([(15,9),(15,14),(11,19)],color,2)
            d.line([(15,14),(20,19)],color,2)
        elif i in (4,5):
            x=11 if i==4 else 0
            d.rectangle((x,6,31-x,31),ink)
            d.rectangle((x+1,6,30-x,10),'#d2c4ac')
            d.rectangle((x+1,11,30-x,15),yellow)
            d.rectangle((x+1,16,30-x,26),'#666977')
        elif i in (6,7):
            for y in range(0,32,8):
                d.rectangle((0,y,31,y+6),'#b2a897')
                d.line((0,y,31,y),'#f5e8ce')
                d.line((0,y+7,31,y+7),ink)
        elif i in (8,9,10,11):
            d.arc((-28,-28,28,28),0,90,'#71685e',width=6)
            d.arc((-26,-26,26,26),0,90,'#f3e5cb',width=4)
            if i in (9,11): im=im.transpose(Image.Transpose.FLIP_LEFT_RIGHT)
            if i in (10,11): im=im.transpose(Image.Transpose.FLIP_TOP_BOTTOM)
        else:
            x0,x1 = 3,28
            y0,y1 = 3 if i in (12,15) else -2,28 if i in (14,15) else 33
            d.rectangle((x0,y0,x1,y1),ink)
            d.rectangle((x0+1,y0+1,x1-2,y1-1),'#ac9d8c')
            d.rectangle((x0+4,y0+3,x1-4,y1-3),'#346044')
            for _ in range(26):
                x,y=rng.randint(8,23),rng.randint(y0+3,y1-5)
                d.rectangle((x-2,y,x+2,y+3),rng.choice(['#31805d','#6e9653','#7da95e']))
        lay(im,64+i)
    # Flush overlays: a complete set of border directions with ends and corners.
    for bits in range(16):
        im=cell(bits,5,'inlay_NESW_'+str(bits))
        d=ImageDraw.Draw(im)
        if not bits:
            d.polygon([(16,4),(28,16),(16,28),(4,16)],fill='#857c74',outline='#fbe5c4')
            d.polygon([(16,9),(23,16),(16,23),(9,16)],fill='#e0c5a3')
        for i in range(4):
            if bits & (1<<i):
                for offset,c in enumerate(['#857b77','#c89a70','#eddab6','#998675']):
                    d.line((0,offset,31,offset),c)
            im=im.transpose(Image.Transpose.ROTATE_90)
            d=ImageDraw.Draw(im)
        lay(im,80+bits)



def details():
    # Contact shadows and heritage street plaques are also paintable cells.
    for i, key in enumerate(['tyres_left','tyres_centre','tyres_right','foot',
            'eave_left','eave_centre','eave_right','side',
            'leaves_0','leaves_1','leaves_2','leaves_3',
            'plaque_w','plaque_c','plaque_e','cap']):
        im=cell(i,6,key)
        d=ImageDraw.Draw(im)
        if i<4:
            l=1 if i in (0,3) else -60
            r=31 if i in (2,3) else 90
            d.ellipse((l,7,r,23),'#27213650')
            d.ellipse((l+4,10,r-4,19),'#241e3260')
        elif i<7:
            l=14 if i==4 else -20
            r=24 if i==6 else 52
            d.polygon([(l,0),(r,0),(r-15,18),(l-15,18)],fill='#3d304441')
            d.polygon([(l,0),(r,0),(r-6,7),(l-6,7)],fill='#2b263448')
        elif i==7:
            d.polygon([(31,0),(31,31),(12,31),(12,0)],fill='#3d304441')
            d.rectangle((25,0,31,31),'#2b263448')
        elif i<12:
            for _ in range(65):
                x,y=rng.randint(-4,32),rng.randint(4,25)
                if (i==8 and x<abs(y-14)//2) or (i==11 and x>22-abs(y-14)//2):continue
                d.ellipse((x,y,x+12,y+5),rng.choice(['#3f324843','#3f324832','#473e5838']))
        elif i<15:
            l=1 if i==12 else -6
            r=30 if i==14 else 36
            d.rounded_rectangle((l,2,r,28),3,fill='#332e36')
            d.rounded_rectangle((l+1,3,r-1,26),2,fill='#27464b',outline='#ecbc60')
            if i!=13:
                x=6 if i==12 else 25
                d.ellipse((x-1,13,x+1,15),'#ecbc60')
        else:
            d.ellipse((4,4,28,28),fill='#393c46',outline='#f0d1aa')
            d.ellipse((7,7,25,25),fill='#444854',outline='#181d28')
        lay(im,96+i)


def main(out):
    out.mkdir(parents=True,exist_ok=True)
    if (out/'bund_streets.png').exists():
        raise FileExistsError('Use a fresh output directory.')
    paving()
    road()
    cycle()
    overlays()
    details()
    assert len(index)==COLS*ROWS
    for key in index:
        x,y=key%COLS*N,key//COLS*N
        alpha=atlas.getchannel('A').crop((x,y,x+N,y+N)).getextrema()
        assert alpha[1]>0 and (key >= 64 or alpha[0]==255), (key,index[key],alpha)
    atlas.save(out/'bund_streets.png')
    key={'tile_size':N,'spacing':0,'margin':0,'columns':COLS,'rows':ROWS,
         'cells':{name:[k%COLS,k//COLS] for k,name in index.items()}}
    (out/'bund_streets_index.json').write_text(json.dumps(key,indent=2)+'\n')
    cells=''.join('%s:%s/0 = 0\n'%(i%COLS,i//COLS) for i in index)
    (out/'bund_streets.tres').write_text('''[gd_resource type="TileSet" format=3]

[ext_resource type="Texture2D" path="res://assets/art/tilesets/bund_streets.png" id="1"]

[sub_resource type="TileSetAtlasSource" id="BundAtlas"]
texture = ExtResource("1")
texture_region_size = Vector2i(32, 32)
'''+cells+'''
[resource]
tile_size = Vector2i(32, 32)
sources/0 = SubResource("BundAtlas")
''')


if __name__ == '__main__':
    main(Path(sys.argv[1]))
