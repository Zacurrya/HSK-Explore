"""Paint original 1:1 fixtures for the CR second-class Jiangnan express cutaway.
Run from the project root with Pillow; the car stays assembled in the Godot editor.
"""
from pathlib import Path
from PIL import Image, ImageDraw
import random

OUT = Path("assets/art/props/express_coach")
OUT.mkdir(exist_ok=True)
ink, shade, steel = "#263443", "#495a67", "#8c9c9c"
wall, cream, light, shadow = "#c8c1ac", "#e5ddc8", "#faf1da", "#a59f90"
def canvas(size):
    im = Image.new("RGBA", size)
    return im, ImageDraw.Draw(im)
def rr(d, box, r, color, edge=None):
    d.rounded_rectangle(box, r, fill=color, outline=edge)
def line(d, points, color, width=1):
    d.line(points, fill=color, width=width)
def save(im,name):
    im.save(OUT/(name+".png"), optimize=True)

# A connected capsule, with sidewall windows cut *through* to the moving strip.
shell,d=canvas((640,360))
rr(d,(18,18,622,332),15,"#141e2b"); rr(d,(21,20,619,326),13,steel,ink)
rr(d,(25,23,615,320),11,wall,shade)
d.rectangle((29,108,611,317),fill="#9e9e92")
for y,col in [(119,"#b1ada0"),(145,"#a19f94"),(191,"#a4a397"),(212,"#b4b0a0"),(259,"#96988f"),(315,shade)]:
    d.rectangle((31,y,609,y+1),fill=col)
# Linoleum; low-contrast seams stay off the aisle.
rng=random.Random(2303)
for _ in range(1700):
    x,y=rng.randrange(32,605),rng.randrange(133,316)
    if 213<y<262: continue
    line(d,[(x,y),(x+rng.choice([0,1,1,2]),y)],rng.choice(["#96998e","#ada99b","#a6a598"]))
for x in range(40,610,46):
    line(d,[(x,130),(x,207)],"#949589"); line(d,[(x,266),(x,315)],"#919489")
d.rectangle((32,212,477,260),fill="#79898b")
d.rectangle((32,215,477,257),fill="#909d9b")
for y in (216,255): line(d,[(32,y),(477,y)],"#bbc2b6")
for x in range(39,475,5):
    for y in range(222,254,5):
        d.point((x+y%3,y),fill=("#a0aba4" if (x+y)%4 else "#808f90"))
# Warm moulded roof fascia, indirect lamps and luggage shelf with a retaining lip.
for y, col in [(28,light),(30,"#aca99d"),(36,"#d8d4c0"),(46,light),(49,shadow),(52,"#d6cdb7"),(55,shade),(112,steel),(115,light),(123,shadow),(128,shade)]:
    line(d,[(39,y),(478,y)],col,2)
for x1,x2 in [(45,155),(194,304),(348,458)]:
    rr(d,(x1,30,x2,34),2,light,"#a59e90")
for x1,x2 in [(46,178),(188,326),(336,471)]:
    rr(d,(x1-3,59,x2+3,110),7,cream,shadow)
    rr(d,(x1-1,60,x2+1,109),6,ink)
    rr(d,(x1+2,63,x2-2,105),4,(0,0,0,0))
    line(d,[(x1+6,106),(x2-6,106)],"#657d81")
# Fuxing-style status pips integrated into the shelf, not floating signs.
for x in (76,140,204,268,332,396):
    d.rectangle((x,51,x+10,55),fill=ink)
    for k in range(3): d.point((x+2+k*3,53),fill=("#92ba9c" if k!=1 else "#d4a35a"))
# Base of cutaway; no disconnected wall floats underneath.
for y,col in [(312,"#78888a"),(314,light),(316,"#b1b7a9"),(320,shade),(322,ink)]:
    line(d,[(36,y),(606,y)],col,2)
save(shell,"shell")

# End vestibule: passage from the aisle to the recessed external sliding leaf.
vest,d=canvas((133,295))
rr(d,(2,1,129,288),6,"#aaa99c",shade)
d.rectangle((3,166,128,284),fill="#a3a69c")
for y in range(172,282,5):
    line(d,[(6,y),(126,y)],"#9a9e95")
d.rectangle((3,181,127,226),fill="#abb0a4")
for yy in (182,224): line(d,[(4,yy),(126,yy)],"#c0c4b6")
# Sliding-door frame integrated into structural wall. Camera faces its interior.
# A 74px sliding leaf next to a roughly 53px standing traveller, rather
# than a floor-to-ceiling door several people tall. Header contains the route diagram.
rr(d,(15,13,118,69),3,cream,shadow)
line(d,[(26,45),(49,45),(60,38),(104,38)],"#668381",2)
for xx,yy in ((27,45),(48,45),(63,38),(103,38)):
    d.ellipse((xx-2,yy-2,xx+2,yy+2),fill=light,outline=shade)
for x in (26,39,52,65):
    line(d,[(x,25),(x+7,25)],"#8e9890",2)
line(d,[(28,55),(82,55)],shadow)
rr(d,(22,79,98,172),5,shade,ink); rr(d,(25,82,95,169),4,steel)
rr(d,(29,87,91,166),3,cream,ink)
rr(d,(33,90,87,164),3,"#b9c2b8","#879590")
rr(d,(40,96,80,131),4,shade,ink); rr(d,(43,99,77,128),3,"#71858c")
d.polygon([(44,120),(73,100),(77,100),(77,103),(46,124)],fill="#9da7a4")
rr(d,(75,139,83,142),1,shade)
for y in (153,156): line(d,[(43,y),(74,y)],"#929c94")
for y,c in [(166,ink),(169,steel),(173,cream),(176,shade),(180,"#d8b568")]:
    line(d,[(19,y),(101,y)],c,2)
# Door-status panel and mounted vertical rail.
rr(d,(107,92,121,120),3,cream,shadow); rr(d,(110,97,118,105),2,ink); d.ellipse((112,99,116,103),fill="#81ac91")
line(d,[(115,128),(115,157)],shade,3); line(d,[(114,129),(114,155)],light)
# Cutaway bulkhead at end of seating bay -- opening aligns with actual aisle.
for y1,y2 in [(4,177),(229,288)]:
    d.rectangle((0,y1,7,y2),fill=shade); d.rectangle((2,y1,5,y2-1),fill=cream)
rr(d,(15,238,108,284),3,shade,ink)
for y in (246,279): line(d,[(18,y),(104,y)],steel,2)
def bag(d,x,y,w,h,body,hi):
    rr(d,(x+w//3,y-4,x+2*w//3,y+2),2,ink)
    rr(d,(x,y,x+w,y+h),3,body,ink)
    for k in range(5,w-2,5): line(d,[(x+k,y+3),(x+k,y+h-3)],hi)
    d.point((x+4,y+h+1),ink);d.point((x+w-3,y+h+1),ink)
bag(d,22,252,25,22,"#a76f4b","#c99267")
bag(d,52,256,32,18,"#778d88","#95aaa0")
save(vest,"vestibule")

# Side-on, east-facing seats with visible cushion, arms, cast feet, pale cloth,
# blue woven fabric and lowered tray; rows are not a repeated wall of headrests.
seat,d=canvas((47,46))
p=lambda pts,c:d.polygon(pts,fill=c)
p([(3,41),(31,38),(44,39),(41,43),(9,45)],"#858d87")
# Cantilevered rail frame and shared foot instead of four spindly office-chair legs.
p([(10,31),(34,26),(37,28),(14,35)],shade)
p([(15,32),(22,30),(22,38),(15,41)],"#515f66")
p([(11,40),(32,36),(35,38),(14,43),(10,42)],"#59646b")
# Deep upholstered bucket with a thick forward bolster and a seam along the cushion.
p([(6,22),(27,17),(40,20),(42,24),(41,29),(20,35),(8,32)],ink)
p([(9,23),(27,19),(39,21),(39,24),(19,30),(10,28)],"#648397")
p([(11,24),(27,20),(36,21),(19,27)],"#7894a1")
p([(19,30),(39,24),(39,28),(20,33)],"#375a71")
line(d,[(21,30),(37,26)],"#829ba5")
# Broad leaning backrest: biscuit-shaped head roll, a fabric side bolster and antimacassar.
p([(0,6),(3,2),(12,1),(18,3),(21,8),(22,19),(20,27),(15,32),(8,31),(4,25)],ink)
p([(2,7),(5,4),(13,3),(17,5),(19,10),(19,20),(15,27),(10,28),(6,23)],"#36586b")
p([(6,10),(14,8),(16,13),(16,20),(12,25),(8,23)],"#486d82")
p([(4,6),(8,4),(14,4),(17,7),(15,12),(7,14),(5,12)],"#e5dfcb")
line(d,[(7,14),(14,12)],"#abb3ac");line(d,[(9,18),(13,17)],"#698794")
# Near folding armrest; supported rather than hovering above the cushion.
p([(9,27),(25,23),(29,24),(29,27),(12,32),(8,30)],ink)
line(d,[(10,27),(26,24)],steel); line(d,[(26,28),(26,31)],shade,2)
save(seat,"seat")
# Bent slacks and shoes for seated passengers. Upper bodies reference the game's
# existing cast directly in the scene; no floating full-length standing sprite.
legs,d=canvas((36,22))
d.polygon([(1,2),(12,2),(22,4),(25,8),(25,16),(28,17),(28,20),(20,20),(17,11),(5,10)],fill=ink)
d.polygon([(3,3),(13,4),(20,6),(22,10),(22,16),(19,15),(17,10),(6,8)],fill="#555d66")
d.polygon([(3,7),(12,8),(17,12),(17,18),(20,19),(20,21),(12,21),(10,13),(3,12)],fill=ink)
line(d,[(4,8),(10,10),(13,14),(14,17)],"#717881");line(d,[(20,19),(26,18)],"#53565a")
save(legs,"seated_legs")
