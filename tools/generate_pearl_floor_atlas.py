"""Build the original, repeatable 32 px marble/carpet/glass/wall modules for the Pearl Tower.
Run only on demand; the committed PNG is the actual Godot resource.
"""
from pathlib import Path
from PIL import Image, ImageDraw
import random

ROOT = Path(__file__).resolve().parents[1]
image = Image.new("RGBA", (256, 64))

def tile(col, row, base, seam, accent, style):
    rng = random.Random(791 + col * 13 + row)
    t = Image.new("RGBA", (32, 32), base)
    d = ImageDraw.Draw(t)
    if style == "marble":
        d.line((0, 31, 31, 31), fill=seam)
        d.line((31, 0, 31, 31), fill=seam)
        d.line((0, 0, 30, 0), fill=accent)
        for _ in range(16):
            x, y = rng.randrange(2, 28), rng.randrange(2, 28)
            d.line((x,y,x+rng.randrange(1,4),y+1), fill=accent)
    elif style == "carpet":
        for y in range(2, 31, 4):
            for x in range(2, 31, 4):
                d.point((x+(y//4)%2,y),fill=accent)
    elif style == "glass":
        d.rectangle((1,1,30,30), outline=accent)
        d.line((4,25,13,16),fill=accent)
        d.line((19,12,26,5),fill=accent)
        d.line((0,31,31,31),fill=seam,width=2)
        d.line((31,0,31,31),fill=seam,width=2)
    elif style == "wall":
        d.line((31,0,31,31),fill=seam)
        d.line((0,0,30,0),fill=accent)
        d.line((0,31,30,31),fill=seam)
    image.alpha_composite(t, (col*32,row*32))

for x,base in enumerate(["#c2aea0","#c5b0a0","#c1ad9d","#c8b4a4"]):
    tile(x,0,base,"#9d8b81","#cfc0af","marble")
for x,base in enumerate(["#9ca9b2","#9eabb4","#a4adb5","#97a5af"],4):
    tile(x,0,base,"#778894","#b4bec3","marble")
tile(0,1,"#9b455e","#783b52","#b45f70","carpet")
tile(1,1,"#b28e65","#7d715f","#c1a67d","marble")
tile(2,1,"#cad0d0","#84959e","#e0e4e1","wall")
tile(3,1,"#a98c78","#776758","#d4bba4","wall")
tile(4,1,"#617b8a","#324c61","#99aeb4","wall")
tile(5,1,"#436c83","#304f62","#739cab","glass")
tile(6,1,"#c9b8a7","#7a6e64","#e0d0ba","wall")
tile(7,1,"#586777","#344957","#8c9ba0","wall")
out = ROOT / "assets/art/tilesets/pearl_tower_floor.png"
image.save(out)
