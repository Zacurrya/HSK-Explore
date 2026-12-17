"""Native pixel fixtures for the Wuhan through-route. Run from the project root.

These are editable self-contained props, not level images. All navigable surfaces
and borders live in the 32 px gallery bank; actor sorting uses the saved foot.
"""
from math import sin, cos, pi
from random import Random
from draw_wuhan_galleries import (
    box, oval, line, poly, frame, leaves, pillar, blossom, start, save, scrollwork,
    INK, PLUM, RED, ROSE, GOLD, LEMON, PAPER, JADE, TEAL, AQUA, COFFEE,
    WOOD, TAN, MOSS, LEAF, LIME, METAL, GLASS, ICE,
)

rng = Random(1128)
SHADOW = (47, 31, 51, 88)
BLOSSOM = ("#77415a", "#b85c70", "#da7280", "#fd9b99", "#ffc3b4", "#ffe7cc")
GREEN = ("#204354", "#2e5a54", "#487153", "#7b9d51", "#b4bf62", "#dad178")


def canopy(x, y, radius, colors, height=.59):
    """Paint leaf masses in shadow, midtone and lit lips, then catch a few tips."""
    rx, ry = radius, int(radius*height)
    oval(x-rx, y-ry, 2*rx, 2*ry+4, colors[0])
    for _ in range(radius//2):
        t = rng.random()*2*pi
        xx, yy = x+int((rx-3)*cos(t)), y+int((ry-3)*sin(t))
        oval(xx-3, yy-3, 8, 8, colors[0])
    for level in range(1, 5):
        for _ in range(radius*3):
            a, b = rng.random()*2*pi, rng.random()**.5
            xx = x+int((rx-level-1)*b*cos(a))-level//2
            yy = y+int((ry-1-level)*b*sin(a))-level*2+2
            if level>1 and yy>y+ry-(level-1)*ry//2:
                continue
            if level==4:
                box(xx, yy, 3, 2, colors[4])
                box(xx+3, yy-1, 2, 2, colors[5])
            else:
                oval(xx-4, yy-3, 7, 6, colors[level])
                box(xx-2, yy-2, 7, 3, colors[level])


def trees():
    for colors, label in [(BLOSSOM, "cherry_seat"), (GREEN, "camphor_seat")]:
        start(128, 136)
        oval(14, 107, 106, 29, SHADOW)
        oval(16, 94, 96, 37, METAL, INK)
        for i in range(24, 110, 12):
            box(i, 114, 2, 10+int(5*sin(pi*(i-17)/96)), JADE)
        oval(16, 91, 96, 34, WOOD, INK)
        oval(16, 89, 96, 34, TAN, COFFEE)
        oval(19, 90, 90, 31, GOLD, PAPER)
        for i in range(0, 360, 15):
            t = i*pi/180
            line([(64, 105), (64+int(cos(t)*46), 105+int(sin(t)*16))], COFFEE)
        oval(28, 93, 72, 23, COFFEE, INK)
        leaves(29, 89, 70, 23)
        for path in [[(63, 105),(66, 82),(54, 59),(56, 40)],
                     [(65, 86),(81, 74),(85, 49)], [(63, 89),(46, 74),(37, 58)]]:
            line(path, INK, 10)
            line(path, COFFEE, 7)
            line([(x-2, y) for x,y in path], WOOD, 2)
        for x,y,r in [(88, 60, 30), (44, 52, 31), (67, 50, 24), (104, 51, 20),
                      (77, 32, 31), (26, 64, 21), (44, 39, 24), (56, 24, 21)]:
            canopy(x, y, r, colors)
        for _ in range(18):
            x = rng.randint(6, 119)
            y = rng.randint(96, 134)
            box(x,y,2,1,colors[4])
        save(label)


def flowers():
    start(64, 88)
    oval(9, 73, 50, 12, SHADOW)
    poly([(13, 54),(51, 54),(45, 79),(20, 79)], TEAL, INK)
    for x in [17,23,38,44]:
        line([(x,55),(x+(2 if x<32 else -2),72)], AQUA, 2)
    for y in [56, 73]: box(17, y, 30, 3, GOLD, COFFEE)
    box(10, 49, 44, 12, JADE, INK)
    box(10, 50, 44, 2, ICE)
    leaves(6,24,52,34,False)
    for i in range(30):
        x,y = rng.randint(8,55), rng.randint(16, 46)
        line([(32,53), (x,y)], MOSS, 2)
        poly([(32,53),(x,y),(x//2+14,y//2+20)],rng.choice((LEAF, LIME, MOSS)))
        if i%2:
            oval(x-3,y-6,8,10,RED,PLUM)
            blossom(x,y-3,rng.choice((LEMON, "#ff97a2", GOLD)))
    leaves(10,37,43,19)
    save("porcelain_azalea")
    start(160, 80)
    oval(1, 10, 158, 65, SHADOW)
    oval(2, 6, 156, 66, PLUM, INK)
    oval(2, 2, 156, 65, METAL, GOLD)
    oval(6, 4, 148, 61, TEAL, LEMON)
    oval(12, 7, 136, 55, JADE, GOLD)
    for i in range(24):
        t = i*pi/12
        point = lambda angle, radius: (80+int(cos(angle)*radius), 35+int(sin(angle)*radius*.4))
        poly([point(t-.105, 35),point(t,66),point(t+.105,35),point(t,21)],
             AQUA if i%2 else LEMON, GOLD)
    oval(51, 22, 58, 24, TEAL, GOLD)
    oval(57, 24, 46, 20, JADE, LEMON)
    save("courtyard_compass")


def canopy_lights():
    start(192, 48)
    for y in [0, 11]:
        wire = [(i,y+int(12*sin(i*pi/191))) for i in range(192)]
        line(wire, INK, 2)
        for x in range(10 if not y else 23, 190, 24):
            h = wire[x][1]
            box(x-1,h,3,6,JADE)
            if not y:
                oval(x-4,h+4,9,9,(252,202,94,100))
                oval(x-2,h+5,5,6,PAPER,GOLD)
            else:
                oval(x-7,h+4,15,14,RED,PLUM)
                oval(x-4,h+4,9,14,ROSE,RED)
                oval(x-2,h+6,5,11,GOLD)
                box(x-4,h+3,9,3,LEMON,COFFEE)
                box(x-4,h+16,9,3,GOLD,COFFEE)
                box(x-1,h+19,3,4,ROSE)
    save("festival_wire")


def skygarden():
    # Two different views through the walkway, with a lit rim on the near side.
    for i in range(2):
        start(128,144,JADE)
        for x in range(0,128,32):
            box(x+2, 0, 29, 64, "#c18066" if not i else "#c6ac88", PLUM)
            for y in (4,22,40):
                for dx in (5,17):
                    oval(x+dx,y,10,12,INK)
                    box(x+dx,y+6,10,8,INK)
                    box(x+dx+1,y+5,8,7,GLASS)
                    box(x+dx+1,y+5,2,6,LEMON)
                box(x, y+14, 32, 3, TAN, PLUM)
            for j in range(4):
                box(x+j*8,56,8,9,RED if (j+i)%2 else LEMON,COFFEE)
        for y in range(66,136,6):
            box(0,y,128,6,"#777282" if y%12 else "#716977")
            for x in range(y%12,128,16): box(x,y,1,6,"#645563")
        for y in (69,124):
            box(0,y,128,3,LEMON)
            for x in range(6+i*10,128,35):
                oval(x-8,y+4,18,8,INK)
                canopy(x,y-2,10,GREEN)
        for x,y,c in [(27,99,ROSE),(33,95,PAPER),(77,104,GLASS),(110,77,LEMON)]:
            x = 128-x if i else x
            oval(x,y+8,10,5,SHADOW)
            for dx in (1,4): box(x+dx,y+6,2,5,INK)
            box(x,y+3,7,6,c,INK)
            oval(x,y,7,5,COFFEE)
        if i:
            for k in range(7): box(56,75+k*6,16,3,ICE)
        else:
            for k in range(4):
                x = 52+k*6
                box(x,114,6,3,TAN,INK)
                oval(x-2,111,7,6,RED,INK)
        box(0,0,128,14,SHADOW)
        for x in (0,121):
            box(x,0,7,144,TEAL,INK)
            box(x+1,1,2,144,LEMON)
        for y in (1,129):
            box(0,y,128,9,JADE,INK)
            box(1,y+1,126,2,GOLD)
            box(1,y+3,126,1,LEMON)
        save("skywell_"+str(i))


def fountain():
    start(144, 128)
    oval(4,74,139,52,SHADOW)
    for y,c in [(66,METAL),(58,WOOD),(56,TAN),(53,LEMON),(50,PAPER)]:
        oval(5,y,134,54,c,COFFEE)
    oval(13,54,118,45,TEAL,JADE)
    oval(16,57,113,37,GLASS,ICE)
    for _ in range(70):
        t = rng.random()*pi*2
        r = rng.uniform(.4,1)
        box(70+int(52*r*cos(t)), 76+int(16*r*sin(t)), rng.randint(2,6),1,rng.choice((ICE,TEAL,AQUA)))
    oval(47,68,48,17,TEAL,ICE)
    pillar(64,34,44)
    oval(40,28,64,25,TAN,PLUM)
    oval(38,23,68,24,PAPER,COFFEE)
    oval(44,26,56,15,TEAL,GOLD)
    for d in (-1,1):
        for i in range(3):
            x = 72+d*(11+i*8)
            line([(x,38),(x+5*d,42),(x+9*d,61),(x+9*d,80-i*4)],AQUA,4)
            line([(x,37),(x+5*d,40),(x+8*d,57),(x+8*d,77-i*5)],ICE,2)
            line([(72,26),(72+7*d,9),(72+12*d,7),(72+18*d,14),(72+18*d,30)],ICE,1)
            oval(x+6*d-4,78-i*5,12,4,ICE)
    oval(62,17,20,19,JADE,GOLD)
    oval(65,18,12,10,AQUA)
    save("wharf_fountain")


def steamer(x,y):
    for row in range(3):
        h = y-6*row
        oval(x-9,h,18,6,WOOD,INK)
        box(x-9,h-5,18,8,TAN,COFFEE)
        for i in range(-7,8,4): box(x+i,h-4,1,4,GOLD)
        oval(x-9,h-7,18,6,GOLD,COFFEE)
    for dx in (-5,0,5):
        oval(x+dx-2,y-21,5,5,PAPER,LEMON)
        line([(x+dx-2,y-21),(x+dx,y-24),(x+dx+1,y-21)],PAPER)


def counters():
    for label, shade, color in (("bao",RED,ROSE), ("broth",TEAL,AQUA), ("sesame",PLUM,RED)):
        start(160,132)
        oval(0,109,160,23,SHADOW)
        frame(6,27,148,98,shade)
        for j in range(5):
            for col in range(13):
                x,y = col*12+2-(j%2)*6, 34+j*10
                box(x,y,11,9,rng.choice([COFFEE, PLUM, "#6f3541"]))
                box(x,y,11,1,WOOD)
        for x in [7,136]:
            pillar(x,32,93)
        for x in (30,112):
            frame(x,35,18,42)
            for y in (47,58,69): box(x+4,y,10,1,GOLD)
        for x in (55,72,89):
            box(x,36,15,16,PAPER,TAN)
            for y in (40,44,48):
                box(x+3,y,8,1,COFFEE)
        for i in range(10):
            x = 16*i
            box(x,16,16,9,shade,INK)
            box(x+2,17,11,2,color)
            oval(x,20,16,11,shade,PLUM)
            box(x+5,22,6,4,GOLD)
        for x in range(0,160,8):
            box(x,3,8,16,JADE,INK)
            box(x+1,4,2,14,TEAL)
            box(x+2,4,1,12,GLASS)
            oval(x,12,8,8,TEAL,INK)
        box(0,1,160,5,TEAL,INK)
        box(8,83,144,42,shade,INK)
        for x in range(11,148,14):
            frame(x,96,14,26,shade)
            line([(x+3,108),(x+7,102),(x+11,108),(x+7,115),(x+3,108)],TAN)
        frame(3,79,154,17,TAN)
        for x in (20,139):
            box(x,29,1,8,INK)
            oval(x-9,35,18,24,RED,PLUM)
            oval(x-4,36,8,22,GOLD)
            for y in (34,57):box(x-5,y,10,4,GOLD,COFFEE)
        for x in (36,65,94,123):
            if label=="bao" or (label=="broth" and x==36):
                steamer(x,86)
            elif label=="broth":
                oval(x-10,79,20,8,METAL,INK)
                box(x-10,67,20,15,GLASS,INK)
                oval(x-10,63,20,9,JADE,ICE)
                oval(x-7,65,14,5,ROSE,RED)
                line([(x-5,68),(x,69),(x+9,55)],ICE,2)
            else:
                oval(x-11,74,22,16,PAPER,INK)
                oval(x-12,72,24,10,GOLD,PLUM)
                for j in range(10):
                    dx = x+rng.randint(-8,6)
                    box(dx, rng.randint(74,78), 3,2,rng.choice([LEAF,LEMON,ROSE]))
                for j in (0,4): line([(x+j,77),(x+j+9,61)],TAN,2)
        save("wharf_"+label)
    # Steam is animated by SpriteFrames, not by redrawing the environment.
    start(4*80,28)
    for k in range(4):
        for j in range(4):
            h = (k+2*j)%4
            x = k*80+10+19*j
            for y in range(4,24):
                dx = round(sin((y+h*4)*.30)*2.8)
                box(x+dx,y-h,2,1,(255,245,220,105+y*4))
    save("simmer")


def street_shop():
    for i in (0,1):
        start(112,96)
        oval(0,72,112,20,SHADOW)
        for x in (14,89):
            box(x,36,6,45,TAN,INK)
            oval(x-7,67,20,24,COFFEE,INK)
            oval(x-4,70,14,18,JADE,TAN)
            for j in (2,5,8):box(x+j-3,71,1,16,GLASS)
        frame(8,44,96,32,TEAL if i else RED)
        scrollwork(13,60,89)
        box(5,42,102,13,WOOD,INK)
        for k in range(6):
            x = 14+14*k
            box(x,26,13,21,COFFEE,INK)
            if i:
                for j in (2,7):
                    box(x+j,29,4,15,TAN if k%2 else ICE)
                    box(x+j,31,4,2,JADE)
            else:
                for j in range(4):
                    oval(x+4*(j%2),34+5*(j//2),7,8,rng.choice((LEAF,GOLD,ROSE)),PLUM)
        for x in range(0,112,8):
            color = PAPER if x%16 else (TEAL if i else ROSE)
            box(x,2,8,15,color,COFFEE)
            oval(x,11,8,11,color,PLUM)
            box(x+1,5,5,2,"#ffdda9" if x%16 else (AQUA if i else GOLD))
        save("postcard_cart" if i else "fruit_cart")


def gallery():
    start(128,80)
    for x in (10,104):
        pillar(x,40,36)
    frame(0,20,128,34,TAN)
    box(3,25,122,24,WOOD,COFFEE)
    scrollwork(8,40,117,GOLD)
    for x in (12,48):
        poly([(x,15),(x+39,15),(x+43,37),(x+2,37)],PAPER,PLUM)
        for k in (7,14,21,28):
            line([(x+k,18),(x+k+2,31)],METAL,1)
        box(x+34,30,4,4,RED)
    oval(94,24,23,11,JADE,GOLD)
    oval(99,26,13,6,INK)
    for k in range(3):
        line([(102+k*3,23),(98+k*9,3)],GOLD,2)
        line([(102+k*3,25),(102+k*3,20)],INK,2)
    save("ink_desk")
    start(64,116)
    oval(3,99,57,14,SHADOW)
    frame(4,83,56,25,TEAL)
    scrollwork(9,92,44,GOLD)
    pillar(24,16,71)
    frame(14,66,36,12)
    frame(9,73,46,13)
    box(28,0,8,6,GOLD,PLUM)
    for j in (4,):
        frame(9,j+9,46,27,RED)
        for x in range(14,50,8): box(x,j+12,4,20,PAPER,LEMON)
        poly([(2,j+12),(8,j+14),(32,j),(56,j+14),(61,j+12),(54,j+22),(9,j+22)], TEAL,INK)
        line([(7,j+22),(54,j+22)],GOLD,2)
        for x in range(11,55,5):
            box(x,j+12,1,8,AQUA)
        box(11,j+22,41,6,WOOD,INK)
        frame(9,j+36,46,7)
        box(16,j+43,31,4,GOLD,PLUM)
    save("bronze_lamp")
    for j in range(2):
        start(64,128)
        frame(2,1,60,124,TEAL if not j else PLUM)
        frame(8,7,48,109,PAPER)
        for k in (0,5):
            box(0,k+114,64,4,TAN,PLUM)
        for x in (6,56):
            box(x,120,2,8,GOLD)
        oval(23,27,24,24,"#ee9f57")
        for m,color in enumerate((AQUA, TEAL, JADE)):
            path=[(13,107)]
            for x in range(13,52,3): path.append((x,64+m*13+int(9*sin(x*.19+m+j))))
            path.extend([(51,93),(51,107)])
            poly(path,color)
        if j:
            for n in range(6):
                line([(18,31+n*10),(18,36+n*10),(23,33+n*10),(20,31+n*10)],PLUM)
            box(27,88,6,7,RED)
        save("poet_scroll_"+str(j))


if __name__ == "__main__":
    for author in (trees, flowers, canopy_lights, skygarden, fountain, counters, street_shop, gallery):
        author()
