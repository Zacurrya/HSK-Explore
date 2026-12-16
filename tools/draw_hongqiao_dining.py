# Draw the original pixel atlas used by the dining floor editor generator.
from PIL import Image,ImageDraw
from random import Random
rng=Random(121)
im=Image.new('RGBA',(1280,960));d=ImageDraw.Draw(im)
X=Y=0
def r(x,y,w,h,c):
 if w*h>0:d.rectangle((X+x,Y+y,X+x+w-1,Y+y+h-1),'#'+c)
def l(x,y,a,b,c,w=1):d.line((X+x,Y+y,X+a,Y+b),'#'+c,w)
def poly(points,c):d.polygon([(x+X,y+Y)for x,y in points],'#'+c)
ink='172339'; white='fff8e4'; gold='ffd176'; steel='8da5b8'
def cup(x,y,c):
 r(x,y,10,13,ink);r(x+1,y+2,8,10,white);r(x+1,y+4,8,5,c);r(x-1,y,12,2,ink)
def plant(x,y):
 for i in range(20):
  a=x+rng.randint(-19,19);b=y-rng.randint(9,35);l(x,y,a,b,'286548',2);r(a-3,b-3,8,8,rng.choice(['48926a','285e4c','69a265']));r(a-2,b-3,5,2,'98bd70')
 r(x-12,y,24,22,ink);r(x-10,y,20,19,'b07955');r(x-7,y,4,18,'eabb82');r(x-14,y,28,4,'704341')
for t in range(2):
 X=t*640;Y=0
 c,mid,light,wall,wd,accent=(('10347c','175ac5','96dafe','ebf5fd','d5945d','277cf4') if not t else ('48202a','903334','eec594','ffe5bd','a76943','c75639'))
 # interior back wall and ceiling
 r(0,0,640,192,c);r(0,25,640,164,wall)
 for x in range(0,640,16 if not t else 8):
  r(x,25,1,165,light);r(x,4,3,18,mid)
 for x in range(0,640,80):r(x+8,10,64,5,white)
 r(0,22,640,4,ink);r(0,26,640,3,light);r(0,178,640,14,c)
 for x in (24,505):
  r(x,39,112,130,c);r(x+4,43,104,122,light)
  if t:
   for j in range(4):
    for k in range(104):
     import math
     top=int(86+14*j+12*math.sin(k*.08+j*4)+rng.random()*3)
     r(x+4+k,top,1,165-top,['d5ab80','b58466','8b5c50','50353b'][j])
   for k in [12,22,32]: l(x+k,74,x+k+3,76,c);l(x+k+3,76,x+k+6,72,c)
   r(x+69,57,12,12,accent);r(x+71,55,8,16,accent)
  else:
   for k in range(0,99,11):
    top=rng.randrange(84,125);r(x+4+k,top,11,165-top,'6189ad')
    for h in range(top+2,161,7): r(x+6+k,h,5,3,'b5e1ff')
   for k in [16,55,92]:l(x+k-9,90,x+k+10,63,white,2)
   r(x+53,43,5,122,c);r(x+3,104,106,5,c)
  for h in [145,171]:r(x-4,h,120,5,wd)
  for k in range(6):cup(x+8+k*17,132,mid)
 for x in [150,416]:
  r(x,35,76,114,c)
  for row in range(4):
   y=44+row*25
   r(x+3,y+16,70,4,wd);r(x+3,y+16,70,1,white)
   for j in range(4):
    xx=x+7+16*j;r(xx,y,12,16,mid if row%2 else wd);r(xx,y,12,2,gold);r(xx+3,y+5,6,6,wall)
 r(232,34,178,45,c);r(234,36,174,41,mid);r(235,74,172,2,light)
 for x in [240,354]:
  r(x,84,48,41,c)
  for j in range(5):r(x+4,89+j*7,21+j%3*5,2,white);r(x+37,89+j*7,7,2,gold)
 for x in [49,108,186,453,531,591]:
  r(x,16,2,37,ink);r(x-6,47,14,18,accent);r(x-8,50,18,13,light);r(x-5,50,12,13,white);r(x-4,65,10,3,c)
 plant(24,165);plant(612,165)
 # freestanding service counter
 Y=192
 r(0,42,352,52,ink);r(3,45,346,43,mid)
 for x in range(5,347,8):r(x,46,2,41,c)
 r(2,46,348,2,gold);r(2,88,348,2,wd);r(108,52,136,29,c)
 r(0,38,352,6,wd);r(0,37,352,2,white)
 for x in [12,44,270,296]:
  if t:
   r(x,10,22,27,ink);r(x+2,11,18,22,'ab7652');r(x+4,10,4,22,'e4bc86');r(x+5,6,12,3,c);r(x+9,3,4,4,c);r(x+9,19,5,9,ink);r(x+10,21,7,3,steel)
  else:
   r(x,8,30,28,ink);r(x+2,9,26,11,steel);r(x+4,10,22,3,white);r(x+2,32,26,3,steel);r(x+11,24,9,7,white);r(x+9,20,12,2,steel)
 r(88,18,31,18,ink);r(90,20,27,13,'497282');r(94,22,18,2,light)
 for j in range(3):cup(203+14*j,24,mid)
 # seating
 X+=384
 for x in [0,85]:
  r(x,10,34,42,ink);r(x+2,12,30,26,c);r(x+4,14,26,19,mid);r(x+2,41,30,7,light)
  for k in [3,26]:r(x+k,51,5,11,ink)
 r(53,31,10,30,ink);r(43,59,31,4,ink);r(23,26,74,10,ink);r(24,24,72,8,wd);r(26,25,68,2,white)
 cup(38,11,mid);cup(68,11,mid)
 # floor
 X+=128
 for j in range(2):
  r(32*j,0,32,32,('ac7957' if j else 'b7825b') if t else ('bccbd6' if j else 'c9d8e1'))
  r(32*j,0,32,1,'875635' if t else steel);r(32*j,1,32,1,'d8a476' if t else 'e5f2fe')
  r(32*j,0,1,32,'95613f' if t else steel)
  if t:
   for k in range(4):r(32*j,k*8,32,1,'926343');r(32*j+rng.randrange(18),k*8+3,12,1,'c69366')
 X=t*384;Y=320
 # facade
 r(0,22,384,170,ink);r(3,25,378,163,c);r(5,27,374,44,mid);r(5,71,374,3,light)
 for x in (10,232):
  r(x,80,142,99,light);r(x+3,83,136,92,c)
  for k in range(7):
   for j in range(3):
    xx=x+10+18*k;yy=99+j*24
    cup(xx,yy,accent if k%2 else wd);r(xx-5,yy+13,19,3,wd)
  for k in [26,74,108]:l(x+k-16,152,x+k+16,96,light,2)
  r(x+68,82,5,95,ink)
  for k in [26,114]:r(x+k,81,2,14,ink);r(x+k-5,92,12,8,white)
 r(155,77,74,114,wd);r(159,81,66,111,ink);r(162,86,60,99,'392c34' if t else '17365d')
 for k in range(3):r(158,185+3*k,68,2,light)
 plant(24,171);plant(358,171)
 # round emblems
 for x in [49,333]:
  for rad,col in [(16,white),(14,c)]:d.ellipse((X+x-rad,Y+48-rad,X+x+rad,Y+48+rad),'#'+col)
  if t:
   poly([(x-10,43),(x-3,45),(x,53),(x+1,43),(x+10,39),(x+6,50),(x,55)],white)
  else:
   poly([(x-10,48),(x+10,48),(x+6,55),(x-6,55)],white);l(x-6,44,x+6,41,white,2)
# 8-frame paired ascending and descending escalators
for k in range(8):
 X=k%4*256;Y=512+224*(k//4)
 r(0,24,256,168,ink);r(4,28,248,158,'485e76');r(7,30,242,26,'1d4371');r(7,55,242,2,gold)
 for i in range(2):
  cx=67+122*i
  r(cx-55,59,110,130,'2c4358')
  for j in range(16):r(cx-53,62+j*8,106,2,steel)
  for side in [-1,1]:
   def p(x,y):return (cx+side*x,y)
   poly([p(28,67),p(38,65),p(60,164),p(60,198),p(44,198)],ink)
   poly([p(31,69),p(36,68),p(56,166),p(56,193),p(46,193)],'78a8bd')
   l(*p(33,70),*p(54,171),'cfe6e3',2)
   l(*p(36,67),*p(58,170),ink,3)
  for y in range(69,193):
   w=int(27+(y-69)*0.14)
   a=(y+(k if i==0 else -k))%8
   r(cx-w,y,2*w,1,['ecc060','909fa9','758493','667889','405671','374861','243550','172137'][a])
  r(cx-46,192,92,12,steel);r(cx-46,193,92,2,gold)
  for x in range(cx-44,cx+45,4):r(x,196,2,8,'5c7387')
  r(cx-12,60,24,17,ink)
  for j in range(6):r(cx-j,64+(j if i==0 else 6-j),2*j+1,2,'51ffbc')
# Glass guardrail on the gallery edge.
X,Y=768,320
r(0,0,128,29,'20354a')
r(0,2,128,3,steel)
r(0,2,128,1,white)
for x in (0,64):
 r(x+5,6,59,20,'45667a')
 r(x+6,7,57,1,'8eb9c4')
 l(x+16,23,x+28,9,'628b9e',2)
 l(x+21,23,x+33,9,'628b9e',1)
 r(x,4,4,26,steel)
 r(x,4,1,26,'c4e2da')
im.save('assets/art/props/hongqiao_dining.png')
