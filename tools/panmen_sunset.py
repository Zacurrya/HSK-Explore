"""Offline, indexed Panmen props. No scene screenshots or daylight filter."""
from math import sin
from random import Random

# The horizon and the rippled river meet but are separate movable pieces.
def details(start, pack, roof, lantern, timber, foliage):
    rng = Random(8024)
    pick, rr = rng.choice, rng.randrange
    ink, wood, gold = '#211932', '#662639', '#ffac59'

    def sun_glow(d, x, y, w, h, intensity):
        for radius in range(12, 0, -1):
            a, b = w*radius//12, h*radius//12
            alpha = round(intensity*(1-radius/13)**2)
            d.ellipse((x-a, y-b, x+a, y+b), fill=(255,133,46,alpha))

    # Dusk sky, turbulent bands of sunset vapour and an offset solar disk.
    # Same fragment of sky appears between both shores from the bridge.
    d = start('sky', 0, 832, 1088, 192)
    for y in range(192):
        ramp = ['#503a67','#713c71','#943e72','#b5466b','#d95665','#e86360',
                '#f36e5f','#ff805e','#ff935f','#ffa363','#ffb567','#ffca79']
        d.line((0,y,1087,y),fill=ramp[min(y//15,len(ramp)-1)])
        if y%15 < 6:
            for i in range(50):
                x = rr(1088)
                d.line((x,y,x+rr(2,16),y),fill=ramp[max(0,y//15-1)])
    for x,y,b in [(279,126,66),(279,126,46),(279,126,29),(279,126,19)]:
        tone={66:'#ff935f',46:'#ffa459',29:'#ffbf64',19:'#ffe88b'}[b]
        d.ellipse((x-b,y-b,x+b,y+b), fill=tone)
    for _ in range(54):
        x,y=rr(-50,1100),rr(25,151)
        if abs(x-278)<90 and y>87: continue
        w=rr(40,155)
        for j in range(25):
            a=rr(-w,w)
            b=y+rr(-7,7)+round(a*(x-282)*.00012)
            d.line((x+a,b,x+a+rr(2,49),b),fill=pick(
                ['#944466','#ad4669','#c24a66','#e76467','#ff996a'] if y<78
                else ['#f3695b','#ec6864','#fc8762','#ffad62','#ffbc6e']),width=pick([1,1,3]))
    for x,y,w in [(210,137,69),(244,134,30),(291,127,36),(231,114,45),(282,106,25),(286,143,66)]:
        d.line((x,y,x+w,y),fill='#ffbe6a')
    for x,y in [(206,111),(217,116),(198,118),(538,81),(522,88),(526,79)]:
        d.line([(x-4,y-2),(x-2,y-2),(x,y),(x+2,y-2),(x+4,y-2)],fill='#5e3353')
    pack()

    d=start('pagoda',0,1024,100,150)
    # Ruiguang Pagoda has seven receding storeys and an axial bronze finial.
    d.line((50,2,50,30),fill=ink,width=2)
    for i in range(4):
        a=1+i
        d.line((50-a,7+i*4,50+a,7+i*4),fill='#6e3d50',width=3)
    for i in range(7):
        y=21+17*i
        w=14+3*i
        d.rectangle((50-w,y+6,50+w,y+27),fill='#61334a',outline=ink)
        d.rectangle((50+int(w*.37),y+6,50+w-1,y+27),fill='#bb5a41')
        for x in range(52-w,51+w,6):
            d.rectangle((x,y+12,x+2,y+19),fill=pick([gold,'#462743','#462743','#a54538']))
        d.line((48-w,y+17,52+w,y+17),fill='#2e2038',width=2)
        d.line((48-w,y+17,52+w,y+17),fill='#cc6742')
        d.polygon([(40-w,y+4),(49-w,y+7),(50-w//2,y),(50+w//2,y),
                   (51+w,y+7),(60+w,y+4),(54+w,y+10),(46-w,y+10)],fill='#39213d',outline=ink)
        d.line([(50+w//2,y),(51+w,y+6),(60+w,y+3)],fill=gold)
        for a in (42-w,58+w): d.point((a,y+9),fill='#ffda76')
    pack()

    for idx in range(2):
        d=start('bank'+str(idx),112+idx*256,1024,256,96)
        for x in range(-6,260,6):
            a=x+rr(-2,5)
            ht=rr(8,22)+round(5*sin(a*.042+idx))
            for _ in range(6):
                b=rr(2,14)
                y=73-ht+rr(-5,7)
                d.ellipse((a-b,y-b,a+b,82), fill=pick(['#9d5260','#974755','#ad5560']))
        # Tiled rooftops beyond the canal, alternating gables and eaves.
        for x,w,h in [(-8,39,21),(29,50,31),(75,49,21),(116,37,26),(148,37,19),(179,55,28),(232,45,24)]:
            h+=rr(-6,8)
            y=90-h
            d.rectangle((x,y,x+w,88),fill=pick(['#a15855','#ae6658','#bd725b']),outline='#43203a')
            for a in range(x+4,x+w-4,8):
                d.rectangle((a,y+4,a+4,y+10),fill=pick(['#582942','#66394c','#ffac5b','#ffdc7a']))
                d.line((a+2,y+4,a+2,y+10),fill='#5f3142')
            d.polygon([(x-4,y-4),(x+1,y-3),(x+7,y-10),(x+w-6,y-10),
                       (x+w-1,y-3),(x+w+4,y-4),(x+w,y+1),(x,y+1)],fill='#3e2745')
            d.line((x+6,y-10,x+w-6,y-10),fill='#f39559')
            for a in range(x+7,x+w-4,4):
                d.line((a,y-8,a-1,y-2),fill='#714057')
            for a in (x+1,x+w-1): d.line((a,y,a,87),fill='#4c263e',width=2)
        for i in range(18):
            x=rr(260)
            d.ellipse((x-11,79-rr(5,17),x+10,95),fill=pick(['#4a3044','#452b40','#614040']))
        d.rectangle((0,86,255,95),fill='#432a44')
        d.line((0,88,255,88),fill='#b7594a')
        for i in range(22):
            x=rr(250)
            d.line((x,85,x+1,86),fill=pick(['#fff080','#f4964e','#d66330']),width=2)
        pack()

    d=start('south_wall',624,1024,256,96)
    for a in range(0,256,8):
        d.rectangle((a,63,a+5,74),fill='#52233c')
        d.line((a,63,a+5,63),fill='#ec8d46')
        d.rectangle((a+1,65,a+3,67),fill=ink)
    d.rectangle((0,71,255,95),fill='#503047')
    d.line((0,71,255,71),fill='#a85545')
    for i in range(118):
        x,y=rr(256),rr(74,93,3)
        d.line((x,y,x+rr(2,9),y),fill=pick(['#754052','#38243c']))
    for x in (93,151):
        d.pieslice((x-12,72,x+12,96),180,360,fill=ink,outline='#c57a5a')
        d.rectangle((x-11,84,x+11,96),fill=ink)
        d.line((x-11,94,x+10,94),fill='#de6c44')
    for w,y in [(37,13),(43,38)]:
        d.rectangle((125-w,y+11,125+w,y+30),fill=wood,outline=ink)
        for a in range(128-w,124+w,6):
            d.rectangle((a,y+16,a+2,y+25),fill=pick(['#fc9d47','#b75343','#622139']))
        d.polygon([(112-w,y+7),(123-w,y+9),(142-w,y),(108+w,y),(127+w,y+9),
                   (138+w,y+7),(128+w,y+14),(122-w,y+14)],fill='#382238',outline=ink)
        d.line([(112-w,y+6),(123-w,y+8),(142-w,y),(108+w,y)],fill='#e77c49')
    pack()

    d=start('steps',880,1024,128,96)
    for i in range(12):
        y=i*8
        d.rectangle((0,y,127,y+7),fill=pick(['#77505a','#614459','#83545a']))
        d.rectangle((0,y,127,y+3),fill=pick(['#e19068','#d18168','#c17a64']))
        d.line((0,y,127,y),fill='#ffb66d')
        d.line((0,y+7,127,y+7),fill='#402339')
        for x in range(rr(26,51),120,48):d.line((x,y,x,y+7),fill='#7c4852')
        for j in range(8):
            x=rr(5,112)
            d.line((x,y+2,x+rr(2,9),y+2),fill='#ab645e')
    for x in (0,113):
        d.rectangle((x,0,x+14,95),fill='#452844')
        d.rectangle((x+1,0,x+11,94),fill='#ac6c5f')
        d.line((x+1,0,x+1,94),fill='#ffc06b')
        for y in (0,32,64,91):
            d.rectangle((x,y,x+14,y+4),fill='#563049')
            d.rectangle((x+1,y,x+12,y+2),fill='#ee9d65')
    pack()

    # Warm pool on stone and a compact two-ring lamp halo.
    d=start('lit_stone',624,1120,208,56)
    for i in range(7):
        w=103-i*13
        d.polygon([(104-w,0),(104+w,0),(104+w//2+27,55),(104-w//2+25,55)],
                  fill=(255,152,51,18+i*8))
    pack()
    d=start('light',832,1120,64,64)
    sun_glow(d,32,32,32,32,152)
    pack()
    d=start('lamp_trail',912,1120,48,128)
    for i in range(103):
        y=rr(126)
        x=22+round(sin(y/6)*3)+rr(-8,7)
        d.line((x,y,x+rr(1,12),y), fill=pick(['#ff6a37aa','#ffb044bf','#fff49aba','#e8503475']))
    pack()

    # A covered lane, not a land entrance through Panmen's fortifications.
    d=start('passage',0,1184,240,192)
    d.rectangle((12,49,227,177),fill='#cd8566',outline=ink,width=3)
    d.rectangle((15,55,224,67),fill='#9e4b4c')
    for x in (18,59,172,214):
        timber(d,x,54,8,120)
        d.line((x+1,66,x+1,173),fill='#df7755')
    for x in (29,184):
        d.rectangle((x,83,x+26,144),fill='#6f3042',outline=ink,width=2)
        for a in range(x+4,x+25,5):
            for b in range(87,132,7):
                d.rectangle((a,b,a+2,b+4),fill=pick(['#fff491','#ff9946','#ffa340']))
        d.rectangle((x-3,140,x+29,147),fill=wood,outline=ink)
        d.line((x-3,140,x+29,140),fill=gold)
    for w,color in [(49,ink),(47,'#d9925a'),(43,wood),(38,'#381d34'),(34,'#1f1a32')]:
        d.rectangle((120-w,68,120+w,173),fill=color)
    d.rectangle((95,112,145,167),fill='#442339')
    d.rectangle((99,118,141,167),fill='#813849')
    d.rectangle((102,123,138,167),fill='#ff9e57')
    # Under the passage, the street narrows to one more roof and lamps.
    for x in (101,112,127,135):
        y=rr(129,149)
        d.rectangle((x,y,x+7,169),fill='#6c3851')
        d.polygon([(x-1,y),(x+2,y-3),(x+6,y-3),(x+8,y)],fill='#452b40')
        for a in (x+2,x+5): d.line((a,y+2,a,y+6),fill='#ffca70')
    for x in (89,146):
        d.line((x,100,x,117),fill=wood)
        d.rectangle((x-2,113,x+2,118),fill='#ff852d',outline=wood)
        d.line((x,114,x,116),fill='#fff38a')
    for y in (75,87,97,106,114):
        w=37-(y-75)//3
        d.rectangle((120-w,y,120+w,y+5),fill='#632437',outline=ink)
        d.line((120-w,y+5,120+w,y+5),fill='#bd5940')
    for i in range(9):
        y=158+i*3
        w=20+2*i+i*i//3
        d.rectangle((120-w,y,120+w,y+2),fill='#69334a')
        d.line((120-w,y,120+w,y),fill='#eb9052')
    for x in (71,168): lantern(d,x,74)
    timber(d,16,56,210,10)
    roof(d,4,8,231,49,13,34)
    for a in (38,197):
        d.rectangle((a,7,a+6,13),fill=ink)
        d.line((a,6,a+6,6),fill=gold)
    pack()

    # Horizontally broken, warm reflections fragment behind roof shadows.
    for k in range(2):
        d=start('reflection'+str(k),256+k*320,1248,320,160)
        for i in range(1450):
            x,y=rr(304),rr(157)
            centre=154+round(sin(y*.21)*7)
            delta=abs(x-centre)
            if k==0:
                if delta>116-y*.38+rr(-25,26): continue
                t=int(delta/33.0 + y*.01 + rr(-1,2))
                colors=['#fff38aee','#ffba56dd','#ff9056c8','#f97b5aab','#e361659e','#dc686966']
            else:
                t=int(min(abs(x-j) for j in [12,65,153,209,263])*.13+y*.018+rr(0,2))
                colors=['#ffc266da','#ec774ba9','#c0564d94','#7039559f','#2a22487c','#30274a55']
            d.line((x,y,x+rr(2,20),y),fill=colors[min(5,max(0,t))],width=pick([1,1,1,2]))
        pack()

    # Character-scale wall terminations and vessels at the stair ends.
    d=start('jar',976,1120,64,88)
    d.ellipse((4,72,60,85),fill='#30213999')
    d.polygon([(10,50),(50,50),(43,77),(18,77)],fill='#773443',outline=ink,width=2)
    d.line((16,56,20,72,30,72),fill='#cd6a45',width=2)
    d.rectangle((7,45,54,55),fill=wood,outline=ink,width=2)
    d.line((9,47,51,47),fill='#ffae65')
    for x,y in ((18,33),(36,35),(28,22)):
        foliage(d,x,y,14,9,bright=1)
    for i in range(21):
        x,y=rr(13,43),rr(20,41)
        d.line((x-1,y,x+2,y),fill=pick(['#ff7c35','#ffbf6a','#ff4842']),width=2)
        d.point((x+1,y-1),fill='#fff292')
    pack()
