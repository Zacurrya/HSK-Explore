"""Reproject the game's hand-painted sampan.png planks into UV paint strips."""
from pathlib import Path
from random import Random
from PIL import Image, ImageDraw

ROOT = Path(__file__).resolve().parents[1]
SPRITE = ROOT / "assets/art/props/sampan.png"

def build(out):
    old=Image.open(SPRITE).convert("RGBA")
    im=Image.new("RGB",(256,128),"#342638")
    pix=old.load()
    for x in range(168):
        column=min(old.width-1,max(0,x-1))
        # Ignore transparent and turquoise wake pixels, not painted timber.
        visible=[y for y in range(old.height) if pix[column,y][3]>128 and
                 (pix[column,y][0] > pix[column,y][2]*.93 or y<31)]
        if not visible:
            visible=[14,17,25]
            column=min(old.width-4,max(3,column))
        for y in range(49):
            sy=visible[min(len(visible)-1, int(y/48*(len(visible)-1)))]
            r,g,b,a=pix[column,sy]
            if a<120:r,g,b=84,50,50
            im.putpixel((x,y),(r,g,b))
    pen=ImageDraw.Draw(im)
    rng=Random(29)
    # The real sprite's plank paint is preserved above. Complement it with
    # new floor/seat grain in the same ochre, mahogany and tar colours.
    colors=[("#604138","#714a40","#865949","#5a3e3a"),
            ("#825247","#9f6a4d","#be845a","#836252"),
            ("#432f34","#573c3b","#79504b","#463642")]
    for i,(dark,mid,glint,joint) in enumerate(colors):
        x,y=0,52+i*24
        pen.rectangle((x,y,x+164,y+22), fill=mid)
        for k in range(5):
            b=y+k*5
            pen.line((x,b,x+164,b),fill=dark)
            pen.line((x,b+1,x+164,b+1),fill=glint)
            for j in range(45):
                xx=rng.randrange(4,155)
                pen.line((x+xx,b+rng.randrange(2,5),x+xx+rng.randrange(2,9),b+rng.randrange(2,5)),
                         fill=rng.choice((dark,mid,joint)))
        for p in (1,163):
            pen.rectangle((x+p,y+2,x+p+1,y+21),fill=joint)
    im.save(out,optimize=True)

if __name__=="__main__":
    import sys
    build(Path(sys.argv[1]))
