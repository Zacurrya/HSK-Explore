"""Editor only: lay out the authored lake ripple carpet and its bank lighting.
Run explicitly after intentional water-footprint edits. It never rewrites land,
paving, actors, collision geometry or shared shore tiles. Requires Pillow.
"""
from base64 import b64decode,b64encode
from pathlib import Path
import re,struct,math
from PIL import Image,ImageDraw,ImageFilter,ImageChops
ROOT=Path(__file__).resolve().parents[1]
ART=ROOT/'assets/art/tilesets'
SCENE=ROOT/'scenes/chapter_04_hangzhou/parts/west_lake_terrain.tscn'
def write(path,text):
    temp=path.with_suffix(path.suffix+'.tmp')
    temp.write_text(text)
    temp.replace(path)
def apply():
    scene=SCENE.read_text()
    # Read the water footprint from the actual native layer, not another map.
    pat=r'(\[node name="OpenLake"[^\n]*\]\nz_index = 0\ntile_map_data = PackedByteArray\(")([^"]+)("\)\ntile_set = ExtResource\(")(\w+)("\))'
    m=re.search(pat,scene); assert m
    data=b64decode(m[2]); header=data[:2]; assert header==b'\0\0'
    cells=[(x,y) for x,y,*_ in struct.iter_unpack('<6h',data[2:])]
    # The atlas is one periodic illustrated cloth of 16 x 8 editable 32px swatches.
    # Its edges wrap; never shuffle independent cells or reveal a checkerboard.
    records=b''.join(struct.pack('<6h',x,y,0,x%16,y%8,0) for x,y in cells)
    scene=scene[:m.start()]+m[1]+b64encode(header+records).decode()+m[3]+'LakeSurface'+m[5]+scene[m.end():]
    if 'id="LakeSurface"' not in scene:
        start=scene.index('[node name=')
        scene=scene[:start]+'[ext_resource type="TileSet" path="res://assets/tilesets/hubin_lake_surface.tres" id="LakeSurface"]\n[ext_resource type="Texture2D" path="res://assets/art/tilesets/hubin_shore_light.png" id="LakeLight"]\n\n'+scene[start:]
    if '[node name="ShoreLight"' not in scene:
        start=scene.index('[node name="GroundEdges"')
        # No collision; separate from and beneath every original edge and prop.
        scene=scene[:start]+'[node name="ShoreLight" type="Sprite2D" parent="."]\ntexture = ExtResource("LakeLight")\ncentered = false\nscale = Vector2(2, 2)\n\n'+scene[start:]
    write(SCENE,scene)
    write(ROOT/'assets/tilesets/hubin_lake_surface.tres','[gd_resource type="TileSet" format=3]\n\n[ext_resource type="Texture2D" path="res://assets/art/tilesets/hubin_lake_surface.png" id="Lake"]\n\n[sub_resource type="TileSetAtlasSource" id="Ripples"]\ntexture = ExtResource("Lake")\ntexture_region_size = Vector2i(32,32)\n'+''.join(f'{x}:{y}/0 = 0\n' for y in range(8) for x in range(16))+'\n[resource]\ntile_size = Vector2i(32,32)\nsources/0 = SubResource("Ripples")\n')
    # Low-frequency lighting independent of texture repeat. The broad teal depth,
    # pale jade shallows, and broken willow shadows follow the authored bank. No
    # foreground art is baked into the reusable ripple tile sheet.
    sw,sh=52*16,24*16
    mask=Image.new('L',(sw,sh),0);draw=ImageDraw.Draw(mask)
    for x,y in cells:draw.rectangle((x*16,y*16,x*16+15,y*16+15),fill=255)
    near=ImageChops.invert(mask).filter(ImageFilter.GaussianBlur(19)); pa=near.load(); ma=mask.load()
    # Rock plinth is represented by a mesh; its cells are water in the tile layer.
    im=Image.new('RGBA',(sw,sh),(0,0,0,0)); p=im.load()
    for j in range(sh):
        for i in range(sw):
            if ma[i,j]==0:continue
            x,y=i*2,j*2
            bank=min(1.,pa[i,j]/135.)
            waterbody=.5+.5*math.sin(x*.008+1.2*math.sin(y*.011))*math.sin(y*.014+.8*math.cos(x*.005))
            far=max(0.,min(1.,(460-y)/390.)) ** .82
            # Tint is soft and broken; unlike a glint grid, it carries no sharp lines.
            cov=.13+.15*waterbody+.44*far+.16*bank
            deep=(49+43*far,100+45*far,117+32*far)
            shallow=(125,151,119)
            c=[int(a*(1-bank)+b*bank) for a,b in zip(deep,shallow)]
            p[i,j]=(*c,int(cov*255))
    im.save(ART/'hubin_shore_light.png',optimize=True)
if __name__=='__main__': apply()
