"""Normalize the approved original commission to native-grid pieces (never touches live files implicitly).
Usage: python tools/recipes/pudong_mezzanine_art.py SOURCE_DIR NEW_OUTPUT_DIR.
SOURCE_DIR: apron-original.png, fixtures-original.png, escalator-original.png.
The facade, walk line and layered component placements are authored in day_balcony.tscn.
"""
from pathlib import Path
import sys
from PIL import Image, ImageDraw, ImageOps

def limited(im, colors):
    im=im.convert("RGBA")
    a=im.getchannel("A")
    out=im.convert("RGB").quantize(colors=colors,dither=Image.Dither.NONE).convert("RGBA")
    out.putalpha(a)
    return out
def extract(im, box, wh):
    part=im.crop(box)
    # Retain illustrated pixel edges; transparent gutters are not logical size.
    box=part.getchannel("A").point(lambda v: 255 if v>=90 else 0).getbbox()
    return limited(part.crop(box).resize(wh, Image.Resampling.LANCZOS),36)
def mix(rgb,target,weight):
    return tuple(round(c*(1-weight)+v*weight) for c,v in zip(rgb,target))

def prepare(src,dst):
    dst.mkdir(parents=True,exist_ok=False)
    # Exterior is scenery only: no frame, rail, character, doorway or interior
    # is baked into it. Remove a little empty high sky instead of squashing the jet.
    apron=Image.open(src/"apron-original.png").convert("RGB")
    apron=apron.crop((0,123,1672,880)).resize((640,290),Image.Resampling.LANCZOS)
    limited(apron,75).convert("RGB").save(dst/"apron.png",optimize=True)
    fixtures=Image.open(src/"fixtures-original.png").convert("RGBA")
    for name,box,wh in [
        ("roof",(0,150,1240,630),(412,112)),("passage",(1250,150,1850,645),(102,82)),
        ("trolley",(1860,280,2172,665),(36,35))]:
        extract(fixtures,box,wh).save(dst/(name+".png"),optimize=True)
    # Artist-supplied machine is remapped along the existing playable incline.
    # Keep vertical cross sections intact; a simple anisotropic resize makes
    # the handrail chest high and the crossfall drift away from the feet.
    source=Image.open(src/"escalator-original.png").convert("RGBA")
    out=Image.new("RGBA",(446,218))
    near=Image.new("RGBA",out.size)
    for x in range(446):
        sx=(x+0.5)/446*source.width
        source_y=225+max(0,min(1,(sx-305)/(1660-305)))*431
        foot=37+max(0,min(152,(x+88-156)*.5))
        for y in range(out.height):
            sy=round(source_y+(y-foot)/.224)
            if not 0<=sy<source.height:continue
            r,g,b,a=source.getpixel((min(source.width-1,int(sx)),sy))
            if a<70:continue
            rel=sy-source_y
            rgb=mix((r,g,b),(94,109,116),.24)
            # White glass is transmissive; keep uprights and opaque rubber distinct.
            reflect = (r>148 and g>156 and b>159 and rel < -7)
            if reflect:
                rgb=mix(rgb,(101,145,151),.62)
                a=round(a*(.23 if min(r,g,b)>164 else .48))
            out.putpixel((x,y),(*rgb,a))
            # Only the optically near glass and rubber belong ahead of the
            # traveller; do not draw treads or a second solid deck over the shoes.
            if rel < -32:
                near.putpixel((x,y),(*rgb,round(a*(.53 if reflect else .92))))
    limited(out,44).save(dst/"machine.png",optimize=True)
    limited(near,32).save(dst/"near_balustrade.png",optimize=True)
    # Perspective exposes the stair noses on the deck between the two handrails.
    # Four phases scroll through the combs, revealing distinct horizontal treads.
    for phase in range(4):
        bed=Image.new("RGBA",(442,175))
        d=ImageDraw.Draw(bed)
        for n in range(-1,40):
            x=67+n*8+phase*2
            h=8+n*4+phase
            if x+8<67 or x>371:continue
            d.polygon([(x-2,h-5),(x+5,h-5),(x+9,h),(x+2,h)],fill="#919d9d")
            d.polygon([(x+2,h),(x+9,h),(x+9,h+4),(x+2,h+4)],fill="#344248")
            d.line((x+2,h,x+9,h),fill="#acb6aa")
            for dx in (0,3):d.line((x+dx-1,h-4,x+dx+2,h-1),fill="#748385")
            d.line((x+7,h-2,x+9,h),fill="#cbb674")
            d.line((x+9,h+1,x+9,h+3),fill="#807c66")
        for a,b,h in [(17,70,8),(373,426,160)]:
            d.polygon([(a-2,h-5),(b-2,h-5),(b+2,h),(a+2,h)],fill="#829095")
            for yy in (h-4,h-2):d.line((a,yy,b,yy),fill="#aeb5ad")
            d.line((a+2,h+1,b+2,h+1),fill="#3c494c")
        for a,h in [(69,8),(372,160)]:
            for xx in range(a-2,a+4,2):d.line((xx-2,h-4,xx+1,h-1),fill="#d4b868")
        bed.save(dst/("treads_%d.png"%phase),optimize=True)
    # Reveal the connected duty-free hall through the lower portal, using its
    # actual tea storefront from the existing Pudong T2 kit; keep the portal
    # frame and threshold at full character scale. It is not a second tunnel.
    portal=Image.open(dst/"passage.png").convert("RGBA")
    # The centre is a walkable opening, not the face of a shelving unit.
    inner=Image.new("RGBA",(61,54),"#384548")
    d=ImageDraw.Draw(inner)
    d.rectangle((0,0,60,9),fill="#66685c");d.line((0,8,60,8),fill="#afa38c")
    d.rectangle((0,10,60,36),fill="#5d6661")
    d.rectangle((5,14,32,35),fill="#414f4e");d.line((5,14,32,14),fill="#989785")
    d.rectangle((13,17,24,29),fill="#71817e");d.line((18,17,18,29),fill="#566360")
    # Right-hand shopfront is peripheral; ochre ceiling and stone floor continue past it.
    shop=Image.open(Path(__file__).resolve().parents[2]/"assets/art/tilesets/pudong_t2.png").convert("RGBA").crop((0,288,160,448)).resize((40,34),Image.Resampling.NEAREST)
    shop=Image.blend(shop,Image.new("RGBA",shop.size,(106,109,90,255)),.38)
    inner.alpha_composite(shop,(40,5))
    d=ImageDraw.Draw(inner)
    d.line((35,9,35,37),fill="#b1aca0");d.line((36,9,36,36),fill="#444c49")
    d.polygon([(0,36),(60,36),(60,53),(0,53)],fill="#898c82")
    d.line((0,39,60,39),fill="#b2aaa0");d.line((0,46,60,46),fill="#a8aa9c")
    d.line((32,38,38,53),fill="#747a71");d.line((20,38,9,53),fill="#747a71")
    inner=limited(inner,36)
    portal.alpha_composite(inner,(21,26))
    portal.save(dst/"reclaim_portal.png",optimize=True)
    # Native mechanical details. Each piece is independently movable, not a
    # composite screen. Silver, mushroom and blue graphite match the two sets.
    def sprite(name,size,paint):
        im=Image.new("RGBA",size)
        d=ImageDraw.Draw(im);paint(d)
        im.save(dst/(name+".png"),optimize=True)
    def rib(d):
        d.rectangle((0,0,7,284),fill="#344e5a")
        d.rectangle((1,0,3,284),fill="#a1afb0")
        d.line((4,0,4,284),fill="#dad1b8");d.line((6,0,6,284),fill="#596e77")
        for y in (65,161,254):
            d.rectangle((0,y,7,y+3),fill="#62777d"); d.line((0,y,7,y),fill="#c1c0ad")
    sprite("curtain_post",(8,285),rib)
    def beam(d):
        d.rectangle((0,0,63,7),fill="#475660");d.rectangle((0,1,63,2),fill="#c3c1ad")
        d.line((0,3,63,3),fill="#88999b");d.line((0,6,63,6),fill="#293a47")
    sprite("glazing_bar",(64,8),beam)
    def deck(d):
        d.rectangle((0,0,63,32),fill="#3b4950")
        d.rectangle((0,0,63,10),fill="#a19c91");d.line((0,1,63,1),fill="#cbc6b5")
        d.line((0,5,63,5),fill="#a9a599");d.line((32,0,32,9),fill="#7b807d")
        d.rectangle((0,11,63,15),fill="#736e65");d.line((0,11,63,11),fill="#ded0ae")
        d.rectangle((0,16,63,26),fill="#697170");d.line((1,17,1,26),fill="#535e60")
        d.line((2,17,2,26),fill="#80857b");d.line((0,28,63,28),fill="#9aa29a")
        d.line((0,31,63,31),fill="#293842")
    sprite("landing_section",(64,33),deck)
    def mast(d):
        d.rectangle((2,0,11,168),fill="#66757a");d.rectangle((3,0,5,168),fill="#b8b9ab")
        d.line((6,0,6,168),fill="#d4cfb5");d.line((11,0,11,168),fill="#394e56")
        for top in (0,161):
            d.rectangle((0,top,13,top+6),fill="#58676b");d.rectangle((1,top+1,12,top+2),fill="#adada0")
    sprite("structural_pier",(14,169),mast)
    def guard(d):
        d.rectangle((0,4,44,25),fill=(116,162,165,64))
        d.rectangle((0,2,44,4),fill="#455256")
        d.line((0,2,44,2),fill="#b1b2a1")
        d.rectangle((1,5,2,25),fill="#72878b")
        d.line((0,26,44,26),fill="#72878b")
    sprite("guard",(45,28),guard)
    def clad(d):
        d.rectangle((0,0,31,31),fill="#777b76")
        d.rectangle((0,2,30,30),fill="#83857d")
        d.line((0,0,31,0),fill="#5c6767")
        d.line((0,1,31,1),fill="#97998e")
        d.line((31,1,31,31),fill="#6b716e")
    sprite("cladding",(32,32),clad)
    def sign(d):
        d.rectangle((0,0,111,24),fill="#2f3a3e");d.rectangle((1,1,110,22),fill="#1e333a")
        d.line((1,1,110,1),fill="#aaa999");d.line((1,22,110,22),fill="#5e7473")
        d.rectangle((3,4,4,19),fill="#d2ab75")
    sprite("sign_fascia",(112,25),sign)

if __name__=="__main__":prepare(Path(sys.argv[1]),Path(sys.argv[2]))
