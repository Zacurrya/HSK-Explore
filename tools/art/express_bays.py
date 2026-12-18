"""Native fixtures for the Hongqiao express. Explicit destination to protect checked-in art."""
from pathlib import Path
import argparse,math
from PIL import Image,ImageDraw
parser=argparse.ArgumentParser()
parser.add_argument("--output",type=Path,required=True,help="Staging directory for this tile kit")
out=parser.parse_args().output
out.mkdir(parents=True,exist_ok=True)
src=Image.open(Path(__file__).resolve().parents[2]/"assets/art/props/express_coach/source/coach-studies-native.png").convert("RGBA")
# Original six-asset study. Split objects with alpha, preserving their own outlines.
def fixture(idx,name,size):
    x=(idx%3)*64;y=(idx//3)*64
    cut=src.crop((x,y,x+64,y+64))
    cut=cut.crop(cut.getbbox()).resize(size,Image.Resampling.NEAREST)
    cut.save(out/(name+".png"));return cut
seat=fixture(0,"facing_seat",(43,52))
arm=Image.new("RGBA",seat.size)
# Only the two arms, not the headrest or cushion, cover a seated actor.
for box in [(0,27,6,43),(37,27,43,43)]:arm.paste(seat.crop(box),box)
arm.save(out/"facing_arms.png")
fixture(2,"galley",(87,113));fixture(3,"rack",(89,91));fixture(4,"wc_leaf",(68,105));fixture(5,"wc_open",(68,105))
def img(w,h):return Image.new("RGBA",(w,h))
def save(i,name):i.save(out/(name+".png"))
# Original native-size 32px material swatches. Only a small, coherent set is
# needed: brushed pearl laminate, woven teal runner, a shadowed interior sill.
atlas=img(96,96);d=ImageDraw.Draw(atlas)
for row in range(3):
    for col in range(3):
        x=col*32;y=row*32
        base,shadow,light=[
            ("#c0beb0","#b6b5a8","#cbcab9"),("#617f83","#59777b","#688589"),
            ("#344748","#2c3e41","#425456")][row]
        d.rectangle((x,y,x+31,y+31),fill=base)
        if row==1:
            for dy in range(1,32,4):
                for dx in range((dy//4%2)*2,32,6):d.point((x+dx,y+dy),fill=shadow)
        else:
            for j in range(16 if row==2 else 5):
                xx=(j*13+7*col+2)%30;yy=(j*7+3*col+4)%30
                d.line((x+xx,y+yy,x+xx+(2 if row==2 else 1),y+yy),fill=light if j%3==0 else shadow)
save(atlas,"surfaces")
# Fabric folds are paired to the original down-facing traveller shoulders. Skin,
# coat and hair stay on the real avatar; the two feet are planted on the floor.
legs=img(25,19);d=ImageDraw.Draw(legs)
for x,offset in [(2,0),(13,1)]:
    y=offset
    d.polygon([(x,y+1),(x+8,y),(x+9,y+4),(x+7,y+12),(x+8,y+14),(x+8,y+16),(x,y+16),(x-1,y+13),(x+1,y+11)],fill="#313d4b")
    d.polygon([(x+1,y+2),(x+7,y+2),(x+6,y+7),(x+5,y+12),(x+2,y+12)],fill="#637582")
    d.line((x+2,y+6,x+6,y+5),fill="#81909a");d.line((x+1,y+14,x+6,y+14),fill="#485666")
save(legs,"lap")
# Longitudinal walls seen from above. Form is fixed and modular, never drawn at runtime.
rail=img(32,64);d=ImageDraw.Draw(rail)
for x,c in enumerate(["#293b45","#384850","#617277","#7e8b89","#adb3aa","#d8d6be","#f3e6ca","#c6c4b4","#aaa99e","#8a928b","#58676b","#455760"]):
    d.line((x,0,x,63),fill=c)
d.rectangle((5,0,8,1),fill="#f2e4c7");d.rectangle((3,55,8,57),fill="#7e8b89")
# Sun slants through the side accents rather than rendering front-facing exterior windows.
for x,c in [(12,"#c8c4ae"),(13,"#e6debd"),(14,"#8eaaab")]:
    d.line((x,11,x,45),fill=c)
d.line((14,15,14,32),fill="#bccfc0");d.line((13,46,13,47),fill="#6d7977")
save(rail,"liner")
end=img(404,47);d=ImageDraw.Draw(end)
d.rounded_rectangle((0,0,403,47),radius=12,fill="#536269",outline="#283a44",width=2)
d.rounded_rectangle((3,3,400,46),radius=10,fill="#c5c6b7",outline="#889593",width=2)
d.rectangle((10,8,393,43),fill="#d6d5c3")
d.rectangle((17,8,386,11),fill="#ece6ca")
for x in (18,122,282,372):d.line((x,13,x,42),fill="#b9bcb0")
d.rounded_rectangle((155,4,255,47),radius=7,fill="#384951",outline="#eef0d7",width=2)
for x in range(158,253,5):
    d.line((x,10,x,45),fill="#4e6267");d.line((x+2,13,x+2,42),fill="#405258")
d.rectangle((165,34,245,46),fill="#84908c");d.line((165,34,245,34),fill="#c6c9b8")
for x in (20,316):d.rounded_rectangle((x,4,x+59,8),2,fill="#a5aba1");d.line((x+3,5,x+56,5),fill="#fff3ce")
save(end,"bulkhead")
counter=img(140,42);d=ImageDraw.Draw(counter);d.polygon([(0,7),(9,0),(126,0),(139,7),(139,33),(131,40),(7,40),(0,34)],fill="#41535b")
d.polygon([(2,8),(10,2),(125,2),(136,7),(129,13),(9,13)],fill="#d9c4a0");d.line((10,2,123,2),fill="#f6e0b1",width=2)
d.rectangle((7,15,131,35),fill="#7b827b");d.rectangle((10,16,128,31),fill="#a9957d");
for x in (49,91):d.line((x,16,x,31),fill="#7f796b")
d.line((8,34,129,34),fill="#c5c5b5");d.rounded_rectangle((18,3,44,10),3,fill="#606e70",outline="#ededcf");d.line((22,6,37,6),fill="#889498")
d.polygon([(99,4),(114,3),(120,8),(104,9)],fill="#43595d");d.line((103,5,113,4),fill="#94afb0")
save(counter,"bar")
table=img(66,41);d=ImageDraw.Draw(table);d.rectangle((30,12,35,34),fill="#576772");d.rounded_rectangle((20,32,45,36),2,fill="#667174")
d.polygon([(0,6),(6,0),(59,0),(65,6),(64,16),(3,16)],fill="#617171")
d.polygon([(2,5),(8,1),(58,1),(63,5),(58,12),(6,12)],fill="#d9c39d");d.line((8,2,57,2),fill="#f4dcb3")
save(table,"table")
tray=img(31,16);d=ImageDraw.Draw(tray);d.rounded_rectangle((1,6,29,14),3,fill="#9da8a1",outline="#3c5761")
d.ellipse((5,4,19,11),fill="#c88a48",outline="#81573e");d.line((8,7,11,5),fill="#f1d393");d.line((13,7,16,6),fill="#f1d393");d.rounded_rectangle((22,3,26,11),1,fill="#85adaf",outline="#5c7f8b");d.line((23,2,25,2),fill="#4f718e")
save(tray,"tray")


# The matching platform leaf retains the CR400 silver door and its slim
# red body stripe, only a slim blue glass panel in a vertical cutaway.
leaf=img(67,97);d=ImageDraw.Draw(leaf)
d.rounded_rectangle((1,0,65,95),5,fill="#4b626a",outline="#304950",width=2)
d.rounded_rectangle((4,3,62,90),4,fill="#c9cbbc",outline="#eef1d5",width=2)
d.rounded_rectangle((14,10,48,41),6,fill="#58778b",outline="#6e797a",width=2)
d.polygon([(17,12),(39,12),(20,35),(17,36)],fill="#89a9ac");d.rectangle((6,63,60,66),fill="#995e55")
d.rectangle((52,45,55,53),fill="#566c6f");d.line((5,92,60,92),fill="#8f9d93")
save(leaf,"platform_leaf")
# True internal walls ground the facilities with a rear face, a shallow side
# return and floor contact. Clothes/hooks and handles only on the correct side.
wall=img(111,143);d=ImageDraw.Draw(wall)
d.polygon([(0,8),(7,0),(100,0),(110,7),(110,129),(103,140),(4,140),(0,136)],fill="#586966")
d.polygon([(3,9),(10,3),(99,3),(107,8),(99,13),(6,13)],fill="#dfdfca")
d.rectangle((5,14,101,131),fill="#c1c3ae");d.line((7,14,7,128),fill="#e1ddc6",width=2);d.line((99,15,99,130),fill="#a9afa1")
d.rectangle((5,128,100,133),fill="#8c9b91");d.line((5,128,100,128),fill="#cadaa9")
d.polygon([(102,14),(108,8),(108,129),(102,135)],fill="#929e92");d.line((5,138,101,138),fill="#899a8f")
save(wall,"inner_wall")
booth=img(99,115);d=ImageDraw.Draw(booth);d.polygon([(0,8),(5,0),(94,0),(98,6),(98,104),(92,113),(2,113)],fill="#8e9f94")
d.rectangle((4,7,93,103),fill="#c4c8b8");d.rectangle((5,12,92,43),fill="#65818a");d.rectangle((8,15,88,38),fill="#94aaa9")
d.polygon([(10,16),(46,16),(28,36),(10,36)],fill="#b7c7b4");d.line((7,40,91,40),fill="#e3ddc2",width=2)
d.line((4,107,91,107),fill="#687e78",width=3)
save(booth,"booth")
urn=img(37,93);d=ImageDraw.Draw(urn);d.rounded_rectangle((3,3,34,90),4,fill="#647982",outline="#40565b",width=2)
d.rectangle((6,7,31,37),fill="#99a9a5");d.line((9,10,9,33),fill="#cad2c1",width=2)
d.rectangle((7,43,30,72),fill="#40545b");d.line((12,45,14,53),fill="#d4c3a5",width=3);d.line((24,45,23,53),fill="#8cafb5",width=3)
d.rectangle((13,63,23,69),fill="#d9d6c1");d.line((9,74,28,74),fill="#bbc7b7");save(urn,"urn")
cab=img(122,46);d=ImageDraw.Draw(cab);d.rounded_rectangle((0,6,120,42),4,fill="#526667",outline="#41585d",width=2);d.rectangle((4,13,116,37),fill="#9c9e8c");d.polygon([(1,9),(9,2),(110,2),(119,8),(113,13),(3,13)],fill="#d4d0b7")
for x in (37,78):d.line((x,15,x,36),fill="#7c8981");d.line((x-13,19,x-7,19),fill="#526567",width=2)
d.rounded_rectangle((18,3,40,10),2,fill="#586e6f");d.line((20,4,38,4),fill="#c4ccba");save(cab,"low_cabinet")
# The original painted trim is retained here, not the embedded static landscape.
edge=Image.open(Path(__file__).resolve().parents[2]/"assets/art/props/express_coach/source/coach-640.png").convert("RGBA").crop((209,76,430,194))
ImageDraw.Draw(edge).rounded_rectangle((21,20,200,89),radius=9,fill=(0,0,0,0))
fr=Image.new("RGBA",(640,360),"#b6a493");fr.paste(edge.resize((640,340),Image.Resampling.NEAREST),(0,0))
dd=ImageDraw.Draw(fr);dd.rectangle((0,331,639,338),fill="#ac9b89");dd.line((0,335,639,335),fill="#dfcbae",width=2)
save(fr,"outlook")
