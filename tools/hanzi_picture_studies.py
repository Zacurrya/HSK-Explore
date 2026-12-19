"""Original hand-pixelled shape studies on the project's native 48 px grid.
The paintings are memory prompts, not reproductions of early character forms.
Field order matches draw_hanzi_mnemonics.py to keep the atlas append-only.
"""
from PIL import Image, ImageDraw

# Exact component spellings are metadata, not separate spoken lessons.
STUDIES = [
 ("妹","mèi","younger sister","My sister’s dance","Woman on the left, “not yet” on the right: my little sister dances beside a tree whose top shoots are still growing.","A rose-jacketed dancer beside a tree with a short upper tier and a long lower tier.","女 未"),
 ("未","wèi","not yet","A sprig still growing","The upper bar is shorter than the lower one. Imagine a treetop that has not yet grown to full width.","A young sapling with a short pair of shoots above wide branches, and two roots spreading at its foot.","木"),
 ("妈","mā","mother; mum","Mum leads a pony","Find the woman shape on the left. On the right, imagine Mum’s pony with its folded mane and long lower rail.","A rose-coated woman holds a lead beside a little chestnut pony on the right.","女 马"),
 ("好","hǎo","good","A good day together","Woman on the left, child on the right. Picture them sharing one bright flower on a good day.","A woman and a smaller child beside one flower, their two silhouettes aligned left to right.","女 子"),
 ("看","kàn","look; see","Shade your eye","A hand rests above an eye. Imagine shielding your eye from the sun to look into the distance.","A palm shades an open eye; the straight lower lid echoes the base of the eye shape.","手 目"),
 ("目","mù","eye","Eye of the lookout","Imagine an eye turned upright. Two little bars fit inside its outline; the sun character has only one.","A tall framed eye with a blue iris and two short lid lines.","目"),
 ("问","wèn","ask","A question at the door","The door surrounds a little mouth. Picture someone opening their mouth to ask from inside the doorway.","An open coral mouth, with two voice marks, inside an ochre doorframe.","门 口"),
 ("门","mén","door; gate","An open gateway","Follow the left post and long top rail over to the right post. Spot the small separate mark at the top left.","A red gate with two posts, most of a lintel, and a separate cap above its left post.","门"),
 ("休","xiū","rest","Rest against the tree","The narrow person is on the left of a tree. Imagine the walker leaning against its trunk to rest.","A teal-clad walker resting against a green tree on the right.","亻 木"),
 ("茶","chá","tea","New leaves above the picker","Two leaf tips make a grass cap. Under it, see a picker’s sloping shoulders; a woody stem spreads below.","Two tender green leaves above a tea picker’s sloped shoulders and a tea stem beneath.","艹 人"),
 ("朋","péng","friend (in 朋友)","Two moon friends","Two matching moon shapes sit side by side. Give each friend its own pair of short inside bars.","Two facing gold and blue moons of matching size sit in neighboring night windows.","月 月"),
 ("本","běn","root; volume (in 一本书)","Mark the root","Find the tree shape. The extra short line low on its trunk marks the root; compare it with the upper mark in the sapling.","A tree with its roots visible; a bright ochre marker lies across the lower trunk.","木"),
 ("一","yī","one","One footbridge","A single horizontal plank takes you across the stream. Follow it once from left to right.","One long timber plank spans a little blue stream.","一"),
 ("二","èr","two","Two cloud bands","Two horizontal bands hang over the hills: the upper band is shorter and the lower band longer.","Two parallel pale cloud ribbons in the sky, the lower one extending farther.","二"),
 ("三","sān","three","Three terrace edges","Count three horizontal terraces. The middle edge is shorter; the lowest edge stretches farthest.","Three stepped jade fields with sharply lit horizontal banks of different lengths.","三"),
 ("八","bā","eight","Eight ducks split ways","Two groups of four ducklings drift apart. Trace the two outward-sloping strokes; they do not meet at the top.","Eight ochre and cream ducklings arranged in two diverging diagonal rows of four.","八"),
 ("十","shí","ten","Cross at ten","Two straight paths cross once at the centre. Imagine meeting a friend at this crossroads at ten.","A north-south lane crosses a clay-colored path once; a single marker stands at the meeting point.","十"),
 ("上","shàng","up; above","Perch above the ledge","The long ledge is on the bottom. A post rises above it; a short perch sticks out to the right.","A small robin on the right perch of an upright post above a long stone ledge.","上"),
 ("下","xià","down; below","Drop below the eave","The long roofline is on top. A pipe hangs below it, beside a raindrop slanting down to the right.","A long teal eave with a short drain under it, and a bright falling drop to the right.","下"),
 ("天","tiān","sky; day","Sky above my arms","The big, arms-wide figure stands under one more horizontal stroke. Imagine that as the bright strip of sky overhead.","A wide-armed figure with a narrow bright band of sky above their head.","一 大"),
 ("太","tài","too; very","Too big a splash","A wide-armed figure forms the big shape. Spot the extra dot below, like a splash at their feet.","A figure stands legs apart with a bright water splash between the feet.","大"),
 ("少","shǎo","few; little","Few seeds left","Spot the three marks like the small shape at the top. A long falling sweep below catches the last few seeds.","Three seeds above a long curved brown scoop which catches them.","小"),
 ("回","huí","return","Back to the courtyard","One square sits inside a bigger square. Imagine walking around the courtyard wall and returning to the inner house.","Two square walls seen from above, with a small courtyard building enclosed inside.","囗 口"),
 ("雨","yǔ","rain","Four drops at the window","A long top line shelters the window. Four small drops fall inside, two on either side of the central upright.","Four blue drops in the two panes of a storm window beneath a broad projecting eave.","雨"),
 ("电","diàn","electricity","A cable with a hook","Imagine a battery case split by a wire. Follow the vertical stroke through the bottom and around its hook.","A warm battery case with a bright copper wire running through it and hooking right below.","电"),
 ("坐","zuò","sit","Two friends sit on the ground","Two person shapes sit above the earth. Look for the long ground line beneath both figures.","Two seated friends face each other symmetrically above the broad base of an earthen bank.","人 人 土"),
]
ENTRIES = [(ch,py,gl,t,cu,al,ch,24) for ch,py,gl,t,cu,al,parts in STUDIES]
PARTS = {r[0]:r[-1].split() for r in STUDIES}


def render(ch, old):
 im=Image.new("RGBA",(48,48)); d=ImageDraw.Draw(im)
 O="#293441"; TEAL="#365a60"; JADE="#57877a"; MINT="#9cbba0"; INK="#473446"; PLUM="#774b55"
 WINE="#a95c68"; CORAL="#e88b7e"; WOOD="#875e47"; GOLD="#d9a05d"; HONEY="#f2cc80"
 SKY="#588797"; AQUA="#8dc5bf"; CREAM="#f0dcb8"; BLUE="#344f69"; SAGE="#708d59"
 def p(coords,c): d.polygon(coords,fill=c)
 def l(coords,c,w=1): d.line(coords,fill=c,width=w)
 def r(coords,c): d.rectangle(coords,fill=c)
 def ell(coords,c):d.ellipse(coords,fill=c)
 def lozenge(x,y,s,c):p([(x-s,y),(x,y-s//2),(x+s,y),(x,y+s//2)],c)
 def take(kind,box):
  src=old(kind); alpha=src.getchannel("A"); cut=src.crop(alpha.getbbox())
  x,y,w,h=box;cut=cut.resize((w,h),Image.Resampling.NEAREST);im.alpha_composite(cut,(x,y))
 def bench(x,y,w):r((x,y,x+w,y+1),GOLD);l((x+2,y+2,x+2,y+5),WOOD,2);l((x+w-2,y+2,x+w-2,y+5),WOOD,2)
 def sprig(x,y,s=1):
  # Deliberately short upper tier, long lower tier. No leaf noise.
  pts=lambda v:[(int(x+a*s),int(y+b*s)) for a,b in v]
  l(pts([(0,0),(0,25)]),WOOD,max(1,round(3*s)))
  p(pts([(-1,8),(-7,8),(-10,5),(-7,4),(-3,5),(0,7)]),JADE)
  p(pts([(1,8),(5,6),(9,4),(10,6),(6,8)]),MINT)
  p(pts([(-1,15),(-11,15),(-17,11),(-15,9),(-9,11),(-5,13),(0,13)]),JADE)
  p(pts([(0,15),(5,13),(12,10),(17,9),(15,12),(10,15)]),SAGE)
  l(pts([(-10,25),(-5,23),(0,18),(5,23),(11,26)]),WOOD,max(1,round(2*s)))
  p(pts([(-1,3),(-3,0),(-2,-4),(1,-1),(2,2)]),MINT)
 def child():
  ell((29,12,37,20),INK);r((32,16,37,19),GOLD);r((36,16,36,16),INK)
  p([(31,20),(36,20),(39,26),(36,29),(32,27),(30,30),(27,27)],JADE)
  l((30,23,26,25,24,24),GOLD,2);l((33,28,30,36,27,36),BLUE,3);l((35,28,38,35,40,35),BLUE,3)
 def bloom(x,y):
  l((x,y,x,y+6),SAGE);p([(x,y+2),(x-3,y),(x-3,y+2),(x,y+4)],JADE)
  for a,b in [(-2,0),(2,0),(0,-2),(0,2)]:r((x+a-1,y+b-1,x+a+1,y+b+1),CORAL)
  r((x,y,x+1,y+1),HONEY)
 def gate():
  p([(3,40),(6,36),(41,36),(45,40),(41,42),(7,42)],TEAL)
  r((8,14,13,38),PLUM);r((9,14,11,36),WINE);r((8,35,14,38),GOLD)
  r((35,10,40,38),PLUM);r((36,11,38,34),WINE);r((34,35,41,38),GOLD)
  p([(13,7),(38,7),(42,10),(40,13),(15,13),(15,10)],WOOD);l((15,8,37,8),GOLD)
  p([(6,6),(9,5),(14,10),(12,13),(8,11)],GOLD)
 def eye(x,y,w,h):
  p([(x-w,y),(x-w//2,y-h),(x+3,y-h-1),(x+w,y),(x+w//2,y+h),(x-3,y+h+1)],BLUE)
  p([(x-w+3,y),(x-w//2,y-h+2),(x+3,y-h+1),(x+w-3,y),(x+w//2,y+h-2),(x-3,y+h-1)],CREAM)
  ell((x-5,y-5,x+5,y+5),JADE);r((x-1,y-3,x+1,y+3),O);r((x-3,y-3,x-2,y-2),CREAM)
 if ch=="未": lozenge(24,38,17,TEAL);sprig(24,11)
 elif ch=="妹":
  take("dancer",(1,12,24,28));lozenge(35,38,11,TEAL);sprig(35,16,.67)
 elif ch=="妈":
  take("dancer",(1,12,20,28))
  # hand-drawn pony: muzzle at the left, characteristic ear, mane, tail and hooves
  p([(20,24),(23,19),(23,14),(25,12),(27,17),(30,16),(35,22),(41,22),(44,25),(43,31),(40,32),(40,38),(37,38),(36,31),(31,31),(29,38),(25,38),(28,29),(25,24),(24,27),(20,27)],WOOD)
  p([(22,22),(25,18),(28,19),(30,22),(27,23),(24,24),(22,25)],GOLD);l((28,15,31,17,34,21),INK,3);l((43,24,45,27,44,31),INK,2);r((25,19,25,19),O);l((21,26,18,29,16,26),GOLD)
 elif ch=="好":take("dancer",(2,9,22,31));child();bloom(24,23)
 elif ch=="休":
  take("tree",(19,3,27,40));p([(5,37),(19,34),(35,37),(34,40),(9,41)],TEAL)
  ell((15,14,21,20),INK);r((17,17,21,19),GOLD)
  p([(15,20),(20,20),(24,23),(23,27),(19,26),(16,30),(10,28)],JADE)
  l((12,28,9,33,4,37),BLUE,3);l((16,29,17,36,21,36),SKY,3);l((17,22,21,25,25,23),GOLD,2)
 elif ch in ("看","目"):
  if ch=="看":
   eye(24,31,16,6)
   p([(5,24),(8,20),(19,17),(26,15),(35,14),(39,16),(37,18),(31,19),(34,20),(33,22),(24,22),(17,24),(10,27)],WOOD)
   p([(5,22),(8,18),(18,15),(27,12),(35,11),(39,12),(38,14),(31,16),(42,14),(43,16),(40,18),(29,20),(23,20),(17,23),(10,25)],GOLD)
   l((22,16,36,12),HONEY);r((3,22,9,27),TEAL)
  else:
   p([(12,5),(34,5),(36,10),(36,38),(32,42),(12,42),(10,37)],TEAL);r((15,9,31,37),SKY)
   ell((15,11,31,36),CREAM);ell((19,18,28,30),JADE);r((22,21,25,28),BLUE)
   l((14,16,31,16),GOLD,2);l((14,30,31,30),GOLD,2)
 elif ch=="门":gate()
 elif ch=="问":
  gate();take("mouth",(15,18,18,13));l((29,17,31,14),HONEY);l((31,17,33,16),HONEY)
 elif ch=="茶":
  l((24,37,24,25),WOOD,3);l((11,39,17,35,24,30,32,36,37,37),WOOD,2)
  p([(8,15),(7,10),(13,8),(20,9),(24,13),(21,15),(13,15)],SAGE)
  p([(24,13),(27,9),(34,6),(41,7),(38,11),(32,14),(27,15)],JADE)
  l((12,10,18,11,23,14,34,9),MINT)
  p([(8,29),(17,22),(24,16),(30,21),(40,29),(32,28),(24,23),(16,28)],GOLD)
  p([(14,30),(23,26),(31,30),(28,34),(18,34)],TEAL);r((21,25,25,27),WOOD)
 elif ch=="朋":
  for x,base,pale in [(4,WOOD,HONEY),(25,BLUE,AQUA)]:
   p([(x,10),(x+4,7),(x+17,7),(x+18,10),(x+18,37),(x+15,40),(x+1,39)],base)
   ell((x+2,12,x+15,33),pale);ell((x+1,11,x+11,30),base)
   l((x+3,21,x+12,21),pale);l((x+3,27,x+12,27),pale)
 elif ch=="本":
  take("tree",(5,4,38,38));l((12,34,36,34),INK,4);l((12,33,36,33),HONEY,2)
 elif ch=="一":
  p([(18,10),(32,6),(28,17),(29,24),(22,33),(25,40),(13,42),(15,33),(18,25),(16,18)],SKY);l((24,12,21,17,22,22),AQUA)
  r((4,23,43,27),WOOD);l((4,23,43,23),HONEY,2);r((6,26,7,30),WOOD);r((40,26,41,30),WOOD)
 elif ch=="二":
  p([(3,36),(12,29),(18,34),(26,31),(34,33),(41,28),(44,37),(39,40),(9,40)],TEAL)
  for x1,x2,y in [(12,35,16),(5,42,26)]:
   p([(x1,y),(x1+3,y-2),(x2-5,y-2),(x2-1,y-1),(x2,y+1),(x1+2,y+1)],AQUA);l((x1+3,y-1,x2-3,y-1),CREAM)
 elif ch=="三":
  for x1,x2,y,c in [(8,38,11,SAGE),(12,34,21,JADE),(4,43,32,TEAL)]:
   p([(x1,y),(x1+4,y-3),(x2-2,y-3),(x2,y),(x2-2,y+5),(x1+1,y+5)],c);l((x1,y,x2,y),HONEY,2)
 elif ch=="八":
  for n in range(4):
   for x,y,flip in [(20-4*n,10+7*n,-1),(27+4*n,10+7*n,1)]:
    ell((x-2,y+1,x+3,y+4),GOLD);r((x+flip-1,y-1,x+flip+1,y+1),HONEY);r((x+2*flip,y,x+2*flip,y),WOOD)
    l((x-3,y+5,x+3,y+5),SKY)
 elif ch=="十":
  p([(5,21),(20,21),(20,6),(26,6),(26,21),(42,21),(42,27),(26,27),(26,41),(20,41),(20,27),(5,27)],WOOD)
  l((4,23,43,23),GOLD,3);l((23,5,23,42),GOLD,3);r((21,21,25,25),HONEY);lozenge(32,32,4,SAGE)
 elif ch=="上":
  r((5,34,42,38),TEAL);l((5,34,42,34),MINT,2);r((19,11,23,33),WOOD);r((23,21,36,23),GOLD)
  ell((28,14,35,20),CORAL);r((33,12,36,16),WINE);r((36,14,38,14),HONEY);r((35,13,35,13),INK);l((27,17,25,15),WINE,2)
 elif ch=="下":
  p([(3,14),(10,9),(39,9),(45,14)],TEAL);r((5,14,42,17),MINT);r((22,17,25,38),SKY);r((23,18,23,35),AQUA)
  p([(29,22),(30,22),(36,29),(35,33),(32,32),(30,28)],AQUA)
 elif ch in ("天","太"):
  take("big",(5,12 if ch=="天" else 6,39,29 if ch=="天" else 32))
  if ch=="天":p([(6,10),(12,6),(36,6),(42,9),(38,10),(12,10)],SKY);l((10,8,38,8),AQUA,2)
  else:p([(23,31),(26,32),(28,36),(27,39),(23,38),(21,35)],AQUA)
 elif ch=="少":
  for x,y in [(12,16),(24,11),(34,16)]:p([(x-2,y),(x,y-3),(x+2,y-2),(x+2,y+2),(x,y+3),(x-2,y+2)],GOLD)
  p([(5,34),(13,34),(24,30),(36,21),(41,17),(43,19),(36,28),(24,36),(14,40),(8,39)],WOOD);l((7,34,15,34,25,29,40,18),HONEY,2)
 elif ch=="回":
  r((5,6,42,41),WOOD);r((8,9,39,38),TEAL);l((5,6,42,6,42,40),GOLD,2)
  r((16,17,31,30),WOOD);r((19,20,28,27),JADE);l((16,17,31,17,31,29),HONEY,2);r((10,13,13,15),SAGE)
 elif ch=="雨":
  r((7,12,40,39),BLUE);r((10,15,37,36),SKY);r((23,14,25,37),O);r((5,8,42,11),TEAL);l((5,8,42,8),MINT)
  for x,y in [(15,19),(31,19),(15,29),(31,29)]:p([(x-1,y-3),(x,y-3),(x+3,y+1),(x+2,y+3),(x,y+3),(x-1,y+1)],AQUA)
 elif ch=="电":
  r((10,11,36,34),TEAL);r((13,14,33,31),SAGE);l((10,23,36,23),MINT,2);l((23,6,23,36,25,40,36,40,39,36),WOOD,4);l((23,6,23,36,26,39,36,39,39,35),HONEY,2)
 elif ch=="坐":
  p([(4,35),(13,31),(34,31),(44,35),(40,40),(8,40)],WOOD);l((5,35,43,35),GOLD,2)
  l((24,25,24,38),GOLD,2)
  for x,orient,shirt in [(13,1,JADE),(35,-1,WINE)]:
   ell((x-3,10,x+3,17),INK);r((x-1,14,x+2,16),GOLD)
   p([(x-3,17),(x+2,17),(x+3,23),(x,26),(x-5,25)],shirt)
   l((x,24,x+5*orient,23,x+6*orient,30,x+8*orient,30),BLUE,3)
   l((x-1,20,x+2*orient,22,x+5*orient,20),GOLD,2)
 else:raise ValueError(ch)
 return im
