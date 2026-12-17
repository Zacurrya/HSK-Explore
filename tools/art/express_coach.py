"""Paint original 1x pixel fixture sheets. Every prop is assembled in a Godot scene."""
from pathlib import Path
from random import Random
from PIL import Image, ImageDraw

OUT = Path("assets/art/props/express_coach")
OUT.mkdir(exist_ok=True)
ink, steel, shadow = "#232d3b", "#819294", "#4c5862"
linen, porcelain, cream = "#c7bda7", "#eee9d3", "#ded4bd"
teal, nori, floor = "#607d82", "#344c51", "#a6a79c"

def canvas(size):
    im = Image.new("RGBA", size)
    return im, ImageDraw.Draw(im)
def tile(im, name):
    im.save(OUT/(name+".png"), optimize=True)
def rr(d, box, r, color, edge=None):
    d.rounded_rectangle(box, r, fill=color, outline=edge)
def line(d, pts, col, width=1):
    d.line(pts, fill=col, width=width)

def coach_shell(name, openings, carpet, gangways):
    im,d=canvas((640,360))
    rr(d,(17,20,623,329),14,ink)
    rr(d,(21,22,619,326),12,steel)
    rr(d,(26,26,614,320),10,linen)
    d.rectangle((31,111,608,315),fill=floor)
    # A shared half-width 32px vinyl module, with staggered joins.
    rng=Random(5077)
    for y in range(126,315,16):
        line(d,[(32,y),(606,y)],"#999d94" if y%32==30 else "#aeb0a3")
        for x in range(32+(y%32),607,32):
            line(d,[(x,y),(x,y+15)],"#9a9d94")
    for _ in range(1050):
        x,y = rng.randrange(32,607),rng.randrange(119,314)
        line(d,[(x,y),(x+rng.randrange(1,3),y)],rng.choice(["#aeb0a6","#9b9f95","#acaaa0"]))
    d.rectangle((25,210,615,258),fill=shadow)
    d.rectangle((25,214,615,255),fill=carpet)
    for y in (215,253): line(d,[(25,y),(615,y)],"#b0bdb3")
    for y in range(219,251):
        for x in range(34+y%4,606,7):
            d.point((x,y),fill="#8a9d96" if y%3==0 else "#76888a")
    for col,y in [(porcelain,29),("#aeaa99",32),("#e1daca",37),(porcelain,46),
                  (shadow,52),(cream,55),("#899390",110),(porcelain,113),
                  ("#a09d90",120),(shadow,124),("#b7bdb0",314),(ink,320)]:
        line(d,[(37,y),(603,y)],col,2)
    for a,b in [(53,220),(240,397),(421,586)]:
        rr(d,(a,31,b,35),2,porcelain,"#a6a294")
    for i,(a,b) in enumerate(openings):
        rr(d,(a-4,55,b+4,112),7,cream,"#b4ab99")
        rr(d,(a-1,58,b+1,109),6,ink)
        rr(d,(a+2,61,b-2,106),4,(0,0,0,0))
        line(d,[(a+7,106),(b-7,106)],"#93a5a2")
        # Glass reflections on a separate geometry-free plane.
        for x in range(a+18,b-2,44):
            d.polygon([(x,63),(x+4,63),(x-10,78),(x-13,78)],fill=(236,234,215,69))
        line(d,[(a+7,66),(b-7,66)],(235,226,205,85))
    if openings:
        line(d,[(41,115),(598,115)],porcelain)
        line(d,[(41,118),(598,118)],shadow,2)
    for side in gangways:
        start=17 if side=="left" else 579
        end=start+43
        # The corridor is genuinely open along the same 45px aisle across cars.
        d.rectangle((start,189,end,273),fill="#465561")
        d.rectangle((start,209,end,255),fill="#677781")
        d.rectangle((start,216,end,251),fill="#929f9c")
        for x in range(start+4,end,6):
            line(d,[(x,190),(x,210)],ink,2)
            line(d,[(x,254),(x,270)],ink,2)
            line(d,[(x,217),(x,251)],"#9eafa5")
        d.rectangle((start,252,end,255),fill=cream)
        d.rectangle((start,206,end,208),fill=cream)
        d.rectangle((start,194,end,200),fill=steel)
        d.rectangle((start,270,end,275),fill=ink)
        line(d,[(start+2,204),(end-3,204)],"#d7b375",2)
    tile(im,name)

coach_shell("shell",[(84,190),(207,320),(337,453),(478,586)],"#879792",["right"])
coach_shell("vest_shell",[],"#859892",["left","right"])
coach_shell("service_shell",[(336,455),(468,592)],"#859892",["left"])

# Moulded right-facing second-class Fuxing seat; contiguous 3+2 bays share one pitch.
# The seatback, seated body, and aisle-side arm are intentionally separate assets.
seat,d=canvas((49,55))
p=lambda pts,c:d.polygon(pts,fill=c)
p([(2,48),(13,45),(43,47),(46,51),(13,54)],"#89958e")
p([(14,30),(36,30),(39,32),(27,36),(25,45),(36,47),(35,50),(10,50),(9,46),(14,42)],ink)
p([(17,33),(26,33),(24,45),(17,47),(13,46)],"#607079")
p([(3,8),(7,3),(17,2),(23,5),(26,10),(27,26),(22,35),(15,40),(9,36),(5,30)],ink)
p([(5,9),(9,5),(17,4),(22,7),(24,13),(24,26),(20,34),(16,36),(11,34),(7,27)],"#40576b")
p([(17,7),(22,10),(23,16),(23,25),(20,29),(16,28),(15,12)],"#687f8d")
p([(6,10),(10,6),(19,6),(21,9),(21,14),(16,15),(10,15),(7,14)],porcelain)
line(d,[(8,15),(14,16),(20,14)],"#afb6ac")
p([(14,29),(29,25),(40,25),(45,28),(44,35),(37,39),(21,43),(14,39)],ink)
p([(18,30),(29,27),(40,27),(43,29),(41,33),(24,37),(17,35)],"#6f8895")
p([(21,38),(42,33),(41,36),(36,38),(22,41)],"#39586b")
line(d,[(25,37),(40,33)],"#a4adb0")
# Little tray latch faces backwards, confirming the common direction of travel.
line(d,[(8,20),(11,23),(11,27)],"#92a1a4")
tile(seat,"seat")
arm,d=canvas((49,55))
d.polygon([(10,33),(13,30),(39,27),(43,28),(43,31),(38,33),(36,40),(32,41),(32,34),(14,37),(10,36)],fill=ink)
line(d,[(13,31),(38,28),(41,29)],"#9dadad",2)
line(d,[(15,35),(37,32)],"#5b707a")
tile(arm,"armrest")

# Two 2D cupboard/door silhouettes flank the through passage, not toy furniture.
vest,d=canvas((552,176))
for x in (0,181,398):
    rr(d,(x,1,x+147,173),5,cream,shadow)
    line(d,[(x+5,5),(x+142,5)],porcelain,2)
    line(d,[(x+4,168),(x+142,168)],steel,4)
# Toilet actual recessed slider, indicator and door handle.
rr(d,(25,32,118,172),5,shadow,ink);rr(d,(29,36,114,169),4,"#b2b9ae",cream)
d.rectangle((37,41,104,166),fill="#c6c6b7"); line(d,[(101,43),(101,165)],steel)
rr(d,(92,103,99,126),2,shadow)
rr(d,(62,62,84,81),2,ink);d.rectangle((68,69,79,75),fill="#88ab96")
line(d,[(63,42),(82,42)],porcelain,2)
# Side exterior boarding door flush with the coach wall, behind the safety strip.
rr(d,(207,32,302,172),5,shadow,ink);rr(d,(211,36,298,169),4,cream,steel)
rr(d,(219,42,290,164),4,"#b9c1b6",shadow)
rr(d,(232,49,277,104),5,ink);rr(d,(234,51,275,102),4,"#597585")
d.polygon([(236,86),(269,58),(274,58),(274,64),(237,95)],fill="#8b9e9d")
line(d,[(218,130),(287,130)],steel)
d.rectangle((281,109,285,118),fill=shadow)
line(d,[(210,170),(300,170)],"#dfbe79",3)
# Luggage rack anchored to the bulkhead; two clearly separated shelf elevations.
rr(d,(405,18,537,163),4,shadow,ink)
d.rectangle((412,25,530,152),fill="#586a74")
for y in [31,95,151]:
    line(d,[(409,y),(534,y)],steel,4);line(d,[(410,y+1),(535,y+1)],cream)
for x in [410,531]: line(d,[(x,21),(x,160)],"#95a4a2",3)
def luggage(d,x,y,w,h,base,lit):
    rr(d,(x+w//3,y-5,x+2*w//3,y+2),2,ink)
    rr(d,(x,y,x+w,y+h),3,base,ink)
    for a in range(4,w-1,5): line(d,[(x+a,y+3),(x+a,y+h-4)],lit)
    line(d,[(x+4,y+h+1),(x+5,y+h+1)],ink);line(d,[(x+w-6,y+h+1),(x+w-4,y+h+1)],ink)
luggage(d,419,56,24,34,"#7b5159","#a06c6c")
luggage(d,465,59,41,32,"#667d80","#8fa3a1")
luggage(d,482,116,39,32,"#656d61","#839178")
tile(vest,"vestibule")
case,d=canvas((31,41));luggage(d,2,6,26,31,"#d79841","#edba5c");tile(case,"player_case")

# Counter with hot cabinet, card terminal and bottled drinks instead of a café-sized bar.
serv,d=canvas((282,173))
rr(d,(2,1,280,146),4,cream,shadow)
line(d,[(10,8),(270,8)],porcelain,2)
rr(d,(16,43,113,92),3,shadow,ink);rr(d,(22,49,107,86),3,"#6b827f")
for y in (53,72): line(d,[(24,y),(105,y)],"#a9bbb0")
for x in (32,43,62,74,86,97):
    rr(d,(x,57,x+6,70),2,"#617d7f",ink);line(d,[(x+1,55),(x+4,55)],porcelain)
    rr(d,(x-2,76,x+6,82),2,"#c8b388",shadow)
rr(d,(130,38,257,104),4,"#adb2a6",shadow)
line(d,[(134,41),(254,41)],porcelain,2);line(d,[(134,97),(254,97)],steel,3)
d.rectangle((134,44,253,65),fill="#344b52")
for x,y in [(143,77),(182,77),(225,77)]:
    rr(d,(x,y,x+22,y+13),2,steel,shadow)
    line(d,[(x+5,y+4),(x+18,y+4)],cream)
tile(serv,"service_back")
ctr,d=canvas((273,65))
rr(d,(0,14,272,64),4,"#9caaa3",shadow)
d.polygon([(1,19),(14,4),(256,4),(271,19),(263,23),(6,23)],fill=porcelain,outline=shadow)
d.rectangle((3,23,270,29),fill="#c4c8b6")
d.rectangle((8,35,261,58),fill="#919f96")
for x in range(21,259,41): line(d,[(x,29),(x,62)],"#818f87")
for x in (12,62,212):
    line(d,[(x,38),(x+19,38)],"#aeb8ab",2)
rr(d,(222,3,239,17),2,ink)
d.rectangle((225,5,236,11),fill="#6a9291")
d.point((231,14),fill="#e0cf9b")
tile(ctr,"service_counter")
table,d=canvas((61,63))
p=lambda pts,c:d.polygon(pts,fill=c)
p([(29,32),(38,31),(38,56),(53,58),(51,61),(20,61),(19,58),(29,53)],shadow)
p([(4,27),(15,7),(48,2),(57,16),(46,33),(10,39)],ink)
p([(7,26),(16,9),(47,4),(54,17),(44,31),(11,36)],cream)
line(d,[(13,35),(43,30),(53,18)],porcelain)
rr(d,(31,13,42,23),2,"#b6a783",shadow)
tile(table,"folding_table")

# True 32x32 modular deck tiles used by all three editor-authored rooms.
# Three subtle variants per material; two threshold rows keep aisle edges aligned.
atlas,d=canvas((96,128))
for variant in range(3):
    rng=Random(20+variant)
    x=variant*32
    for band in range(4):
        y=band*32
        d.rectangle((x,y,x+31,y+31),fill=floor)
        line(d,[(x,y),(x+31,y)],"#adb2a3")
        line(d,[(x,y),(x,y+31)],"#9ba195")
        mat=(0,32) if band==1 else ((25,32) if band==2 else ((0,8) if band==3 else None))
        if mat:
            d.rectangle((x,y+mat[0],x+31,y+mat[1]-1),fill="#859792")
            if band==2: line(d,[(x,y+mat[0]),(x+31,y+mat[0])],"#b5c0b6")
            if band==3: line(d,[(x,y+mat[1]-1),(x+31,y+mat[1]-1)],"#b5c0b6")
        for _ in range(39):
            xx,yy = rng.randrange(1,30),rng.randrange(1,31)
            onmat=mat and mat[0]<=yy<mat[1]
            d.point((x+xx,y+yy),fill=rng.choice(("#94a69c","#748990") if onmat else ("#aeb0a3","#969d95","#aaada1")))
tile(atlas,"deck_tiles")

# The washroom is a working door with an authored inset toilet and sink.
toilet,d=canvas((75,124))
d.rectangle((0,0,74,123),fill="#aeb8ad")
d.rectangle((0,57,74,123),fill="#8d9b97")
for y in (70,88,105):
    line(d,[(0,y),(74,y)],"#9fab9f")
for x in (18,45,69):
    line(d,[(x,66),(x,123)],"#81938f")
rr(d,(42,33,65,46),3,porcelain,shadow)
d.ellipse((45,35,62,42),fill="#8fa9a4",outline=ink)
line(d,[(54,34),(54,29),(56,29)],shadow,2)
line(d,[(69,39),(69,66)],cream,2)
rr(d,(5,62,30,88),6,porcelain,shadow)
rr(d,(7,75,31,102),8,cream,shadow)
d.ellipse((9,76,29,91),fill="#819894",outline=ink)
d.ellipse((14,78,26,86),fill="#a9bbb3")
rr(d,(8,57,28,73),2,porcelain,shadow)
tile(toilet,"toilet_inset")
leaf,d=canvas((75,126))
rr(d,(0,0,74,125),3,"#c6c6b7",shadow)
line(d,[(6,5),(6,120)],porcelain)
line(d,[(69,5),(69,120)],steel)
rr(d,(58,63,65,83),2,shadow)
rr(d,(24,22,48,40),2,ink)
d.rectangle((30,28,42,34),fill="#88ab96")
tile(leaf,"toilet_leaf")
