"""Hand-authored pixel motifs for the two Panmen evening locations.

Run through build_suzhou_afterglow.py. Same Wumen timber, tile and window brushes,
with cooler masonry and a separate zero-margin 32 px construction atlas.
"""
import json
from math import cos, sin, pi
from random import Random
from PIL import Image, ImageDraw

from wumen_art import ART, INK, SHADE, WOOD, SLATE, chips, lantern, roof, timber, windows

STONE = ["#58405d", "#805867", "#94646a", "#ad7772", "#c48974", "#df9c78"]
METAL = ["#28243e", "#45435a", "#627385", "#8da3a1", "#e2d0af"]
TEAL = ["#192635", "#21414c", "#316666", "#529c80", "#aff1c8"]
PAPER = "#ffd886"
R = Random(510)
pick, rr = R.choice, R.randrange


def brickwork(d, shade, height=16):
    d.rectangle((0,0,31,31), shade[0])
    for y in range(0,32,height):
        for x in range(-16 if y//height%2 else 0,32,32):
            i = rr(1,4)
            d.rectangle((x+1,y+1,x+31,y+height-1),shade[i])
            d.line((x+1,y+1,x+31,y+1),shade[i+1])
            chips(d,x+1,y+2,30,height-3,shade[i-1:i+2],7)


def atlas():
    pic = Image.new("RGBA",(256,192))
    def tile(cell):
        p = Image.new("RGBA",(32,32))
        d = ImageDraw.Draw(p)
        if cell<8:
            brickwork(d,STONE if cell<4 else METAL)
        elif cell<16:
            d.rectangle((0,0,31,31), "#352e50")
            for i in range(26):
                x,y=rr(32),rr(32)
                ink=pick(["#3f3758","#48405f","#593f65","#302b47"])
                if cell>=12 and i<8:
                    ink=pick(["#a75a64","#ffc575","#df805d"])
                d.line((x,y,min(31,x+rr(1,13)),y),ink)
        elif cell<20:
            for y in range(0,32,8):
                for i,c in enumerate([1,1,4,4,3,5,2,0]):
                    d.line((0,y+i,31,y+i),STONE[c])
                d.line(((y+3)%31,y+2,(y+3)%31,y+5),STONE[2])
                if cell in (16,19):
                    x=0 if cell==16 else 24
                    d.rectangle((x,y,x+7,y+7),STONE[1],INK)
                    d.rectangle((x+1,y+1,x+6,y+4),STONE[4])
        elif cell<24:
            brickwork(d,SLATE,8)
            d.line((0,1,31,1),STONE[4],3)
            d.line((0,4,31,4),INK,2)
            if cell in (20,22,23):
                d.rectangle((0,0,7,31),STONE[0],INK)
                d.line((1,1,1,30),STONE[4])
            if cell in (21,22):
                d.rectangle((25,0,31,31),STONE[0],INK)
                d.line((26,1,26,30),STONE[3])
        elif cell<28:
            brickwork(d,SLATE,8)
            chips(d,3,7,26,22,SLATE[1:4],13)
        elif cell<32:
            d.rectangle((0,14,31,19),STONE[0],INK)
            d.line((0,15,31,15),STONE[4])
            d.rectangle((0,27,31,31),STONE[1],INK)
            d.line((0,28,31,28),STONE[3])
            for x in [10,20]:
                d.rectangle((x,19,x+2,26),STONE[1],INK)
            for x in ([0,24] if cell==31 else [0] if cell==28 else [24] if cell==30 else []):
                d.rectangle((x,10,x+7,31),STONE[0],INK)
                d.rectangle((x,8,x+7,14),STONE[3],INK)
                d.line((x+1,9,x+6,9),PAPER)
                d.line((x+2,16,x+2,30),STONE[4])
        elif cell<36:
            d.rectangle((0,0,31,31),"#d69880")
            chips(d,0,0,32,32,["#e9ad87","#bf8278","#cd8b77"],26)
            if cell==33:
                timber(d,0,0,8,32,1)
            if cell==34:
                timber(d,24,0,8,32,1)
            if cell==35:
                for y in (18,25):
                    d.rectangle((0,y,31,y+6),STONE[1],STONE[0])
        elif cell<40:
            for y in range(0,32,8):
                for x in range(0,32,4):
                    d.rectangle((x,y,x+3,y+7),SLATE[pick([1,2])],SLATE[0])
                    d.line((x+1,y+1,x+1,y+5),SLATE[3])
            if cell in (36,38,39):
                d.rectangle((0,27,31,31),SLATE[1])
                d.line((0,29,31,29),SLATE[4])
                d.line((0,31,31,31),INK)
            if cell in (38,39):
                x=0 if cell==38 else 28
                d.rectangle((x,0,x+3,31),SLATE[2],INK)
                d.line((x+1,1,x+1,30),SLATE[4])
        elif cell<44:
            d.rectangle((0,0,31,31),TEAL[0])
            for y in range(0,32,4):
                d.rectangle((0,y,31,y+2),TEAL[1])
                d.line((0,y,31,y),TEAL[2])
            if cell in (40,42):
                x=0 if cell==40 else 27
                d.rectangle((x,0,x+4,31),TEAL[1],INK)
                d.line((x+2,1,x+2,30),TEAL[3])
            elif cell==43:
                d.rectangle((0,26,31,31),TEAL[2],INK)
        else:
            brickwork(d,["#504054","#655468","#706278","#846f7c","#a08689"],8)
            if cell>=46:
                d.rectangle((0,0,31,31),METAL[1])
                for y in range(0,32,8):
                    d.rectangle((0,y+1,31,y+5),METAL[2])
                    for x in range(2,32,4):
                        d.rectangle((x,y+1,x+1,y+5),METAL[0])
                if cell==47:
                    d.rectangle((0,0,31,8),METAL[1],INK)
        return p
    for i in range(48):
        p=tile(i)
        assert p.getbbox() and (p.getchannel("A").getextrema()==(255,255))==(not 28<=i<=31)
        pic.paste(p,(32*(i%8),32*(i//8)))
    pic.save(ART/"tilesets/suzhou_afterglow.png")
    index={"tile_size":32,"margin":0,"separation":0,"columns":8,
           "rows":["0–3: quay paving, 4–7: workshop stone","0–3: water, 4–7: light on water",
                   "0–3: stairs L/M/M/R, 4–7: revetment L/R/both/run",
                   "0–3: brickwork, 4–7: transparent railing L/M/R/both",
                   "0–3: plaster run/L/R/sockle, 4–7: eave/roof/eave L/R",
                   "0–3: teal shutter L/M/R/foot, 4–5: yard brick, 6–7: drains"]}
    (ART/"tilesets/suzhou_afterglow_index.json").write_text(json.dumps(index,indent=2,ensure_ascii=False)+"\n")


def sky(d, dawn):
    levels = (["#596193","#80769c","#b28699","#de9292","#fcad84","#ffcf8d","#ffe2a3"]
              if dawn else ["#242341","#332a51","#453457","#654062","#9d526a","#cc676a","#ea886d"])
    for y in range(160):
        i=min(6,y//22)
        d.line((0,y,639,y),levels[i])
        for _ in range(4):
            x=rr(640)
            d.line((x,y,x+rr(3,51),y),levels[min(6,max(0,(y+rr(-12,12))//22))])
    for i in range(135):
        x,y=rr(640),rr(115)
        if not dawn:
            d.point((x,y),pick(["#ecac92","#837096","#9e7c8d"]))
        if i%3==0:
            d.line((x,y,x+rr(12,50),y),levels[min(6,1+y//22)])


def counter(d):
    # Kiosk with hinged shutters, enamel kettle, telephone and lit sash windows.
    d.rectangle((13,34,242,140),"#e3ac80",INK,2)
    d.rectangle((15,36,240,56),"#995769")
    d.rectangle((15,125,240,139),STONE[0],INK)
    for x in [24,66,182,225]:
        timber(d,x,32,8,104)
    for x in [40,193]:
        windows(d,x,67,24,37,True)
    d.rectangle((74,51,181,132),WOOD[1],INK)
    d.rectangle((80,57,175,99),INK)
    d.rectangle((83,61,173,98),"#925449")
    d.rectangle((103,67,154,92),"#ffe998",WOOD[2])
    windows(d,108,69,41,20,True)
    for x in (78,158):
        timber(d,x,53,20,49,1)
        for i in range(6):
            d.line((x+4,60+6*i,x+15,60+6*i),WOOD[0])
    for x in range(77,176,10):
        timber(d,x,103,10,29,1)
    d.rectangle((69,99,187,106),WOOD[3],INK)
    d.line((70,100,186,100),WOOD[5])
    d.rectangle((100,93,114,98),TEAL[1],INK)
    d.arc((98,85,117,96),178,365,INK,4)
    d.line((99,90,114,88),TEAL[3])
    d.ellipse((138,88,149,97),METAL[3],INK)
    d.arc((139,83,149,93),180,360,METAL[0],2)
    d.polygon([(137,91),(132,90),(137,96)],PAPER)
    d.rectangle((80,133,177,142),STONE[1],INK)
    d.line((81,134,176,134),STONE[5],3)
    roof(d,2,2,252,42)
    for x in (27,228):
        lantern(d,x,43)


def wheel(d,x,y,r):
    d.ellipse((x-r,y-r,x+r,y+r),None,INK,4)
    d.ellipse((x-r+1,y-r+1,x+r-1,y+r-1),None,METAL[2],1)
    for i in range(8):
        a=i*pi/4
        d.line((x,y,x+round((r-5)*cos(a)),y+round((r-5)*sin(a))),METAL[2])
    d.ellipse((x-3,y-3,x+3,y+3),METAL[4],INK)


def arch(d):
    d.rectangle((17,34,205,134),STONE[4],INK,2)
    d.rectangle((19,40,203,54),STONE[1])
    d.rectangle((19,120,203,132),STONE[1])
    for x in [26,57,158,188]:
        timber(d,x,46,8,86,1)
    for x in (37,167):
        windows(d,x,73,18,33,False)
    d.rectangle((65,45,158,133),INK)
    for i in range(5):
        b=69+6*i
        c=154-6*i
        d.rectangle((b,53+i*6,c,132-3*i),WOOD[1],WOOD[2])
        d.rectangle((b+3,56+i*6,c-3,132-3*i),INK)
        d.line((b+3,56+i*6,b+3,132-3*i),STONE[2])
    # A lit sliver of the jade shutter makes the gate read as a real passage.
    d.rectangle((97,85,127,118),TEAL[0])
    d.rectangle((98,86,126,93),PAPER,INK)
    for x in range(101,126,7):
        d.line((x,86,x,93),WOOD[1],2)
    for y in range(96,112,4):
        d.rectangle((99,y,125,y+3),TEAL[1])
        d.line((100,y,124,y),TEAL[3])
    d.polygon([(97,112),(126,112),(159,134),(64,134)],STONE[2])
    for i in range(4):
        y=117+7*i
        d.rectangle((93-13*i,y,131+13*i,y+6),STONE[1],INK)
        d.line((94-13*i,y+1,130+13*i,y+1),STONE[5],2)
    roof(d,0,0,224,43)
    for x in [69,154]:
        lantern(d,x,48)
    wheel(d,111,53,12)


def workshop(d):
    d.rectangle((13,35,431,186),"#e9bd90",INK,3)
    d.rectangle((16,43,427,58),"#ab726a")
    for x in [18,77,148,222,294,365,420]:
        timber(d,x,43,7,63)
    for x in range(34,404,64):
        windows(d,x,58,42,25,x<215)
    for x in (32,179,310):
        d.rectangle((x,89,x+50,93),WOOD[2],INK)
        chips(d,x,83,45,5,TEAL[1:4],36)
    d.rectangle((20,108,426,184),INK)
    for x in [26,162,300]:
        d.rectangle((x,124,x+115,180),METAL[1])
        d.rectangle((x+2,128,x+113,162),METAL[2])
        for i in range(5):
            d.line((x+2,130+5*i,x+113,130+5*i),METAL[1])
        d.rectangle((x+6,117,x+109,122),TEAL[2],INK)
        d.line((x+16,122,x+101,122),PAPER,2)
        d.rectangle((x+6,167,x+109,179),METAL[0])
        for i in range(3):
            d.line((x+10,168+4*i,x+105,168+4*i),METAL[2])
        d.rectangle((x+4,160,x+110,166),WOOD[3],INK)
        d.line((x+4,161,x+109,161),PAPER)
    for x in range(36,126,15):
        y=rr(129,139)
        d.line((x,y,x,y+15),INK,4)
        d.line((x,y,x,y+11),METAL[4],2)
        d.arc((x-4,y-6,x+4,y+1),-30,210,INK,3)
        d.rectangle((x-1,y+10,x+1,y+17),pick([WOOD[4],TEAL[2]]))
    for x in [181,216,251,322,359,394]:
        wheel(d,x,141,13)
    for x in [15,146,283,418]:
        timber(d,x,111,10,76,1)
        d.rectangle((x-2,174,x+12,186),METAL[1],INK)
    roof(d,0,0,447,42)
    d.rectangle((8,97,439,119),TEAL[2],INK,2)
    for x in range(11,430,9):
        d.rectangle((x,99,x+5,115),TEAL[1])
        d.line((x,99,x,115),TEAL[3])
    d.rectangle((169,96,279,118),INK,PAPER)
    wheel(d,207,107,9)
    d.polygon([(226,98),(218,107),(223,107),(219,116),(233,104),(227,104),(233,98)],PAPER)
    wheel(d,244,107,9)
    for x in (20,423):
        lantern(d,x,119)


def kit():
    sheet=Image.new("RGBA",(1280,768))
    rects={}
    def add(name,x,y,w,h,paint,*args):
        part=Image.new("RGBA",(w,h))
        paint(ImageDraw.Draw(part),*args)
        assert sheet.crop((x,y,x+w,y+h)).getbbox() is None
        sheet.paste(part,(x,y))
        rects[name]=(x,y,w,h)
    add("Evening",0,0,640,160,sky,False)
    add("Daybreak",640,0,640,160,sky,True)
    add("QuayOffice",0,160,256,144,counter)
    add("WorkshopGate",256,160,224,144,arch)
    add("RepairBay",480,160,448,192,workshop)
    def stack(d):
        for i in range(4):
            x=rr(5,10)
            y=35-8*i
            d.rectangle((x,y,x+34,y+7),METAL[1],INK)
            for k in range(x+2,x+31,5):
                d.line((k,y+1,k+2,y+6),INK,2)
            d.ellipse((x,y-5,x+34,y+3),METAL[2],INK)
            d.ellipse((x+4,y-4,x+29,y+1),INK)
        wheel(d,44,33,14)
    add("Tyres",0,320,64,48,stack)
    def tools(d):
        d.rectangle((2,23,51,54),WOOD[2],INK,2)
        for y in range(26,51,7):
            d.rectangle((5,y,48,y+5),WOOD[3],INK)
            d.line((18,y+1,33,y+1),METAL[4])
        for x in [7,44]:
            d.ellipse((x,54,x+4,58),INK)
        d.ellipse((10,6,36,27),TEAL[3],INK,2)
        d.ellipse((16,7,29,11),TEAL[4])
        d.rectangle((23,15,39,22),METAL[3],INK)
        d.rectangle((17,23,35,27),METAL[0])
    add("Helmet",64,320,64,64,tools)
    def bench(d):
        # Seat below waist level at player scale, dark lacquered timber.
        for x in (8,96):
            d.rectangle((x,1,x+5,39),WOOD[1],INK)
            d.line((x+1,5,x+1,37),WOOD[3])
        for y in (3,11,24):
            d.rectangle((3,y,108,y+7),WOOD[2],INK)
            d.line((4,y+1,107,y+1),WOOD[4])
            for x in (10,99):
                d.point((x,y+4),METAL[4])
        d.polygon([(8,18),(103,18),(109,24),(3,24)],WOOD[3],INK)
        for x in (2,100):
            d.rectangle((x,15,x+8,39),METAL[1],INK)
            d.line((x,16,x+7,16),METAL[3])
            d.line((x+2,17,x+2,38),METAL[2])
    add("Settle",936,196,112,40,bench)
    for key,x in (("Light",160),("Shade",320)):
        def pool(d):
            for i in range(6):
                a=i*10
                d.ellipse((a,2*i,143-a,47-2*i),("#ffbc50" if x==160 else "#211932")+f"{22+11*i:02x}")
        add(key,x,320,144,48,pool)
    sheet=sheet.crop((0,0,1280,384))
    sheet.save(ART/"props/panmen/afterglow.png")
    return rects
