"""Original 1× pixel sprites for the east-bank recreation: scull, park bench, path and waterfowl."""
from pathlib import Path
from PIL import Image,ImageDraw
import random
im=Image.new('RGBA',(224,176)); d=ImageDraw.Draw(im); rand=random.Random(2455)
outline='#374b4b';wood='#865844';amber='#bf8c62';gold='#d6ad75'
def poly(p,c,o=None):d.polygon(p,fill=c,outline=o)
def line(p,c,w=1):d.line(p,fill=c,width=w)
# Boat's ripple/reflection, open cabin and woven canopy. Keep the oar visibly separate.
for j in range(13):
    y=64+j; half=int(57*(1-j/20)); x=76+rand.randint(-4,4)
    line([(x-half,y),(x+half,y)],['#597f81','#5c8587','#668c8c'][j%3])
poly([(8,48),(20,51),(51,53),(118,54),(143,43),(139,55),(130,62),(101,67),(46,67),(25,62),(14,56)],wood,outline)
poly([(13,49),(33,53),(67,54),(114,54),(140,47),(135,53),(114,59),(41,59),(24,55)],'#c69869',outline)
poly([(26,53),(50,55),(112,54),(129,50),(117,55),(48,57)],'#5e453e')
line([(26,59),(44,63),(99,64),(128,59)],'#c6895b',2)
line([(33,63),(56,66),(97,66),(113,63)],'#5b4841')
for x in (40,63,85,108):poly([(x,51),(x+10,51),(x+9,54),(x,54)],amber,outline)
for x in (39,68,99):
    d.rectangle((x,24,x+3,52),fill=wood,outline=outline);line([(x+1,25),(x+1,48)],gold)
poly([(28,29),(40,16),(49,13),(91,15),(102,18),(112,29),(111,33),(30,33)],'#876b51',outline)
poly([(30,27),(41,17),(51,15),(91,17),(101,20),(108,27),(72,25)],'#c5a375')
for x in range(43,96,7):line([(x,17),(x-3,19),(x-9,27)],'#9d7957')
line([(30,29),(69,27),(110,29)],'#d2ae79',2);line([(30,32),(68,30),(111,32)],'#594c41',2)
line([(112,45),(139,56),(155,62)],'#654e3d',3);line([(113,44),(151,60)],gold);poly([(146,57),(154,59),(158,63),(154,64),(146,60)],amber,outline)
# Low public park seating, warm timber slats and sober metal brackets.
for x in (11,77):
    d.rectangle((x,102,x+4,117),fill=outline);d.rectangle((x,115,x+8,118),fill='#5a6459')
    line([(x+2,86),(x+2,108)],'#677267',3)
for y in (84,89,94):
    d.rectangle((6,y,88,y+3),fill='#865b43',outline=outline);line([(7,y+1),(87,y+1)],'#b9946e')
poly([(6,99),(87,99),(92,105),(2,105)],amber,outline);line([(5,103),(89,103)],'#735640')
line([(4,106),(91,106)],outline,2)
# Short run of public stairs dipping out of the park (far corner is level with the path).
for j in range(4):
    y=133+j*8;poly([(16-j*2,y),(95+j*2,y),(97+j*2,y+7),(14-j*2,y+7)],'#b1b09b',outline)
    line([(16-j*2,y+1),(95+j*2,y+1)],'#d3ceaf')
    x=41+(j%2)*24;line([(x,y+2),(x-1,y+5)],'#909588')
for x in (12,99):
    poly([(x-4,131),(x-2,126),(x+3,126),(x+5,131),(x+5,144),(x-4,144)],'#a5aa98',outline)
    line([(x-3,132),(x+3,132)],'#d5cdb0')
# One wild duck and its broken highlight/wake.
for a in (0,22):
    for y,x1,x2 in [(14,0,17),(15,4,11),(11,1,8),(9,36,43)]:line([(160+x1,a+y),(160+x2,a+y)],'#93adaa')
poly([(174,9),(180,10),(184,7),(188,6),(191,9),(190,12),(185,14),(179,14)],'#765d48',outline)
d.rectangle((186,4,189,8),fill='#435b54');d.point((190,6),fill=gold);d.point((187,5),fill='#293d3e')
line([(178,10),(182,11),(185,10)],'#b6a181')
target=Path(__file__).resolve().parents[1]/'assets/art/props/hangzhou/hubin_lakeside.png';im.save(target)
