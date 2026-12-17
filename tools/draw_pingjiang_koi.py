"""Original pixel silhouettes: three koi colorways, four tail strokes."""
from pathlib import Path
from PIL import Image, ImageDraw
W,H=24,12
atlas=Image.new("RGBA",(W*4,H*3))
tones=[("#e8cbb0","#c25b3e","#f0e2bc"),("#eab86e","#a45d36","#f3ce80"),("#d4d9c5","#5e7470","#eee3cf")]
for n,(base,mark,shine) in enumerate(tones):
    for f,bend in enumerate([0,-2,0,2]):
        tile=Image.new("RGBA",(W,H));d=ImageDraw.Draw(tile)
        d.line(((1,8),(5,8),(8,7)),fill=(161,200,182,87))
        d.line(((4,10),(8,10)),fill=(205,221,188,74))
        d.polygon([(9,4),(5,4+bend),(3,2+bend),(4,6+bend),(3,7+bend),(6,7+bend),(10,7)],fill="#51605b")
        d.polygon([(8,5),(5,5+bend),(4,3+bend),(5,6+bend),(4,7+bend),(8,6)],fill=shine)
        d.polygon([(8,4),(10,2),(14,1),(19,2),(22,4),(23,5),(22,7),(19,9),(13,9),(9,7),(7,6)],fill="#344d48")
        d.polygon([(8,5),(12,3),(16,2),(20,3),(22,5),(21,7),(17,8),(12,8),(9,7)],fill=base)
        d.polygon([(9,5),(11,4),(13,4),(14,5),(13,7),(10,7)],fill=mark)
        d.polygon([(16,3),(18,3),(20,4),(20,6),(17,7),(16,6)],fill=mark)
        d.line(((12,3),(16,2),(19,3)),fill=shine)
        d.line(((13,8),(14,10),(16,9)),fill=base)
        d.point((21,5),fill="#3d4b45")
        atlas.paste(tile,(f*W,n*H))
out=Path("assets/art/props")
atlas.save(out/"pingjiang_koi.png")
atlas.crop((0,0,W,H)).save(out/"koi.png")
