"""Paint one continuous Jialing ride panorama, in the existing pixel-art style."""
from pathlib import Path
import random
from PIL import Image,ImageDraw
p=Path(__file__).resolve().parents[2]/"assets/art/backgrounds/chongqing/liziba_ride.png"
w,h=1184,256
im=Image.new("RGB",(w,h))
d=ImageDraw.Draw(im)
rng=random.Random(2004)
for y in range(h):
 t=min(1,y/174)
 c=tuple(round(a+(b-a)*t) for a,b in zip((76,94,119),(179,171,150)))
 d.line((0,y,w,y),c)
d.polygon([(0,132),(95,84),(146,94),(220,69),(281,97),(377,51),(413,86),(478,78),
           (558,114),(622,86),(693,83),(738,96),(810,58),(890,92),(940,67),(990,74),
           (1050,57),(1120,92),(1184,71),(1184,202),(0,202)],"#687d83")
d.polygon([(0,169),(86,115),(166,128),(254,108),(332,138),(410,115),
           (494,146),(554,124),(639,146),(718,127),(804,116),(876,119),(930,142),
           (1007,121),(1102,132),(1184,106),(1184,204),(0,204)],"#546b73")
for i in range(103):
 x=rng.randrange(0,w)
 a=rng.randrange(7,23)
 top=rng.randrange(102,176)
 base=178+rng.randrange(-5,18)
 if base<=top: continue
 tint=rng.choice(("#ac9c8f","#697e8c","#adaba2","#8f8e8c","#7d8c8f","#b1a593"))
 d.rectangle((x,top,x+a,base),tint)
 d.line((x,top,x+a,top),"#bcc5b4")
 for y in range(top+4,base-3,5):
  for xx in range(x+2,x+a-1,5):
   d.rectangle((xx,y,xx+1,y+1),rng.choice(("#58677a","#7d8f95","#d5b288","#d9c3a0")))
d.rectangle((0,198,w,255),"#6d929f")
for i in range(258):
 x=rng.randrange(0,w); y=rng.randrange(200,255)
 d.line((x,y,min(w,x+rng.randrange(2,34)),y),rng.choice(("#799da7","#5d8595","#91aeae","#648794")))
d.line((0,197,w,197),"#b4b2a5",2)
im.save(p,optimize=True)
