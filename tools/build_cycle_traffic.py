#!/usr/bin/env python3
"""Build the four original cycle-lane character cels. Pillow required."""
import argparse
import sys
from pathlib import Path

from PIL import Image, ImageDraw
sys.dont_write_bytecode = True
from build_player_avatar_atlases import (
    EAST, SKIN, coiffure, face, features, hands, jacket, mount,
)

OUT = Path(__file__).resolve().parents[1] / "assets/art/vehicles/cycle_traffic.png"
# coat, skin, hair style, hair shade, trim, vehicle, cargo, helmet
LOOKS = [
    (7, 2, 5, 0, "f6dfa6", "c19642", "e2b742", "e7b444"),
    (3, 1, 1, 1, "d5cbb4", "57817f", None, "d1c5ab"),
    (5, 3, 8, 0, "b3d8de", "436b89", "5287a7", "6f9fbc"),
    (6, 4, 6, 0, "e7c3a8", "af675b", None, "a64b4b"),
]
SIZE = (96,80)
GROUND = 76

def rider(index):
    top, skin, hair, hue, trim, enamel, cargo, helmet = LOOKS[index]
    im = Image.new("RGBA", SIZE)
    d = ImageDraw.Draw(im)
    def line(c, points, w=1): d.line(points, "#"+c, w)
    def poly(c, points): d.polygon(points, "#"+c)
    def rect(c, box): d.rectangle(box, "#"+c)
    def ellipse(c, box): d.ellipse(box, "#"+c)
    ink = "242733"
    ellipse("33363b55", (13,74,83,77))
    for x in (24,73):
        ellipse(ink,(x-8,60,x+8,75))
        ellipse("3e484b",(x-6,61,x+6,74))
        ellipse("a3aeb3",(x-4,63,x+4,72))
        ellipse("57636e",(x-2,65,x+2,69))
        line("c2beb3",[(x-2,66),(x+2,66)])
    poly(ink,[(18,54),(40,53),(48,57),(56,65),(64,64),(63,55),(61,46),
              (64,38),(73,39),(77,48),(74,59),(70,66),(66,69),(35,70),(27,67),(20,64)])
    poly(enamel,[(19,56),(38,55),(48,59),(55,66),(65,65),(64,57),(63,47),(65,40),
                 (72,41),(75,48),(72,59),(68,65),(65,68),(35,69),(28,66),(22,62)])
    line(trim,[(22,56),(38,56),(48,61),(52,65)])
    line(trim,[(68,42),(72,44),(73,47),(71,50)])
    line("303640",[(38,64),(47,65),(59,66),(66,65)],2)
    rect("dc685a",(18,56,21,59))
    rect("e6dcae",(74,45,77,49))
    line(ink,[(68,41),(65,31),(59,31)],2)
    line("85979d",[(70,38),(68,30),(64,27)],1)
    poly(ink,[(62,27),(62,23),(68,23),(68,26),(65,28)])
    rect("95a8ac",(63,24,66,25))
    poly(ink,[(31,49),(48,48),(52,51),(49,53),(34,53),(30,52)])
    line("5d656d",[(33,50),(47,49),(50,50)])

    # Reuse the adult face and mounted leg rig; draw the arm reaching the grip.
    body = Image.new("RGBA", (64,96))
    for part in [mount(EAST,0,index), face(EAST,0,skin), hands(EAST,0,skin),
                 jacket(EAST,0,top), features(EAST,0,0,1),
                 coiffure(EAST,0,hair,hue)]:
        body.alpha_composite(part)
    body = body.resize((48,72), Image.Resampling.NEAREST)
    im.alpha_composite(body,(21,-1))
    # Helmet and arm are overlaid in mounted pose only.
    poly(ink,[(34,13),(34,8),(38,4),(46,3),(52,6),(55,10),(55,15),
              (58,16),(57,18),(51,18),(46,16),(41,17),(40,21),(36,21),(36,17)])
    poly(helmet,[(35,13),(35,8),(39,5),(46,4),(51,7),(54,11),(54,15),
                 (55,17),(51,17),(46,15),(40,16),(39,20),(36,20),(36,17)])
    line(trim,[(37,9),(40,6),(47,6),(51,8)])
    line(ink,[(41,14),(41,20),(44,24)])
    line(ink,[(41,30),(48,33),(54,36),(62,32)],5)
    line(enamel,[(41,30),(48,34),(54,36),(59,33)],4)
    line(trim,[(42,29),(47,32),(53,34)],1)
    rect(SKIN[skin][2],(60,31,63,33))
    if cargo:
        poly(ink,[(10,35),(15,32),(31,32),(34,35),(34,55),(31,57),(10,55)])
        poly(cargo,[(11,36),(16,33),(30,33),(33,36),(33,53),(30,56),(11,54)])
        poly(trim,[(11,36),(16,34),(31,34),(32,36),(29,38),(12,38)])
        line(enamel,[(13,41),(29,43),(31,41)])
        line(ink,[(29,38),(29,54)])
        rect(trim,(15,45,24,48))
        rect(enamel,(17,46,22,47))
    else:
        line(ink,[(15,51),(28,51),(34,50)],2)
        line(trim,[(17,50),(29,50)])
    return im


if __name__ == "__main__":
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("--write", action="store_true")
    if parser.parse_args().write:
        atlas = Image.new("RGBA",(SIZE[0]*4,SIZE[1]))
        for i in range(4):
            atlas.paste(rider(i),(i*SIZE[0],0))
        atlas.save(OUT,optimize=True)
    else:
        parser.print_help()
