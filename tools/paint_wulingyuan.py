"""Original Chapter 8 raster kit, painted from integer primitives, no photo/film assets.
From project root run python tools/paint_wulingyuan.py --write (Pillow 10+).
"""
from pathlib import Path
from math import sin,cos,pi
import json,random,sys
from PIL import Image,ImageDraw
if '--write' not in sys.argv: raise SystemExit('Pass --write to replace generated Chapter 8 raster assets.')
P=Path('assets/art/props/zhangjiajie')
B=Path('assets/art/backgrounds/zhangjiajie')
T=Path('assets/art/tilesets')
for path in (P,B,T): path.mkdir(parents=True,exist_ok=True)
R=random.Random(49003)
n=R.randint
pick=R.choice
def rgb(s):
    return tuple(bytes.fromhex(s)) if isinstance(s,str) else s
def mix(a,b,k):
    return tuple(round(x+(y-x)*k) for x,y in zip(rgb(a),rgb(b)))
def canvas(w,h):
    global img,d
    img=Image.new('RGBA',(w,h))
    d=ImageDraw.Draw(img)
def save(filename,path=P):
    img.save(path/(filename+'.png'),optimize=True)
def line(x,y,u,v,c,w=1):
    d.line((x,y,u,v),rgb(c),w)
def box(x,y,w,h,c):
    if w>0 and h>0: d.rectangle((x,y,x+w-1,y+h-1),rgb(c))
def oval(x,y,rx,ry,c): d.ellipse((x-rx,y-ry,x+rx,y+ry),rgb(c))
def poly(pts,c): d.polygon(pts,rgb(c))
def cluster(x,y,r,col):
    # Uneven, shingled masses of needles, with gaps at the perimeter.
    def dab(x0,y0,k):
        rad=max(1,int(r*k))
        oval(x0,y0,rad,max(1,rad//2),col[0])
        for i in range(rad*3):
            a=n(-rad,rad)
            b=n(-rad//2,rad//2)
            if abs(a)+abs(b)>rad*1.31: continue
            j=max(0,min(len(col)-2,round((-b+.37*a+rad*.5)/rad*2+n(-1,1))))
            u=x0+a;v=y0+b
            box(u-1,v,2+n(0,rad//4),n(1,3),col[j])
            if j>0: box(u+1,v-1,n(1,3),1,col[min(len(col)-1,j+1)])
    dab(x,y,.97)
    for i in range(6):
        dab(x+n(-r,r),y+n(-r//3,r//4),.47)
leaves=['132e36','1b4740','2e6648','58904e','a4c657','e3da6d']
near=['142936','1b4041','286255','539348','86b151','c7ce60']
def pine(x,y,h,colors=leaves,trunk='283033',lean=0):
    w=max(1,h//18)
    top=x+lean
    line(x,y,x+lean//2,y-int(.58*h),trunk,w+1)
    line(x+lean//2,y-int(.58*h),top,y-h,trunk,w)
    if h>=23:line(x+w//2,y,x+lean//2+w//2,y-int(.58*h),'a07b53',max(1,w//3))
    for i in range(6):
        t=.36+i*.105
        xx=x+int(lean*t)
        a=xx+int((-1)**i*(1.02-t)*h*.72)
        b=y-int(t*h)
        line(xx,b,a,b-h//9,trunk,max(1,w//2))
        cluster(a,b-h//9,max(2,int((1.32-t)*h*.27)),colors)
    cluster(top,y-h,max(3,h//5),colors)
def hill(y,amp,col,w,h):
    edge=0
    for x in range(w):
        edge=max(-8,min(8,edge+n(-2,2)))
        a=int(y+amp*(.65*sin(x/49)+.42*sin(x/18)+.85*sin(x/118))+edge)
        box(x,a,1,h,col)
        if n(0,3)==0:oval(x,a-n(0,3),n(1,3),n(2,6),col)
def sky(w,h):
    for y in range(h):
        line(0,y,w,y,mix('528fc2','fff1cf',min(1,(y//4)*4/110)))
    for i in range(80):
        x=n(0,w);y=n(22,83)
        for j in range(12):
            dx=n(-40,40)
            r=n(4,18)
            c=pick(['d9e0d6','dde5d9','ffe7bd','ffefd2','fff9e2'])
            oval(x+dx,y+r//2,r,r//2,c)
        line(x-49,y+9,x+55,y+9,'f5e8d0')
    hill(85,18,'88aec3',w,h);hill(112,25,'6596af',w,h)
def column(x,top,base,w,light=0,trees=True):
    # A continuous fluted sandstone profile with a wider foot. Unrelated
    # stratification on each buttress keeps cliff faces distinct at camera scale.
    pal=['202c42','313a50','484559','594e56','76605f','936f5c','b58564','d59b68','efb771','ffdb92']
    pal=[mix(c,'8cb8ce',light) for c in pal]
    veg=[mix(c,'749fb2',light*.91) for c in leaves]
    H=base-top
    cols=max(8,w//6)
    seam=[n(-4,4)*.01 for _ in range(cols+1)]
    shift=[n(-10,10)*.01 for _ in range(10)]
    centers=[]
    for y in range(top,base):
        q=9*(y-top)/H
        l=shift[int(q)]*(1-q%1)+shift[int(q)+1]*(q%1)
        factor=.96+.055*sin(q*2.6)+.39*max(q-6.2,0)/2.8
        centers.append((int(x+w*l*.5),int(w*factor)))
    caps=[n(0,max(2,w//8)) for _ in range(cols)]
    for i in range(cols):
        side=((i+.5)/cols)
        shade=min(8,max(1,int(1+side*5.8+n(-1,1)+(1 if side>.52 else 0))))
        offset=n(0,7)
        crack=0
        for row,(cx,a) in enumerate(centers):
            if row<caps[i]:continue
            y=top+row
            x0=cx+int((i/cols-.5+seam[i]*.55)*a)
            x1=cx+int(((i+1)/cols-.5+seam[i+1]*.55)*a)
            gap=max(1,x1-x0+1)
            if n(0,15)==1:crack=n(-1,1)
            k=max(1,min(8,shade+crack-max(0,int(3*row/H)-1)))
            if (row+offset)%19==0 and n(1,4)<4:k=max(0,k-2)
            box(x0,y,gap,1,pal[k])
            if n(0,4):box(x0,y,1,1,pal[max(0,k-2)])
            if n(0,2):box(x1-1,y,1,1,pal[min(9,k+1)])
            if n(0,3)==0:box(x0+n(0,gap-1),y,1,1,pick([pal[max(k-1,0)],pal[min(k+1,9)]]))
    for _ in range(max(2,H*w//180)):
        row=n(w//7,min(H-1,max(H-2,w//7)))
        a,b=centers[row];xx=a+n(-b*4//10,b*4//10); yy=top+row
        wid=n(3,max(4,w//4)); xx1=min(a+b//2,xx+wid)
        line(xx,yy,xx1,yy-1,pal[1])
        if n(0,2)==0:
            line(xx+1,yy-1,xx1,yy-2,pal[7])
            line(xx,yy,xx-2,yy+n(3,13),pal[2])
        if trees and n(0,19)==0:cluster(xx,yy-2,n(3,7),veg)
    for i in range(cols):
        px=x+int((i/cols-.5)*w)
        cluster(px,top+caps[i],max(3,w//10),veg)
        if trees and n(0,3)==0:pine(px,top+caps[i],n(6,max(8,w//3)),veg,veg[0],n(-3,5))
def forest(w,base,count,high,low,palette=near):
    for i in range(count):
        xx=n(0,w); h=n(low,high)
        pine(xx,base+n(-15,2),h,palette,palette[0],n(-5,6))

canvas(1152,410);sky(1152,410)
for x in range(-10,1180,42):column(x,n(75,133),310,n(28,58),.83,False)
hill(193,24,'56859a',1152,410)
for x in range(-10,1180,54):column(x,n(99,192),337,n(36,74),.64)
hill(230,17,'396e80',1152,410)
for x in range(-45,1180,75):column(x,n(155,213),380,n(42,85),.48)
hill(314,24,'285262',1152,410)
save('distant_reserve',B)
canvas(1344,450)
for x,y,w in [(12,60,88),(110,104,72),(219,75,62),(326,120,55),(394,75,50),(500,99,68),(572,76,45),(703,125,89),(830,92,55),(912,123,52),(995,60,77),(1074,100,33),(1160,75,62),(1183,115,47),(1318,100,110)]:
    column(x,y,433,w,.22)
hill(326,38,'214458',1344,450)
forest(1344,392,245,76,32)
save('sandstone_slots',B)
canvas(1536,448)
for x,y,w in [(10,-35,220),(121,48,105),(234,103,64),(492,126,79),(657,93,61),(826,134,100),(1054,67,89),(1106,97,53),(1270,143,69),(1468,12,155)]:
    column(x,y,446,w)
hill(370,27,'173844',1536,448)
forest(1536,433,124,97,33)
save('southern_column',B)
for key,width,h,ofs in [('forest_gate',960,262,0),('ravine',1536,272,1),('four_gates',928,262,2),('bailong',960,1216,3)]:
    canvas(width,h);sky(width,h)
    for x in range(-10,width+60,38):column(x,n(57,112),h,n(31,66),.72,False)
    for x in range(-10,width+70,94):
        depth=abs(x-width*.46)/width
        if ofs==3:top=n(-41,18)
        elif ofs==1:top=n(-60,10) if x not in range(528,789) else n(45,89)
        else:top=n(76,134)-int(depth*189)
        column(x,top,h,n(91,147),.24 if ofs!=3 else .07)
    if ofs==3:
        for i in range(112):cluster(n(0,width),n(0,h-60),n(4,18),near)
    hill(h-65,10,'214e4c',width,h)
    forest(width,h-30,width//7,82,28)
    for i in range(width//6):cluster(n(0,width),h-8,n(9,32),near)
    save(key,B)

for i in range(4):
    canvas(144,160)
    oval(76,151,49,5,(9,22,26,84))
    pine(75,151,[120,99,127,113][i],leaves if i%2 else near,lean=[-11,16,4,9][i])
    save('pine_%d'%i)
for i in range(4):
    canvas(96,64)
    for j in range(14):cluster(n(18,75),n(19,52),n(6,15),leaves if i%2 else near)
    for j in range(13):
        x=n(8,87);y=n(34,56);line(x,y,x+4,y-8,'6c9b52')
        if i==1 or i==2:box(x+3,y-9,2,2,pick(['f9cf59','ffd452','fff7dc']))
    save('scrub_%d'%i)
canvas(164,176);column(80,40,176,109,.04)
for i in range(22):cluster(n(20,144),n(151,171),n(6,15),near)
save('buttress')

# Timber visitor shelter, park map, lantern arms and valley shuttle.
canvas(256,148)
box(12,136,232,10,'45414a');box(13,135,230,4,'f1ca89')
box(27,64,202,71,'542e2d');box(36,70,184,62,'bd7340')
for x in range(39,212,12):line(x,70,x,130,'754837')
for x in [41,150]:
    box(x,83,64,32,'422937');box(x+3,85,58,26,'467682')
    for k in range(9):line(x+3+6*k,109,x+15+6*k,85,'78969a')
    for k in range(4):box(x+14+15*k,84,3,30,'583439')
    box(x-4,114,72,5,'5a3631');box(x-3,114,69,2,'e9b460')
box(108,74,40,61,'352b34');box(112,81,14,52,'713f35');box(130,81,14,52,'713f35')
for k in [121,131]:box(k,101,3,3,'e6b35a')
for x in [17,219]:
    box(x,49,19,86,'432631');box(x+3,49,12,86,'994732');box(x+9,49,4,86,'cf7041')
    for y in [63,128]:box(x-3,y,25,5,'5b4033');box(x-1,y,20,2,'ebb655')
for y in range(10,65):
    x0=int(52-49*((y-10)/55)**1.4)
    for x in range(x0,256-x0):
        yy=y-int((abs(x-128)/128)**6*16)
        box(x,yy,1,1,['223544','344654','4b6270','506571','162c36'][(x+y//9)%5] if y%6 else '182b3a')
for x in range(256):
    y=int(63-(abs(x-128)/128)**6*16)
    box(x,y,1,9,'312834');box(x,y,1,2,'d8a463');box(x,y+2,1,2,'8a4c3a')
box(45,5,166,6,'26343f');box(47,5,160,2,'739098')
for x in [48,206]:box(x,1,4,10,'233743')
box(51,55,153,25,'ca975b');box(53,57,149,21,'193f42')
save('ticket_shelter')
canvas(132,89)
for x in [10,112]:box(x,36,10,53,'422e30');box(x+5,37,3,52,'b36e3e')
box(3,4,126,68,'342a31');box(6,7,120,62,'b67c4b');box(9,10,114,56,'ded5a2')
for x in range(18,120,8):oval(x,n(26,54),n(4,8),n(6,10),pick(['769064','517864','9ca368']))
d.line([(10,59),(26,48),(57,55),(90,33),(120,29)],'#3b8a9a',4)
d.line([(17,38),(26,31),(42,41),(58,30),(67,31),(95,17),(117,18)],'#a43f32',2)
for x,y in [(17,38),(58,30),(95,17)]:oval(x,y,3,3,'ede2c2');oval(x,y,2,2,'a43f32')
box(0,0,132,5,'162e36');box(2,0,128,2,'6d7c70')
save('trail_map')
canvas(122,81)
box(54,2,12,79,'392934');box(56,4,3,77,'bc8152');box(59,4,4,77,'734038')
box(1,9,119,35,'39252a');box(3,10,115,31,'ebb96c');box(5,12,111,27,'23554c')
for x in [7,112]:box(x,25,2,2,'e6c572')
save('waypost')
canvas(87,40)
for x in [7,73]:box(x,3,8,36,'382a31')
for y in [5,11,23,29]:
    box(2,y,82,6,'5b3831');box(3,y,80,2,'dda45d');box(3,y+2,80,2,'9f613c')
save('bench')
canvas(213,99)
oval(105,92,99,6,(8,14,26,107));box(3,15,205,65,'17303b');box(7,6,194,70,'17303b')
box(8,10,194,62,'f6ebbd');box(5,17,201,54,'efe2ba');box(5,62,201,17,'286c63');box(5,60,201,4,'eda443')
for x in range(12,179,26):
    box(x,19,24,33,'1d3948');box(x+1,20,22,27,'355d69')
    for i in range(4):line(x+1+i,39,x+12+i,20,'658b8b')
    box(x,30,23,2,'1b3544')
box(171,19,31,58,'182e3a')
for x in [173,187]:box(x,22,12,35,'518285')
for x in [31,141]:
    oval(x,78,15,15,'132634');oval(x,78,8,8,'8da2a4');oval(x,78,6,6,'33424a');oval(x,78,3,3,'f7e1a1')
box(198,63,8,5,'ffeb9e');box(4,55,5,5,'c74a2a')
box(48,1,73,8,'8faaa1');box(52,2,65,3,'d3dfca')
save('valley_shuttle')
canvas(32,32)
poly([(1,7),(15,15),(30,7),(30,15),(15,25),(1,15)],'582f32')
poly([(3,8),(15,16),(28,8),(28,14),(15,22),(3,14)],'ffae43')
line(4,8,15,15,'fff2af',2);line(15,15,27,8,'fff2af',2)
save('marker')
canvas(36,10);oval(18,5,17,4,(10,23,31,85));save('shadow')

# Atlas rows: 0–1 materials; 2–4 edge masks; 5 inside joints; 6 railings, marker & ford.
canvas(512,224)
for i in range(16):
    a=i*32
    pal=[['887b68','afa48a','beb396','b4af98','ddd0a9'],['524f4f','817d75','948e80','837d76','bdb099'],['79543d','a17a51','bd9161','bb8752','ebbb7c'],['25535a','346c53','437951','417151','77a858']][i//4]
    box(a,0,32,32,pal[1])
    for j in range(2):
        y=j*16;cut=[15,32,23,9][(i+j)%4]
        for x,u in [(0,cut),(cut,32)]:
            if u<=x:continue
            box(a+x,y,u-x,16,pal[0]);box(a+x,y,u-x-1,15,pick(pal[1:4]));box(a+x,y,u-x-1,1,pal[4])
    if i>=12:
        box(a,0,32,32,'204639')
        for _ in range(165):
            x=n(0,30); y=n(1,31)
            line(a+x,y,a+x+1,y-1,pick(['254844','315847','4a7149','38704a']))
    else:
        for _ in range(29):box(a+n(0,28),n(1,31),n(1,4),1,pick(pal[1:]))
    if i<4:
        box(a,32,32,32,'246a71')
        for _ in range(75):box(a+n(0,24),n(32,63),n(2,8),1,pick(['2c7977','367f7e','25626e','328387']))
        for _ in range(3):box(a+n(0,23),n(32,63),n(3,9),1,pick(['6abdb0','83c9bb']))
    elif i<8:
        box(a,32,32,32,'41434b')
        for x in range(0,32,4):
            p=pick(['57575b','625f59','484c55','3b454b','665d57'])
            box(a+x,32,3,32,p);box(a+x+1,n(33,41),2,n(3,16),'7d7466')
        for j in range(3):
            y=n(32,61);x=n(0,20)
            box(a+x,y,10,1,'282e36');box(a+x,y+1,7,1,'90816a')
    elif i<12:
        for y in range(32,64,8):
            box(a,y,32,8,'5a5352');box(a,y,32,5,pick(['b4a28a','b9ac92']));box(a,y,32,2,'e1caa2');box(a,y+5,32,1,'73655d')
        if i in (8,10):box(a,32,4,32,'483e3c');box(a,32,2,32,'a0764e')
        if i in (9,10):box(a+28,32,4,32,'483e3c');box(a+30,32,2,32,'d39b60')
    else:
        box(a,32,32,32,'34605c')
        for j in range(85):box(a+n(0,26),n(32,63),n(1,6),1,pick(['446962','3a6056','2e5148','527862']))
for row,pal in enumerate([['213542','605c50','ddd8a6'],['183340','78c0ab','cfedcb'],['132d34','496934','96a851']]):
    for mask in range(1,16):
        X=32*mask;Y=64+row*32
        for b in range(4):
            if not mask&(1<<b):continue
            for i in range(32):
                for j in range(3+n(0,2)):
                    x,y=[(i,j),(31-j,i),(i,31-j),(j,i)][b]
                    box(X+x,Y+y,1,1,pal[0 if j==0 else (2 if j==2 else 1)])
for i in range(12):
    a=i*32
    for x in range(8):
        for y in range(8-x):
            box(a+(x if i%2==0 else 31-x),160+(y if i%4<2 else 31-y),1,1,['433938','749f94','315c3a'][i//4])
for i in range(12,16):
    a=i*32;oval(a+15,178,14,10,'113b47');oval(a+15,175,14,10,'48484b');oval(a+15,173,13,9,'bbb199')
    for j in range(13):box(a+n(5,21),n(168,179),n(1,4),1,pick(['9d917c','e7d8af']))
for i in range(4):
    a=i*32
    for y in [199,211]:
        box(a,y,32,5,'342d35');box(a,y,32,2,'b36e41');box(a,y,32,1,'e8b672')
    for x in ([0] if i==0 else [25] if i==2 else [13] if i==3 else []):
        box(a+x,195,7,29,'342e34');box(a+x+2,197,4,26,'844931');box(a+x,195,7,2,'e9c991')
for i in range(4,8):
    a=i*32
    for y in range(192,224,8):
        box(a,y,32,8,'4d3430');box(a,y,32,6,pick(['9d623f','a06a47','af7952']));box(a,y,32,1,'e5a865')
        for j in range(3):box(a+n(2,18),y+3,n(3,12),1,'835336')
        for x in [3,28]:box(a+x,y+3,1,1,'27343d')
for i in range(8,12):
    a=i*32;box(a,192,32,32,'594c40')
    for j in range(4):
        box(a,192+j*8,32,1,'9b885e')
        for k in range(0,32,4):box(a+k,194+j*8,2,5,'202e33')
for i in range(12,16):
    a=i*32
    for j in range(34):
        x=n(1,29);y=n(198,222);line(a+x-1,y,a+x+1,y-n(1,5),pick(leaves))
    for j in range(i-12):box(a+n(1,29),n(199,216),2,2,'f9cc4a')
save('wulingyuan',T)
key={'columns':16,'rows':7,'tile_size':32,'spacing':0,'margins':0,'mask':'N=1 E=2 S=4 W=8; add exposed sides. Mask 0 is empty.','rows_by_index':['0–3 warm flags, 4–7 shale flags, 8–11 ochre trail, 12–15 moss','0–3 stream, 4–7 cliff, 8–11 stairs west/east/both/middle, 12–15 turf','Stone edge masks','Waterline masks','Turf border masks','Stone/stream/turf inside NW NE SW SE, 12–15 ford stones','Rail left/middle/right/post, deck, drain, bank grass']}
(T/'wulingyuan_index.json').write_text(json.dumps(key,indent=2,ensure_ascii=False)+'\n')
cells=''.join(f'{x}:{y}/0 = 0\n' for y in range(7) for x in range(16) if x or y not in [2,3,4])
Path('assets/tilesets/wulingyuan.tres').write_text(f'''[gd_resource type="TileSet" format=3]

[ext_resource type="Texture2D" path="res://assets/art/tilesets/wulingyuan.png" id="1"]

[sub_resource type="TileSetAtlasSource" id="Trails"]
texture = ExtResource("1")
texture_region_size = Vector2i(32, 32)
{cells}
[resource]
tile_size = Vector2i(32, 32)
sources/0 = SubResource("Trails")
''')
