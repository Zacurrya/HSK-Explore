"""Explicit editor-side touch-up of the saved Pingjiang boat reach.

Edit only this lesson’s water/near-bank surface, never recreate its authored
houses, willow order, far-bank coping or hand-placed transforms.
"""
from pathlib import Path
import base64
import math
import re
import struct

from PIL import Image, ImageDraw

OUT = Path(__file__).resolve().parents[1] / 'scenes/chapter_03_suzhou/parts/pingjiang_lesson_reach.tscn'
ART = OUT.parents[3] / 'assets/art'
TILES = ART.parent / 'tilesets'
PAINT = ART/'props/pingjiang.png'
houses, willows = [], []

# The active quay has three far landing cutouts. The first near inlet is
# east of the arch instead of cutting into its granite support.
far_inlets = [(17,21), (35,39), (53,58)]
near_inlets = [(29,33), (44,48)]
far_cut = {i for a,b in far_inlets for i in range(a,b)}
near_cut = {i for a,b in near_inlets for i in range(a,b)}

def repaint_layers(scene):
    def replace_cells(name, change):
        nonlocal scene
        pat=rf'(\[node name="{name}" type="TileMapLayer"[^\n]*\]\n(?:[^\n]*\n)*?tile_map_data = PackedByteArray\(")([^"]+)'
        m=re.search(pat,scene); assert m, name
        old=base64.b64decode(m[2]); assert old[:2]==bytes(2)
        cells={tuple(t[:2]):tuple(t[2:]) for t in struct.iter_unpack('<6h',old[2:])}
        change(cells)
        b=base64.b64encode(bytes(2)+b''.join(struct.pack('<6h',*pos,*tile) for pos,tile in cells.items())).decode()
        scene=scene[:m.start(2)]+b+scene[m.end(2):]
    def ripples(cells):
        for x,y in cells: cells[x,y]=(0,x%16,y%8,0)
    def openings(cells):
        for x in range(25,29): cells.pop((x,9),None)
        for x in range(29,33): cells.setdefault((x,9),(0,0,0,0))
        ripples(cells)
    def near_bank(cells):
        for x in range(29,33): cells.pop((x,9),None)
        for x in range(25,29): cells.setdefault((x,9),(0,4+x%2,2,0))
    def near_returns(cells):
        cells.pop((24,9),None); cells.pop((29,9),None)
        cells[28,9]=(0,6,3,0); cells[33,9]=(0,7,3,0)
        for x in range(25,29): cells.pop((x,10),None)
        for x in range(29,33): cells.setdefault((x,10),(0,4,4,0))
    for name, action in [('River',ripples),('OpenFarLandings',openings),
                         ('NearGraniteBank',near_bank),('LandingsAndReturns',near_returns)]:
        replace_cells(name,action)
    if 'id="Lighting"' not in scene:
        scene=re.sub(r'\[ext_resource type="TileSet" [^\n]+ id="Water"\]',
           '[ext_resource type="TileSet" path="res://assets/tilesets/pingjiang_reach_water.tres" id="Water"]'
           '\n[ext_resource type="Texture2D" path="res://assets/art/props/suzhou/pingjiang/reach_lighting.png" id="Lighting"]',scene,count=1)
        i=scene.index('[node name="FarGraniteBank"')
        scene=scene[:i]+('[node name="WaterAndLandingLight" type="Sprite2D" parent="."]\n'
            'position = Vector2(-384, 0)\ncentered = false\ntexture = ExtResource("Lighting")\n\n')+scene[i:]
    return scene

def capture_facades(scene):
    paint=Image.open(PAINT).convert('RGBA')
    def parse(data, key, size):
        match=re.search(rf'^{key} = Vector{size}i?\(([^)]+)\)',data,re.M)
        return tuple(map(float,match[1].split(','))) if match else ()
    for node in scene.split('[node name="')[1:]:
        if not node.startswith(('FarHouse','PaintedWillow')): continue
        x,y=parse(node,'position',2) or (0,0)
        sx,sy=parse(node,'scale',2) or (1,1)
        rx=re.search(r'region_rect = Rect2\(([^)]+)\)',node)
        a,b,w,h=(int(float(v)) for v in rx[1].split(','))
        im=paint.crop((a,b,a+w,b+h)).resize((round(w*sx),round(h*sy)),Image.Resampling.NEAREST)
        if 'flip_h = true' in node: im=im.transpose(Image.Transpose.FLIP_LEFT_RIGHT)
        (willows if node.startswith('PaintedWillow') else houses).append((round(x),round(y),im))

def bake_lighting():
    # Octave-width world strip. This is authored scene lighting, not a panorama
    # replacing the tilemap. Rastering is editor-only so it remains stationary
    # against stones and the same CanalRide scrolling node as the open water.
    x0=-384
    w,h=3072,320
    # Rasterize only the far-bank props that are actually in this scene, then
    # mirror their actual colour under the water line with 1 px broken bands.
    # Nothing from the far skyline or foreign source photos gets baked in.
    facades=Image.new('RGBA',(w,160)); dark=Image.new('RGBA',(w,160))
    for x,y,im in houses:facades.alpha_composite(im,(x-x0,y))
    for x,y,im in willows:dark.alpha_composite(im,(x-x0,y))
    overlay=Image.new('RGBA',(w,h)); pix=overlay.load()
    src=facades.load(); shrubs=dark.load()
    far=set(far_cut); near=set(near_cut)
    for y in range(64,320):
        house_y=round(130-(y-132)*1.34)
        willow_y=round(110-(y-132)*.92)
        drift=round(3*math.sin(y*.57)+1.8*math.sin(y*1.13))
        for i in range(w):
            x=i+x0; gx=x//32
            if (y<96 and gx not in far) or (y>=288 and gx not in near): continue
            edge_y=68 if gx in far else 141
            inland_y=313 if gx in near else 277
            # Reflection color separated from the artwork itself; centre keeps
            # space for the game’s fish, oar wakes and directions.
            wet=max(0.,18-(y-edge_y))/18. if y>=edge_y else 0.
            back=max(0.,15-(inland_y-y))/15. if y<=inland_y else 0.
            under=max((
                max(0.,min(1.,(60-abs(x-u))/16))* math.sin(math.pi*(y-103)/185)**2
                for u in (790,1328)
            ),default=0.) if 103<y<288 else 0.
            if y>=132 and 0<=house_y<160:
                cx=max(0,min(w-1,i+drift+round(3*math.sin(x*.06+y*.11))))
                r,g,b,a=src[cx,house_y]
                if 0<=willow_y<160 and (plant:=shrubs[cx,willow_y])[3]>130:
                    r,g,b,a=plant
                fade=max(0.,1-(y-132)/112.)
                band=.35+.65*max(0.,math.sin(y*1.71+x*.014))
                if a>128:
                    # Clip the real facade palette to local reflected gradients.
                    ref=tuple(int(55+.39*c) for c in (r,g,b))
                    if r>g*1.37: ref=(112,112,79)
                    pix[i,y]=(*ref,round(86*fade*band))
            shade=min(110,int(65*wet+43*back+46*under))
            if shade:
                col=pix[i,y]
                a=shade+col[3]*(255-shade)/255
                c=tuple(round((v*shade+o*col[3]*(255-shade)/255)/a) for v,o in zip((30,65,66),col))
                pix[i,y]=(*c,round(a))
    # Each bridge terminates into the canal coping, not into open water.
    # Keep a low apron immediately behind each solid bridge foot. The 3D
    # bridge and existing TileMap quay remain above this 2D masonry course.
    d=ImageDraw.Draw(overlay)
    for center, y in ((790,272),(1328,263)):
        left=center-x0-55; right=center-x0+55
        d.rectangle((left,y,right,293),fill=(104,113,102,255))
        for row in range(y,291,7):
            d.line((left,row,right,row),fill=(78,93,86,255))
            d.line((left,row+1,right,row+1),fill=(118,127,112,255))
            for i in range(left+10+8*(row%2),right,22):
                d.line((i,row+1,i,row+6),fill=(83,101,94,255))
    # Granite access steps physically join the shore heads; their lowest
    # riser blends into water instead of hanging free as a floating rectangle.
    step_colors=[(150,151,133,255),(134,139,122,255),(117,130,116,255),
                 (99,120,108,245),(77,109,101,208)]
    def stairs(a,b,far_bank,i):
        half=(39,27,34)[i%3]
        center=(a+b)*16-x0+(-10,8,1)[i%3]
        left=center-half; right=center+half
        rows=[(62,72),(73,82),(83,91),(92,102),(103,113)] if far_bank else [(310,319),(302,309),(295,301),(288,294),(281,287)]
        for k,(y,end) in enumerate(rows):
            l,r=left-k*2,right+k*2
            shade=step_colors[k]
            d.rectangle((l,y,r,end),fill=shade)
            d.line((l,y,r,y),fill=tuple(min(v+11,255) for v in shade[:3])+(shade[3],))
            d.line((l,end,r,end),fill=tuple(v-14 for v in shade[:3])+(shade[3],))
            for seam in (l+18-k,r-24+k):
                if l<seam<r:
                    d.line((seam,y+2,seam,end-1), fill=tuple(v-8 for v in shade[:3])+(shade[3],))
        # A small damp cheek wall borders the stair; it joins the head and
        # disappears at water level rather than bordering the entire inlet.
        head, toe=(62,103) if far_bank else (318,291)
        for x in (left-4,right+4):
            d.line((x,head,x,round((head+toe)/2)),fill=(109,119,105,255),width=5)
            d.line((x-2,head,x-2,round((head+toe)/2)),fill=(123,132,115,255))
    for i,(a,b) in enumerate(far_inlets): stairs(a,b,True,i)
    for i,(a,b) in enumerate(near_inlets): stairs(a,b,False,i+1)
    overlay.save(ART/'props/suzhou/pingjiang/reach_lighting.png',optimize=True)

def write(path,contents):
    tmp=path.with_suffix(path.suffix+'.tmp')
    tmp.write_text(contents)
    tmp.replace(path)

if __name__=='__main__':
    original = OUT.read_text()
    updated = repaint_layers(original)
    capture_facades(updated)
    bake_lighting()
    write(TILES/'pingjiang_reach_water.tres',
        '[gd_resource type="TileSet" format=3]\n\n'
        '[ext_resource type="Texture2D" path="res://assets/art/tilesets/pingjiang_reach_water.png" id="Lake"]\n\n'
        '[sub_resource type="TileSetAtlasSource" id="Ripples"]\n'
        'texture = ExtResource("Lake")\ntexture_region_size = Vector2i(32,32)\n'
        + ''.join(f'{x}:{y}/0 = 0\n' for y in range(8) for x in range(16))
        + '\n[resource]\ntile_size = Vector2i(32,32)\nsources/0 = SubResource("Ripples")\n')
    write(OUT,updated)
