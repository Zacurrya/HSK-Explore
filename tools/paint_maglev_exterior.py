#!/usr/bin/env python3
"""Paint the Transrapid's six-second, fixed-profile night insert. Requires Pillow."""
from pathlib import Path
from PIL import Image, ImageDraw

ROOT = Path(__file__).resolve().parents[1]
W,H = 580,72


def body(index, cab=False):
    w,h=116,H
    hart=Image.new("RGBA",(w,h))
    silhouette=Image.new("1",(w,h)); mask=ImageDraw.Draw(silhouette)
    if cab:
        mask.polygon([(0,53),(1,51),(8,49),(14,44),(23,40),(30,34),(36,27),
              (44,18),(51,12),(55,11),(62,10),(107,10),(114,12),(115,15),
              (115,66),(111,69),(15,69),(13,67),(6,65),(1,61)],1)
    else:
        mask.rounded_rectangle((0,10,115,69),radius=4,fill=1)
    d=ImageDraw.Draw(hart)
    for y,tone in [
        (0,"#788fa1"),(10,"#8797a7"),(12,"#c4d2d2"),(14,"#dbe1d2"),
        (17,"#c8cfc5"),(20,"#c0c9c5"),(25,"#b8c6c4"),(29,"#a7b8bd"),
        (33,"#bac8c3"),(43,"#acc0c0"),(48,"#9cb0b4"),(51,"#55899d"),
        (54,"#398496"),(57,"#638792"),(61,"#596e84"),(64,"#424f67"),(67,"#303b58")]:
        d.rectangle((0,y,w-1,h-1),tone)
    if index%2:
        d.line((0,16,w,16), "#d9dad0")
    # Brushed aluminium carries the same cold moonlight as the existing city.
    d.line((0,49,w-1,49),"#d6c4a8")
    d.line((0,56,w-1,56),"#6f9fad")
    d.line((0,65,w-1,65),"#657184")
    for x in range(4,w-4,15):
        d.line((x,63,x+6,63),"#333e58")
        d.point((x+7,63),"#8a8b92")
    if cab:
        # Swept windshield clusters were hand shaded; no 3D projection.
        d.polygon([(31,35),(46,17),(53,12),(63,11),(61,27),(54,36),(37,40)],"#304765")
        d.polygon([(37,33),(47,20),(54,15),(60,14),(58,23),(52,29),(45,33)],"#55768b")
        d.line((36,35,49,29,54,23,57,15),"#7c96a1")
        d.line((41,38,54,34,60,27),"#293953")
        d.line((2,55,7,54,11,52),"#ffd88e",2)
        d.line((4,59,11,57),"#ca9d85")
        d.line((12,52,23,51,35,48,57,46,75,49),"#579baf",2)
        d.line((8,57,22,56,37,53,63,51,75,51),"#9eacaf")
    positions=[65,74,83,105] if cab else [5,16,27,38,49,60,71,96,106]
    for i,x in enumerate(positions):
        amber=(index+i)%4 in (0,1)
        d.rounded_rectangle((x,28,x+8,45),radius=2,fill="#4e6370",outline="#93a9ab")
        d.rounded_rectangle((x+1,29,x+7,44),radius=1,fill="#283d57")
        d.rectangle((x+2,31,x+6,41), "#827767" if amber else "#536f80")
        d.rectangle((x+2,34,x+6,37), "#a98e6f" if amber else "#758696")
        d.line((x+2,30,x+6,30), "#b7a2a0" if amber else "#a3b4b6")
        d.line((x+2,42,x+6,42),"#26384e")
        if i%4!=2:
            d.point((x+4,36),"#e1b988" if amber else "#a8a7a2")
            d.line((x+4,37,x+4,41),"#534e55")
    # A single flush sliding passenger door in each half of the design.
    x=93 if cab else 84
    d.rounded_rectangle((x,27,x+10,57),radius=2,fill="#64808a",outline="#718894")
    d.rounded_rectangle((x+1,28,x+9,56),radius=1,fill="#c0cac2")
    d.rectangle((x+2,31,x+8,44),"#51677c")
    d.rectangle((x+3,32,x+7,41),"#776d6d")
    d.line((x+3,33,x+7,33),"#b7a7a1")
    d.line((x+1,51,x+9,51),"#3c8b9b",2)
    d.point((x+8,48),"#5a786d")
    d.rectangle((x+2,22,x+8,24),"#516b7f")
    d.line((x+3,23,x+7,23),"#d2b591")
    if not cab:
        d.line((2,19,2,62),"#687d89")
        d.line((1,14,1,64),"#3d5267")
    d.line((w-1,15,w-1,65),"#3b5366")
    d.line((w-2,14,w-2,63),"#849ca4")
    hart.putalpha(silhouette.convert("L"))
    return hart


def paint():
    train=Image.new("RGBA",(W,H))
    for i in range(5):
        car=body(i,i in (0,4))
        if i==4:
            car=car.transpose(Image.Transpose.FLIP_LEFT_RIGHT)
        train.paste(car,(i*116,0))
    train.save(ROOT/"assets/art/cinematics/arrival/maglev_side_profile.png",optimize=True)


if __name__=="__main__":
    paint()
