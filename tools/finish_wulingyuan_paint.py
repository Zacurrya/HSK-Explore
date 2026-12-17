"""Offline normalization of the original painted Wulingyuan material and prop studies.
Never called by the game. Preserves native 32px cell IDs, masks and alpha.
Run from the project root after the legacy architecture/rail atlas if rebuilding it.
"""
from collections import deque
from pathlib import Path
import json
from PIL import Image, ImageEnhance, ImageOps, ImageFilter
A=Path('assets/art/tilesets')
P=Path('assets/art/props/zhangjiajie')
S=A/'source/wulingyuan'
N=Image.Resampling.NEAREST
src=Image.open(S/'trail_materials.png').convert('RGB')
sheet=Image.open(S/'river_studies.png').convert('RGB')
assert src.size==sheet.size==(192,128)
def cell(im,c,r):return im.crop((c*64,r*64,(c+1)*64,(r+1)*64))
def tint(im,contrast,shade):
    return Image.blend(ImageEnhance.Contrast(im).enhance(contrast),Image.new('RGB',im.size,shade),.22)
def repeat(study):
    # Feather opposite margins into one shared sample. The inner painted rock
    # seams survive, without making a high-contrast grid every two world tiles.
    im=study.copy(); w,h=im.size
    for horizontal in (True,False):
        if not horizontal: im=im.transpose(Image.Transpose.TRANSPOSE); w,h=im.size
        px=im.load()
        for y in range(h):
            for i in range(5):
                a,b=px[i,y],px[w-1-i,y]; shared=tuple((x+y)//2 for x,y in zip(a,b))
                k=min(1,i/4)
                for x,c in ((i,a),(w-1-i,b)):
                    px[x,y]=tuple(round(q*k+s*(1-k)) for q,s in zip(c,shared))
        if not horizontal:im=im.transpose(Image.Transpose.TRANSPOSE)
    return im
def cutout(tile):
    # Flood only the connected pale neutral studio background. Preserve pale
    # glints internal to the rock; don't use a global white-to-alpha.
    out=tile.convert('RGBA');q=deque(); seen=set()
    for x in range(64):q.extend([(x,0),(x,63)])
    for y in range(64):q.extend([(0,y),(63,y)])
    while q:
        x,y=q.popleft()
        if not(0<=x<64 and 0<=y<64) or (x,y) in seen:continue
        seen.add((x,y));r,g,b,_=out.getpixel((x,y))
        if min(r,g,b)<166 or max(r,g,b)-min(r,g,b)>28:continue
        out.putpixel((x,y),(0,0,0,0));q.extend([(x+1,y),(x-1,y),(x,y+1),(x,y-1)])
    return out.crop(out.getbbox())
def save(im,file):
    tmp=file.with_suffix('.new');im.save(tmp,format='PNG',optimize=True);tmp.replace(file)
atlas=Image.open(A/'wulingyuan.png').convert('RGBA')
def stamp(im,u,v):
    atlas.paste(im.convert('RGBA'),(u*32,v*32))
def quadrants(im,u,v):
    im=repeat(im)
    for i in range(4):stamp(im.crop((i%2*32,i//2*32,i%2*32+32,i//2*32+32)),u+i,v)
flags=cell(src,0,0);dirt=cell(src,1,0);cliff=cell(src,2,0);stair=cell(src,0,1);water=cell(src,1,1);forest=cell(src,2,1)
def ramp(im,colors):
    lum=ImageOps.autocontrast(im.convert('L'),cutoff=1)
    colors=[tuple(bytes.fromhex(k)) for k in colors.split()]
    return Image.merge('RGB',tuple(lum.point([colors[min(len(colors)-1,i*len(colors)//256)][c] for i in range(256)]) for c in range(3)))
def close(im,span=48):
    a=(64-span)//2
    crop=im.crop((a,a,a+span,a+span))
    return Image.blend(crop,crop.filter(ImageFilter.MedianFilter(3)),.30).resize((64,64),N)
# Flat foot space is lighter than heavily shadowed vertical sandstone; four
# deliberate ramps replace the grain of the full-resolution source.
quadrants(ramp(close(flags),'6d7064 818578 929687 9fa293 aeb09e b9bba8 c5c7ae'),0,0)
quadrants(ramp(close(flags),'626c66 70796e 7c867a 889183 90998c 9aa392 a5ac9b'),4,0)
quadrants(ramp(close(dirt,56),'5c5945 71654c 867357 978366 a58d6e b39979 c1a786'),8,0)
quadrants(ramp(forest,'243c37 2a453c 365244 405b47 50644b 687255 7c805e'),12,0)
# Deep water suppresses the stone bed. Submerged detail is visible only
# beside the banks; a small number of quiet light ripples break the surface.
deep=repeat(ramp(water,'1b555b 205b60 246064 286568 2b686c 2e6b6f 337275 3c7a7d'))
shallow=repeat(ramp(water,'27595c 2f6669 366d70 3c7474 457c79 538884 609793 77aaa6'))
quadrants(deep,0,1)
for side in range(2):
    for row in range(2):
        tile=Image.new('RGB',(32,32))
        for x in range(32):
            for y in range(32):
                wet=1-(x if side==0 else 31-x)/31
                p=(side*32+x,row*32+y)
                a=deep.getpixel(p);b=shallow.getpixel(p)
                tile.putpixel((x,y),tuple(round(v+(u-v)*wet*.82) for v,u in zip(a,b)))
        stamp(tile,12+side*2+row,1)
quadrants(ramp(cliff,'253739 35413e 404c45 52594c 626553 77755f 88856c'),4,1)
# Real tread wear is irregular, but the lit nose and dark riser have to
# survive at 1x even near the cooler vertical rock.
s=repeat(ramp(stair,'3d4643 52594f 6c7163 888b79 9b9c85 b0af95 c4c0a3 d6cbaa'))
for u,side in enumerate([0,32,16,16],8):
    stamp(s.crop((side,0,side+32,64)).resize((32,32),N),u,1)
for i in range(4):
    rock=cutout(cell(sheet,i%3,0))
    if i==3:rock=ImageOps.mirror(rock)
    dims=[(31,22),(30,24),(32,21),(30,20)][i]
    tile=Image.new('RGBA',(32,32));rock=rock.resize(dims,N);tile.paste(rock,((32-dims[0])//2,5+(i%2)))
    stamp(tile,12+i,5)
# Replace painted straight concrete edging with a quiet earth-coloured seam.
for y,start,end,color in ((2,0,16,(96,96,75)),(5,0,4,(96,96,75)),(3,0,16,(85,130,121)),(5,4,8,(85,130,121))):
    for x in range(start,end):
        a=atlas.crop((x*32,y*32,x*32+32,y*32+32)).getchannel('A'); edge=Image.new('RGBA',(32,32),color);edge.putalpha(a);stamp(edge,x,y)
# Route-appropriate bank objects are separate native scene sprites, not
# decoration painted into the crossing. Their placement is editable.
for i,(name,width) in enumerate([('stream_fern_cobbles',53),('stream_exposed_roots',74),('stream_pine_ledge',83)]):
    sprite=cutout(cell(sheet,i,1))
    sprite=sprite.resize((width,round(width*sprite.height/sprite.width)),N)
    save(sprite,P/(name+'.png'))
save(atlas,A/'wulingyuan.png')

# Preserve the coordinate key when this runs immediately after the legacy
# fixture recipe (which writes its original material descriptions).
key_file=A/'wulingyuan_index.json'
key=json.loads(key_file.read_text())
key['rows_by_index'][0]='0–3 sun-worn flags, 4–7 shaded flags, 8–11 earth and gravel, 12–15 forest floor (2×2 studies: x%2+2*(y%2))'
key['rows_by_index'][1]='0–3 deep creek, 4–7 vertical non-walkable sandstone, 8–11 cut stone steps, 12–13 left shallows / 14–15 right shallows (y parity)'
key['rows_by_index'][5]='Stone/stream/turf concave corners NW NE SW SE, 12–15 four irregular painted ford stones'
key['source']='source/wulingyuan: original indexed concept swatches, normalized by tools/finish_wulingyuan_paint.py; 32 px nearest, no margin/spacing'
key_file.write_text(json.dumps(key,ensure_ascii=False,indent=2)+'\n')
