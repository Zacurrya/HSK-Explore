"""Second set of original thumbnail plates. A repeated landmark represents a
genuinely repeated written shape; every composition has its own story.
Coordinates are on the same 48px grid as the first plates.
"""
from PIL import Image, ImageDraw

# char | taught reading | gloss | title | cue | nonvisual description | anchors
ROWS="""什|shén|what (in 什么)|A traveller at a crossroads|The narrow person stands to the left of a cross. At the crossroads, imagine asking: what now?|A teal traveller stands to the left of two ochre intersecting lanes.|亻 十
们|men|plural ending for people|Friends at the gate|The narrow person shape stands on the left of a gate. Imagine the group going in together.|A small traveller and a shorter companion wait on the left; the red gate fills the right.|亻 门
吗|ma|yes/no question particle|Ask the pony|A mouth, not a woman, sits on the left of the horse shape. Imagine asking the pony a yes-or-no question.|A coral mouth calls to a chestnut pony facing it on the right.|口 马
名|míng|name|Call a name at dusk|The evening shape sits above a mouth. Imagine calling a friend’s name as night falls.|A small crescent hangs above an open mouth; two bright marks suggest calling.|夕 口
多|duō|many; much|Not just one evening|Spot an evening shape twice, one above the other. Imagine counting many evenings while travelling.|Two small crescent moons repeat in diagonal night windows, one above the other.|夕 夕
听|tīng|listen|Hear the chop|A mouth sits on the left, an axe shape on the right. Listen for the warning call as the blade taps the stump.|An open mouth calls on the left; a tilted axe rests on a cut stump to its right.|口 斤
吃|chī|eat|Eat the last twist of noodles|Find the little mouth on the left. Trace the long bent hook low on the right like the last noodle curling into a bowl.|A coral mouth beside yellow noodles, with one long hooked strand just above the bowl.|口 乞
叫|jiào|call; be called|Call across the gatepost|Find the mouth on the left. Its call travels up the tall right-hand stroke, like a post with a bent latch against it.|A small mouth sends a call towards a tall timber post with a bent latch.|口 丩
钟|zhōng|clock; bell|A bell struck in the middle|Metal is the narrow shape on the left. The middle shape at the right is a line through a box: imagine the clapper striking the centre.|Three bright metal ridges beside a bronze clock bell with a centred clapper.|钅 中
钱|qián|money|Coins on a hook|The left shape signals metal. Imagine coins slipping along the two short bars and onto the long slanting hook on the right.|Stacked metal ridges sit to the left of two rows of gold coins above a bent hook.|钅 戋
时|shí|time (in 小时)|A hand marks time|The sun shape stands on the left, a measure on the right. Imagine noting where a sundial’s shadow touches the little measuring mark.|A gold sun in a square frame next to a slim sundial stake and its short tick mark.|日 寸
星|xīng|star|A star is born|The sun shape sits up top. Under it, see a tiny shoot rising through its ground line; imagine a new star being born.|A gold star inside a sunlit window above a green shoot on a soil line.|日 生
字|zì|written character|A child writes indoors|A roof shelters a child. Imagine that child using a brush to write their very first character.|A tiled roof above a seated child writing with a small brush.|宀 子
学|xué|learn; study|The learner below the roof|The child stays at the bottom. Three short marks sit above the cover: imagine three glints of discovery in the classroom.|A child with a brush under a roof, with three separate glints above the top.|⺍ 冖 子
家|jiā|home; family|Shelter under one roof|The roof covers a pig shape. Imagine a little pig sheltering indoors; notice its bent back and spreading feet beneath the roof.|A tiled roof above a compact brown pig with a snout, tail and splayed feet.|宀 豕
果|guǒ|fruit (in 水果)|Fruit in the crown|A square divided into four sits above a tree-like trunk. Picture a loaded fruit crate balanced among the branches.|A four-compartment crate with round fruit above an upright trunk and spreading roots.|田 木
里|lǐ|inside|Inside the fields|The field grid is at the top, the broad ground strokes below. Imagine stepping inside the little field boundary.|A four-part green field seen from above, seated on a pair of ochre earth layers.|田 土
杯|bēi|cup|A cup in the tree|The tree shape is on the left; the right starts with a long bar. Imagine a cup hanging from that bar by its handle.|A slim tree on the left, a bright cup suspended from a long rail on the right.|木 不
机|jī|machine (in 飞机)|A machine on its stand|A tree shape sits beside a low, bent stand shape. Imagine a small workshop machine perched on that wooden stand.|A slim tree beside a simple geared machine on a curved wooden two-legged stand.|木 几
椅|yǐ|chair (in 椅子)|A chair under the big canopy|Wood is on the left. On the right a big, arms-wide shape sits over a little box and hook; imagine a chair under that canopy.|A tree beside a chair with a long hooked back beneath a wide sloping canopy.|木 奇
桌|zhuō|table|Tabletop above the wooden legs|A short upright mark pins the upper square to the timber shape below. Imagine setting a tray on a wooden table with splayed feet.|A raised tray with a little vertical handle above a wooden top and two angled table legs.|木
猫|māo|cat|Cat in the field|The narrow animal shape springs up at the left. On the right, grass grows over a field; imagine a cat prowling there.|A dark cat springs beside a four-part green field topped by blades of grass.|犭 苗
狗|gǒu|dog|The dog and the curling lead|The narrow animal shape is at left. On the right, a hooked stroke curls around a little box, like a lead around a dog treat.|A small dog looks at a square biscuit beneath a long hooked red lead.|犭 句
米|mǐ|rice|Rice bursting from a stalk|Notice the two little upper marks above the cross-stem and the lower sloping strokes. Imagine grains bursting off a stalk of rice.|Two gold grains float over a central rice stalk whose lower stems spread left and right.|米
汉|hàn|Chinese (in 汉语)|A hand by the water|Three drops sit at the left; the crossed shape sits on the right. Imagine a hand practising writing beside a stream.|Three blue droplets beside a brush hand drawing two crossed strokes on a bank.|氵 又
几|jǐ|how many; a few|How many fit on this stand?|Two long legs support a low top. Follow the right leg down and out around its hook; imagine counting what fits on the stool.|A low wooden stand with a bent right foot and three little objects resting on top.|几
见|jiàn|see; meet|Walk out to see|An open-bottom frame sits above two spreading feet. Imagine legs emerging from a viewing booth to see a friend.|A jade viewing booth with an open lower edge above two feet stepping out.|见
工|gōng|work (in 工作)|Hold the beam steady|Two long bars are joined by one central upright. Imagine a worker testing an upright steel beam.|A clean teal I-beam, a warm bolt at its middle, and a plumb line beside it.|工
开|kāi|open|Open the shutters|Two horizontal rails sit across the two upright strokes. Imagine a pair of shutters swinging open under the upper rail.|Two shutters stand open beneath two horizontal wooden rails, one upright edge tilted slightly.|开
车|chē|vehicle|Axle through the cart|A long upright stroke passes through the horizontal bars. Imagine the axle running through a little cart seen from above.|A cart with a central gold shaft crossing a long teal axle and trim side wheels.|车
田|tián|field|Four paddy plots|One horizontal and one vertical line divide the outside square into four. Picture four green rice plots with paths between them.|Four square paddy plots separated by two narrow intersecting paths.|田
子|zǐ|child (also neutral zi in many words)|The child reaches out|The top bends over, the long stem hooks, and a horizontal stroke crosses it. Imagine a child reaching both arms out.|A child with arms held across, a bent topknot and one curved foot, beside a low step.|子
友|yǒu|friend|Take a friend’s hand|Follow the sloping upper stroke down toward the crossed shape below. Picture two hands meeting to help a friend up.|A teal-sleeved hand reaches down to a rose-sleeved hand from below; their wrists cross.|又
爸|bà|dad|Dad’s suitcase clasp|The father shape is at the top. Under its crossed strokes find the curved ending of the bottom shape, like the clasp Dad is fastening.|Two crossed arms above a travelling case with a bent gold clasp at its base.|父 巴
姐|jiě|older sister|My sister’s shelf|A woman stands on the left. On the right, notice the horizontal shelf-like bars over their long base; she is stacking books there.|A rose-coated person beside a stepped shelf with two clearly separated rows of books.|女 且
住|zhù|live; stay|The guest has arrived|The person shape comes first. On the right, spot the little dot above the post and three bars; imagine a lamp marking a place to stay.|A traveller at left beside an inn sign made of a lit cap, upright post and three rails.|亻 主
""".strip().splitlines()
RAW=[line.split("|") for line in ROWS]
ENTRIES=[(ch,py,gl,t,cu,al,ch,24) for ch,py,gl,t,cu,al,parts in RAW]
PARTS={r[0]:r[-1].split() for r in RAW}

def render(ch,old,first):
 im=Image.new("RGBA",(48,48));d=ImageDraw.Draw(im)
 ink="#283440";wood="#805845";gold="#d6a15d";cream="#f3ce8b";moss="#769360";sage="#9bb578";jade="#518575";teal="#315761";blue="#416783";aqua="#86bcb4";plum="#804c61";rose="#cd7780";sky="#6592a7";dark="#433849"
 def p(x,c):d.polygon(x,c)
 def l(x,c,w=1):d.line(x,c,w)
 def r(x,c):d.rectangle(x,c)
 def e(x,c):d.ellipse(x,c)
 def crop(s,x,y,w,h):
  box=s.getchannel("A").getbbox()
  im.alpha_composite(s.crop(box).resize((w,h),Image.Resampling.NEAREST),(x,y))
 def oldpic(k,x,y,w,h):crop(old(k),x,y,w,h)
 def prev(c,x,y,w,h):crop(first(c,old),x,y,w,h)
 def ground(x=4,y=36,w=40):p([(x,y+2),(x+5,y-1),(x+w-5,y-2),(x+w,y+1),(x+w-3,y+4),(x+6,y+5)],teal)
 def branch(x,y):p([(x,y),(x-6,y-1),(x-9,y-5),(x-7,y-6),(x-3,y-4)],moss);p([(x,y),(x+3,y-5),(x+8,y-6),(x+6,y-2)],sage)
 def rays(x,y):l((x,y,x+3,y-2),cream);l((x+1,y+3,x+5,y+2),gold)
 def roof(x=5,y=8,w=38):
  p([(x,y+8),(x+6,y+6),(x+w//2,y),(x+w-7,y+6),(x+w,y+8),(x+w-3,y+10),(x+3,y+10)],teal)
  l((x+2,y+8,x+w//2,y+2,x+w-2,y+8),aqua,2);r((x+w//2-1,y-3,x+w//2+1,y),gold)
 def moon(x,y,s=9):
  # original little moon is inset against dark violet to preserve its crescent.
  p([(x-s-2,y-s+1),(x-s+2,y-s-2),(x+s,y-s-1),(x+s+2,y+s),(x-s+1,y+s+2)],dark)
  e((x-s,y-s,x+s,y+s),cream);e((x-s-1,y-s-1,x+s-4,y+s-4),dark);r((x+s-1,y-s+1,x+s,y-s+2),gold)
 def field(x,y,w,h):
  r((x,y,x+w,y+h),wood);r((x+2,y+2,x+w-2,y+h-2),jade);l((x+w//2,y+1,x+w//2,y+h-1),sage,2);l((x+1,y+h//2,x+w-1,y+h//2),sage,2)
 def kid(x,y):
  e((x-4,y-7,x+4,y+1),dark);r((x-2,y-3,x+3,y),gold);r((x+2,y-3,x+2,y-3),ink)
  p([(x-4,y+1),(x+2,y+1),(x+5,y+7),(x+3,y+10),(x-5,y+9)],jade)
  l((x+2,y+4,x+4,y+6,x+8,y+3),gold,2);l((x-3,y+9,x-6,y+14,x-9,y+14),blue,3);l((x+2,y+9,x+6,y+13,x+9,y+13),blue,3)
 def silver():
  p([(4,17),(10,8),(13,9),(11,13),(18,13),(18,16),(9,16),(6,20)],aqua)
  l((7,22,17,22),sky,2);l((5,27,17,27),aqua,2);l((11,18,11,37,17,33),sky,3)
 def pony(x,y):
  # compact, left-facing pony, distinct from the person with it in 妈
  for xx in [x+5,x+12]:l((xx,y+11,xx-1,y+20,xx+1,y+20),wood,3)
  p([(x-6,y+4),(x-3,y-2),(x-2,y-8),(x+1,y-5),(x+3,y-5),(x+6,y),(x+14,y+1),(x+17,y+5),(x+16,y+12),(x+5,y+13),(x,y+8),(x-2,y+6),(x-5,y+7)],wood)
  p([(x-4,y+3),(x-2,y-1),(x+1,y-3),(x+3,y),(x,y+3),(x-2,y+4)],gold);l((x+2,y-6,x+5,y-3,x+8,y),dark,2);l((x+15,y+2,x+19,y+6,x+18,y+10),dark,3);r((x,y-1,x,y-1),ink)
 def hand(x,y,facing=1):
  pts=lambda P:[(x+a*facing,y+b) for a,b in P]
  p(pts([(-7,8),(-6,2),(-3,0),(-1,-6),(1,-6),(1,-1),(4,-7),(6,-6),(4,0),(8,-4),(9,-2),(5,5),(0,8),(-2,11)]),gold)
  l(pts([(0,2),(3,0),(5,-2)]),cream,1);p(pts([(-8,6),(-4,9),(-5,13),(-11,10)]),jade)
 if ch=="什":oldpic("person_side",3,8,16,33);prev("十",21,10,24,28)
 elif ch=="们":oldpic("walker",1,13,17,26);oldpic("walker",9,19,14,20);prev("门",23,6,23,33)
 elif ch=="吗":oldpic("mouth",3,17,16,15);pony(26,18);rays(16,14)
 elif ch=="名":moon(27,13,8);oldpic("mouth",9,25,29,16);rays(36,27)
 elif ch=="多":moon(27,13,8);moon(21,32,9);r((12,11,12,12),aqua);r((36,34,36,35),aqua)
 elif ch=="听":
  oldpic("mouth",2,20,17,13);ground(24,35,18);r((28,29,37,35),wood);l((26,16,37,32),gold,3)
  p([(23,11),(29,11),(34,17),(32,20),(28,20),(24,17),(21,15)],blue);l((22,15,27,19,31,20),aqua,2);rays(36,25)
 elif ch=="吃":
  oldpic("mouth",2,18,16,14);p([(23,28),(43,28),(40,34),(36,37),(29,37),(25,33)],plum);l((22,28,43,28),rose,2)
  for n in [0,4,8]:l((25+n,14,31+n,15,27+n,21,25+n,24,27+n,26,30+n,25),cream,2)
  l((24,12,41,9),wood,2);l((25,13,42,12),gold)
 elif ch=="叫":
  oldpic("mouth",2,18,18,14);r((37,6,40,39),wood);l((39,7,39,36),gold);l((24,16,24,28,35,24),jade,3);rays(18,16)
 elif ch=="钟":
  silver();p([(20,30),(24,27),(25,19),(28,14),(32,12),(37,14),(40,20),(40,27),(44,30),(44,32),(20,32)],gold)
  l((21,30,42,30),cream,2);l((32,14,32,34),wood,2);e((29,32,35,37),gold);r((30,11,34,12),cream)
 elif ch=="钱":
  silver();l((22,19,37,16),cream,2);l((20,25,40,22),gold,2);l((29,9,31,20,36,30,41,35,43,31),wood,3)
  for x,y in [(25,17),(34,15),(23,23),(37,21),(34,32)]:e((x-2,y-2,x+2,y+2),gold);r((x,y,x,y),wood)
 elif ch=="时":
  oldpic("sun",2,12,19,27);ground(23,33,20);p([(27,30),(35,14),(36,30)],gold);l((29,31,41,32),sky,2);r((25,25,27,26),cream);l((23,19,42,19),jade)
 elif ch=="星":
  oldpic("sun",12,3,25,18);p([(24,6),(25,9),(29,9),(26,11),(27,14),(24,12),(21,14),(22,11),(19,9),(23,9)],cream)
  ground(6,37,36);l((24,39,24,23),wood,2);branch(24,29);l((14,33,34,33),sage,2)
 elif ch in ("字","学"):
  roof(5,13 if ch=="学" else 8,37);kid(24,26);l((29,29,33,23),wood,2);r((32,34,40,36),cream)
  if ch=="学":
   for x,y in [(14,8),(22,7),(32,7)]:l((x,y,x+(2 if x<30 else -2),y+4),aqua,2)
 elif ch=="家":
  roof();p([(9,29),(12,23),(19,21),(30,21),(34,25),(38,26),(39,29),(34,31),(31,33),(31,37),(28,37),(27,33),(17,34),(15,38),(12,37),(13,32)],wood)
  p([(27,24),(29,19),(32,22),(32,25)],gold);r((32,26,33,26),ink);r((36,27,39,29),rose);l((11,26,8,26,7,24,9,22),gold)
 elif ch=="果":
  l((24,20,24,41),wood,4);l((11,38,18,32,24,28,32,33,39,37),wood,3);field(11,6,26,19)
  for x,y in [(17,11),(30,11),(17,20),(30,20)]:e((x-2,y-2,x+2,y+2),rose);r((x,y-4,x,y-2),sage)
 elif ch=="里":field(10,6,28,23);r((8,32,40,35),wood);r((4,39,44,41),gold);l((24,25,24,40),gold,2)
 elif ch=="杯":
  oldpic("tree",2,9,19,33);l((21,11,41,11),wood,3);l((33,12,33,17),gold);p([(24,18),(38,18),(37,30),(33,34),(28,33),(25,30)],jade)
  l((38,20,42,20,43,24,40,28,37,28),aqua,2);l((25,18,37,18),cream)
 elif ch=="机":
  oldpic("tree",2,9,19,32);l((24,36,26,22,36,22,38,36,43,36),wood,3);e((23,12,37,25),sky);e((27,16,33,21),teal)
  for x,y in [(30,11),(36,14),(38,19),(24,21),(23,15)]:r((x-1,y-1,x+1,y+1),aqua)
 elif ch=="椅":
  oldpic("tree",1,8,18,33);p([(20,17),(29,9),(32,6),(35,11),(43,16),(40,17),(32,13),(24,18)],gold);l((22,10,41,10),gold,2)
  l((23,24,37,24,37,18),jade,3);l((24,25,24,37),wood,3);l((38,19,38,38,34,38),wood,3)
 elif ch=="桌":
  ground();l((17,29,11,38),wood,3);l((32,29,38,38),wood,3);r((8,25,39,29),gold);r((15,15,33,23),teal)
  l((15,15,33,15,33,23),aqua,2);l((24,8,24,15),wood,2);l((24,10,32,10),cream)
 elif ch in ("猫","狗"):
  if ch=="猫":
   # Raised tail plus triangular ears must read even on the dark card.
   p([(5,18),(5,11),(9,14),(13,10),(14,17),(12,21),(15,25),(15,32),(12,38),(8,38),(10,31),(7,29),(5,31),(2,30),(2,26),(6,24),(8,22)],"#65596b")
   l((8,26,4,23,3,18,4,15),rose,2);l((7,13,9,15,12,13),gold);r((11,16,11,16),cream)
   field(22,22,21,16);branch(31,18);l((22,16,42,16),sage,2)
  else:
   # Floppy ear, projecting muzzle, curved wagging tail rather than a recoloured cat.
   p([(3,16),(5,13),(10,12),(13,15),(14,17),(18,18),(18,21),(14,23),(12,23),(12,27),(14,32),(13,38),(10,38),(9,31),(7,36),(4,36),(5,28),(6,24),(4,23)],gold)
   p([(4,15),(7,13),(8,17),(7,22),(4,21)],wood);r((12,16,13,17),ink);r((17,18,18,19),ink)
   l((7,27,4,26,2,22),gold,2);l((7,23,12,24),plum,2)
   l((22,17,25,12,38,12,42,15,41,32,39,36,35,37),rose,3);r((25,23,33,30),gold);l((25,23,33,23),cream);r((28,26,30,27),wood)
 elif ch=="米":
  ground(9,36,31);l((24,9,24,39),wood,2);l((10,23,38,23),gold,2);l((11,36,23,25,36,36),gold,2)
  for x,y,sgn in [(16,14,1),(32,14,-1),(13,32,-1),(35,32,1)]:
   p([(x,y-4),(x+3*sgn,y-2),(x+3*sgn,y+2),(x+sgn,y+4),(x-sgn,y+2)],cream)
 elif ch=="汉":
  oldpic("water_side",2,8,14,31);hand(31,18);l((23,29,39,39),gold,3);l((38,28,32,34,23,39),wood,3)
 elif ch=="几":
  ground(6,37,36);l((11,36,16,16,32,16,33,35,36,37,41,36),wood,4);l((16,17,31,17),gold,2)
  for x in [17,24,31]:e((x-2,11,x+2,15),sage if x==24 else gold)
 elif ch=="见":
  p([(8,8),(39,8),(39,27),(35,27),(35,13),(13,13),(13,27),(8,27)],teal);l((10,9,38,9),aqua,2)
  l((22,16,20,27,14,34,8,37),sky,3);l((26,19,26,33,30,37,39,37,41,33),gold,3)
 elif ch=="工":
  r((7,9,39,14),blue);r((21,13,26,36),sky);r((4,35,42,40),teal);l((8,10,38,10),aqua,2);l((5,36,41,36),aqua)
  l((34,16,34,30),gold);p([(32,30),(36,30),(34,34)],gold)
 elif ch=="开":
  r((6,8,41,11),jade);r((4,18,43,21),teal);p([(9,16),(17,13),(16,33),(10,38)],wood);p([(31,12),(38,16),(38,38),(31,33)],gold)
  l((16,14,15,34,9,39),aqua,2);l((31,13,31,37),aqua,2)
 elif ch=="车":
  r((11,14,37,32),wood);r((15,16,33,28),jade);l((24,7,24,41),gold,3);l((6,28,42,28),aqua,2)
  for x in [7,39]:r((x-2,23,x+2,32),ink);l((x-1,23,x-1,31),sky)
 elif ch=="田":field(5,6,37,35)
 elif ch=="子":
  kid(23,24);l((6,27,16,25),gold,2);l((29,25,39,24),gold,2);e((19,13,24,19),dark);l((20,14,23,14),plum);r((8,39,36,41),teal)
 elif ch=="友":
  hand(29,15);p([(4,34),(10,27),(13,27),(16,31),(10,38)],plum);p([(11,27),(17,23),(22,19),(24,20),(20,24),(26,21),(28,22),(21,28),(17,31),(14,32)],gold)
  l((7,10,36,10),jade,2);l((23,8,20,17,13,24),sky,2)
 elif ch=="爸":
  l((11,14,18,9,29,19),jade,4);l((36,14,30,9,18,19),plum,4);l((23,14,29,19),gold,3);l((24,15,18,19),gold,3);r((11,23,37,38),wood);r((14,25,34,35),teal);l((20,25,27,25,27,29,23,29,23,34,34,34),cream,2)
 elif ch=="姐":
  oldpic("dancer",2,10,20,30);r((24,13,41,35),wood);r((27,15,38,33),teal)
  for y in [21,28]:l((25,y,40,y),gold,2);r((28,y-3,34,y-1),rose)
  l((21,36,44,36),cream,2)
 elif ch=="住":
  oldpic("person_side",1,10,16,31);l((32,13,32,38),wood,3)
  for x1,x2,y in [(23,40,15),(25,39,25),(20,44,36)]:l((x1,y,x2,y),gold,2)
  p([(29,8),(30,5),(33,6),(35,10),(32,11)],cream)
 else:raise ValueError(ch)
 return im
