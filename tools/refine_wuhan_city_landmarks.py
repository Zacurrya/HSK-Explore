"""Explicit one-time placement/terrain migration; no collision or dialogue edits."""
import json,base64,re,struct
from pathlib import Path
ROOT=Path(__file__).resolve().parents[1]
DIR=ROOT/'scenes/chapter_07_wuhan'
spec=json.loads((ROOT/'tools/recipes/wuhan_city_landmarks.json').read_text())
BANK='res://assets/tilesets/wuhan_native.tres'

def patch_layer(text,label,fn):
    a=text.index(f'[node name="{label}"')
    m=re.search(r'PackedByteArray\("(.*?)"\)',text[a:])
    i,j=m.span(1);b=base64.b64decode(m[1])
    c={(x,y):(u,v) for x,y,_,u,v,_ in struct.iter_unpack('<6h',b[2:])}
    fn(c)
    encoded=base64.b64encode(b[:2]+b''.join(struct.pack('<6h',x,y,0,u,v,0) for (x,y),(u,v) in sorted(c.items(),key=lambda kv:(kv[0][1],kv[0][0])))).decode()
    return text[:a+i]+encoded+text[a+j:]

def overlay_sprite(name,tex,x,y,region=None):
    result=f'''[node name="{name}" type="Sprite2D" parent="Environment"]
position = Vector2({x}, {y})
texture = ExtResource("{tex}")
centered = false
'''
    if region:
        result += "region_enabled = true\nregion_rect = Rect2("+", ".join(map(str,region))+")\n"
    return result+"\n"

def hide(text, labels):
    for label in labels:
        text=re.sub(r'(\[node name="'+label+r'"[^\]]*parent="Environment"[^\]]*\]\n)(?!visible = false)',r'\1visible = false\n',text)
    return text

def add_gallery_floor(text):
    shapes={k:(float(w),float(h))for k,w,h in re.findall(r'id="(Rect_\d+)"\]\nsize = Vector2\(([\d.]+), ([\d.]+)\)',text)}
    centers={k:(float(x),float(y))for k,x,y in re.findall(r'name="(Region\d+)" type="StaticBody2D" parent="Walkable"[^\]]*\]\nposition = Vector2\(([\d.]+), ([\d.]+)\)',text)}
    c={}
    for key,shape in re.findall(r'parent="Walkable/(Region\d+)"[^\]]*\]\nshape = SubResource\("(Rect_\d+)"\)',text):
        x,y=centers[key]
        w,h=shapes[shape]
        for a in range(int((x-w/2)//32),int((x+w/2)//32)):
            for b in range(int((y-h/2)//32),int((y+h/2)//32)): c[a,b]=((8 if 20<=a<34 else 4)+(a+3*b)%2,0)
    if not c: raise ValueError("Gallery walking rectangles missing")
    for a in range(54):
        for b in range(32):
            if 24<=a<30 and 10<=b<20:continue
            c.setdefault((a,b),(12+(a+3*b)%2,0))
    packed=base64.b64encode(b'\0\0'+b''.join(struct.pack('<6h',x,y,0,u,v,0) for (x,y),(u,v) in sorted(c.items()))).decode()
    return f'''[node name="GalleryNativePaving" type="TileMapLayer" parent="Environment"]
tile_map_data = PackedByteArray("{packed}")
tile_set = ExtResource("WuhanBank")
collision_enabled = false

'''

for part in spec["scenes"]:
    key=part["location"]
    f=DIR/(key+".tscn")
    text=f.read_text()
    if 'id="DestinationLiveModels"' in text:continue
    a=text.index('[sub_resource')
    count=1
    resources=f'[ext_resource type="PackedScene" path="res://scenes/chapter_07_wuhan/parts/{part["part"]}.tscn" id="DestinationLiveModels"]\n'
    props=''
    if key=='optics_valley_pedestrian_street':
        text=hide(text,['DistrictLandmark0','DistrictLandmark1','DistrictLandmark2'])
        def plaza(c):
            for x,y in list(c):
                n=(x+y+x*y)%2
                if y in range(12,18):
                    offset=(x-2)%16
                    if offset in [7,8,9,10,11]:
                        k=3 if x in range(18,34) else 4 if x in range(34,50) else 6 if x in range(66,82) else 2
                        c[x,y]=(2*k+n,0)
                    elif offset in [6,12]:c[x,y]=(8+n,0)
        text=patch_layer(text,'WuhanPaving',plaza)
        def former_buildings(c):
            for x,y in list(c):
                if (24<=x<29 or 40<=x<45) and 8<=y<10:
                    c[x,y]=(8+(x+y)%2,0)
                if (11<=x<13 or 27<=x<29 or 43<=x<45) and y in range(14,16):
                    c[x,y]=(10+(x+y)%2,0)
        text=patch_layer(text,'WuhanRoofsAndFacades',former_buildings)
    if key=='optics_valley_skybridge':
        count+=1
        resources+='[ext_resource type="Texture2D" path="res://assets/art/props/optics_span_lower_street.png" id="SpanStreetBelow"]\n'
        props+=overlay_sprite('LowerStreetWest','SpanStreetBelow',0,0)+overlay_sprite('LowerStreetEast','SpanStreetBelow',640,0)
        def roof_open(c):
            for x,y in list(c):
                if y<=2:del c[x,y]
        text=patch_layer(text,'WuhanRoofsAndFacades',roof_open)
        def decking(c):
            for x,y in list(c):
                if 8<=x<=31 and 9<=y<=12:c[x,y]=(8+(x+y)%2,0)
                elif y in (6,7,13,14):c[x,y]=(10+(x+y)%2,0)
        text=patch_layer(text,'WuhanPaving',decking)
        # Render the distant street behind both the raised terrace and solid-side cladding.
        i=text.index('[node name="WuhanPaving"')
        text=text[:i]+props+text[i:]
        props=(overlay_sprite('StreetBelowWestGap','SpanStreetBelow',448,288,(330,18,96,128))+
               overlay_sprite('StreetBelowEastGap','SpanStreetBelow',736,288,(44,19,96,128)))
    if key=='dream_plaza_ground_floor':
        text=hide(text,['PorpoiseForecourtSculpture','AtriumCaption'])
        def atrium(c):
            for x,y in list(c):
                n=(x+y+x*y)%2
                if x in range(21,34) and y in range(9,23):
                    c[x,y]=(8+n,0)
                if y in range(2,9) and x in range(18,38):
                    c[x,y]=(0+n,0) if x not in range(25,30) else (8+n,0)
                if x in (21,33) and y in range(11,22):c[x,y]=(12+n,0)
        text=patch_layer(text,'WuhanPaving',atrium)
        def atrium_piers(c):
            for x,y in list(c):
                if x in [22,23,24,29,30,31] and y in range(12,15):
                    c[x,y]=(12+(x+y)%2,0)
        text=patch_layer(text,'WuhanRoofsAndFacades',atrium_piers)
    if key=='dream_plaza_upper_gallery':
        count+=2
        resources+='[ext_resource type="TileSet" path="'+BANK+'" id="WuhanBank"]\n[ext_resource type="Texture2D" path="res://assets/art/props/dream_atrium_below.png" id="AtriumBelow"]\n'
        text=hide(text,['Floor[0-9]+','Fixture[0-9]+','LocationLabel','Zone[0-9]+'])
        props+=add_gallery_floor(text)+overlay_sprite('RecessToGroundFloor','AtriumBelow',768,320)
    a=text.index('[sub_resource')
    text=text[:a]+resources+'\n'+text[a:]
    text=re.sub(r'load_steps=(\d+)',lambda m:f'load_steps={int(m[1])+count}',text,count=1)
    x,y=part['origin']
    props+=f'''[node name="NativeDestinationLandmarks" parent="Environment" instance=ExtResource("DestinationLiveModels")]
position = Vector2({x}, {y})

'''
    # Gallery drafts enumerate parent groups first; place art directly before old prompts/actors.
    position=text.find('[node name="NPCs"')
    if position<text.index('[node name="Environment"') or not ('wuhan_art_v1' in text):
        position=len(text)
        text=text.rstrip()+'\n\n'
        position=len(text)
    text=text[:position]+props+text[position:]
    f.write_text(text.rstrip()+"\n")
