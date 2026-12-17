"""Explicit v1 migration from the 960px river approach to its playable Wuchang curb.
Preserve the original west section, use native tiles/fixtures and precise drivable areas.
Already migrated scenes are never overwritten; subsequent edits belong in the editor."""
from pathlib import Path
import base64,re,struct
p=Path(__file__).resolve().parents[1]/'scenes/shared/road_stops/road_wuhan.tscn'
s=p.read_text()
if 'metadata/wuchang_river_drive' in s: raise SystemExit('River approach already authored')
s=s.replace('metadata/world_width = 960.0','metadata/world_width = 1696.0\nmetadata/wuchang_river_drive = true')
s=s.replace('Vector2(870, 270)','Vector2(1493, 226)').replace('Vector2(800, 270)','Vector2(1421, 226)')
at=s.index('[node name="road_wuhan"')
resources='[ext_resource type="Texture2D" path="res://assets/art/props/wuhan/curb_cycle_bay.png" id="Parking"]\n[ext_resource type="Texture2D" path="res://assets/art/vehicles/wuchang_cab.png" id="Cab"]\n\n';nodes=''
for key,asset in [('Houses','arcade_0'),('Shops','arcade_2'),('Breakfast','wharf_sesame'),('BookCart','bookshop'),('Fruit','fruit_cart'),('RedArcade','arcade_1'),('CornerArcade','arcade_3'),('Tree','camphor_seat'),('LaneEnd','planted_ledge')]:
    resources+=f'[ext_resource type="Texture2D" path="res://assets/art/props/wuhan/{asset}.png" id="{key}"]\n'
for key,rect in {'RiverLane':(0,224,1058,94),'MarketTurn':(986,194,188,115),'CurbLane':(1118,192,553,81)}.items():
    x,y,w,h=rect;resources+=f'[sub_resource type="RectangleShape2D" id="{key}Region"]\nsize = Vector2({w},{h})\n\n'
    nodes+=f'[node name="{key}" type="StaticBody2D" parent="Walkable"]\nposition = Vector2({x+w*.5},{y+h*.5})\ncollision_layer = 0\ncollision_mask = 0\n\n[node name="Shape" type="CollisionShape2D" parent="Walkable/{key}"]\nshape = SubResource("{key}Region")\n\n'
s=s[:at]+resources+'\n'+s[at:];s+='\n[node name="Walkable" type="Node2D" parent="."]\n\n'+nodes
match=re.search(r'(?<=PackedByteArray\(")([^"]+)',s);data=base64.b64decode(match[0]);cells=list(struct.iter_unpack('<6h',data[2:]))
for x in range(30,53):
    turn=x>32
    for y in range(13):
        a,b=([0,3] if (6 if turn else 7)<=y<=(8 if turn else 9) else [6+(x+y)%2,1] if y in ([5,9] if turn else [6,10]) else [2+int((x*7+y*9)%6==0),3])
        if 30<=x and y<6: a,b=6+(x+y)%2,1
        if x>=46 and y in (4,5): a,b=0,3
        if y==(7 if turn else 8) and x%3==0:a,b=1,3
        cells.append((x,y,0,a,b,0))
s=s[:match.start()]+base64.b64encode(data[:2]+b''.join(struct.pack('<6h',*row) for row in cells)).decode()+s[match.end():]
# Adjacent blocks change from waterfront rail to shopfronts, then the transfer bay.
scenery=''
for i,(x,y,key) in enumerate([(922, 11, 'Houses'), (1083, 8, 'Shops'), (1259, 21, 'RedArcade'), (1451, 3, 'CornerArcade'), (1558, 7, 'Houses'), (972, 92, 'Tree'), (1098, 70, 'Breakfast'), (1275, 93, 'BookCart'), (1405, 97, 'Fruit'), (1609, 9, 'Tree'), (963, 353, 'LaneEnd'), (1065, 345, 'Tree'), (1190, 322, 'LaneEnd'), (1291, 325, 'Tree'), (1390, 330, 'LaneEnd'), (1550, 321, 'Tree')]):
    scenery+=f'[node name="WharfBlock{i}" type="Sprite2D" parent="Environment/LocalFixtures"]\nposition = Vector2({x},{y})\ntexture = ExtResource("{key}")\ncentered = false\n\n'
i=s.index('[node name="NPCs"');s=s[:i]+scenery+'[node name="RiverfrontParking" type="Sprite2D" parent="Environment/LocalFixtures"]\nposition = Vector2(1398, 177)\ntexture = ExtResource("Parking")\ncentered = false\n\n[node name="RiverfrontTaxi" type="Sprite2D" parent="Environment/LocalFixtures"]\nposition = Vector2(1589, 164)\nscale = Vector2(2, 2)\ntexture = ExtResource("Cab")\n\n'+s[i:];p.write_text(s.rstrip()+"\n")
