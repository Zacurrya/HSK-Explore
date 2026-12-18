"""Build a separately staged, editable post-immigration room, never overwrite the live one.
Usage: python tools/recipes/build_pudong_mezzanine.py NEW_ROOM.tscn
"""
import base64,struct,sys
from pathlib import Path
dest=Path(sys.argv[1])
if dest.exists():raise SystemExit("Choose a new staging file.")
art="assets/art/props/pudong_mezzanine/"
scene=['[gd_scene format=4 uid="uid://dli8y2360yeki"]']
def ext(kind,path,key):scene.append('[ext_resource type="%s" path="res://%s" id="%s"]'%(kind,path,key))
def res(k):return 'ExtResource("%s")'%k
def v(x,y):return "Vector2(%s, %s)"%(x,y)
def node(name,kind,parent=None,**attrs):
    scene.append('\n[node name="%s" type="%s"%s]'%(name,kind,' parent="%s"'%parent if parent else ''))
    scene.extend(f"{k} = {val}" for k,val in attrs.items())
for key in ["roof","passage","trolley","machine","near_balustrade","curtain_post","glazing_bar","landing_section","structural_pier","sign_fascia","guard","cladding","apron","reclaim_portal"]+["treads_%d"%i for i in range(4)]:
    ext("Texture2D",art+key+".png",key)
ext("Script","scripts/characters/depth_traveller.gd","traveller")
ext("Script","scripts/chapter_01_arrival/mezzanine_passage.gd","motion")
ext("TileSet","assets/tilesets/pudong_t2.tres","floor")
ext("FontFile","assets/art/ui/fonts/noto_sc.otf","font")
scene.extend(['\n[sub_resource type="Curve2D" id="walk_axis"]','_data = {"points": PackedVector2Array(0,0,0,0,44,112, 0,0,0,0,156,112, 0,0,0,0,460,264, 0,0,0,0,596,264)}','point_count = 4'])
frames = ", ".join('{"duration": 1.0, "texture": '+res("treads_%d"%i)+'}' for i in range(4))
scene.extend(['\n[sub_resource type="SpriteFrames" id="step_motion"]','animations = [{"frames": ['+frames+'], "loop": true, "name": &"default", "speed": 4.0}]'])
def group(n,parent):node(n,'Node2D',parent)
def sprite(n,key,x,y,parent,**attrs):node(n,'Sprite2D',parent,position=v(x,y),centered='false',texture=res(key),**attrs)
def tile(n,key,x,y,w,h,parent):
    node(n,'TextureRect',parent,offset_left=x,offset_top=y,offset_right=x+w,offset_bottom=y+h,
         texture_repeat=2,mouse_filter=2,texture=res(key),expand_mode=1,stretch_mode=1)
def floor(n,x,y,w,h,parent):
    cells=bytes(2)+b''.join(struct.pack('<hhhhhh',i,j,0,12+(i+2*j)%4,3,0) for i in range(w) for j in range(h))
    node(n,'TileMapLayer',parent,position=v(x,y),tile_set=res("floor"),tile_map_data='PackedByteArray("%s")'%base64.b64encode(cells).decode(),collision_enabled='false',modulate='Color(0.87,0.88,0.87,1)')
def sign(n,parent,x,y,zh,en):
    group(n,parent)
    p=parent+'/'+n
    sprite('BacklitFascia','sign_fascia',x,y,p)
    for name,st,dy,sz,color in [('Chinese',zh,0,11,'Color(0.99,0.85,0.58,1)'),('English',en,12,9,'Color(0.89,0.92,0.90,1)')]:
        node(name,'Label',p,offset_left=x+9,offset_top=y+dy,offset_right=x+108,offset_bottom=y+dy+12,mouse_filter=2,
             **{'theme_override_fonts/font':res('font'),'theme_override_font_sizes/font_size':sz,'theme_override_colors/font_color':color},text='"'+st+'"')
node('DayBalcony','Node2D',texture_filter=1,script=res('motion'),**{'metadata/native_chunks':'PackedStringArray("native_descent", "mezzanine_machine")','metadata/world_origin_x':0,'metadata/scroll_x':'true'})
group('Environment','.')
E='Environment'
sprite('EveningApron','apron',0,-10,E)
group('CurtainWall',E)
C=E+'/CurtainWall'
for i,x in enumerate([74,196,317,439,560]):sprite('Post%d'%i,'curtain_post',x,-4,C,modulate='Color(0.73,0.79,0.81,1)')
tile('UpperTransom','glazing_bar',0,64,640,3,C)
tile('LowerTransom','glazing_bar',0,218,640,3,C)
tile('Sill','landing_section',0,259,640,16,C)
floor('LowerConcourse',0,270,20,3,E)
group('RoofStructure',E)
R=E+'/RoofStructure'
# One crop from each successive bay, with independent editable ribs.
for n,x in [('West',-103),('East',308)]:
    for j,px in enumerate([x+102,x+302]):sprite(n+'Support'+str(j),'structural_pier',px,33,R,scale=v(1.0,1.37))
    sprite(n+'SlattedCanopy','roof',x,-50,R)
group('UpperLanding',E);U=E+'/UpperLanding'
# The vestibule stands on a slab, not against the sky.
tile('VestibuleWall','cladding',0,0,113,105,U)
tile('Slab','landing_section',0,104,164,33,U)
sprite('SlabPier','structural_pier',89,132,U,scale=v(1.28,0.82))
sprite('PassportHallThreshold','passage',5,25,U)
sign('FromPassportControl',U,3,117,'边防检查','Immigration')
group('LowerLanding',E);L=E+'/LowerLanding'
tile('BaggageVestibuleWall','cladding',520,149,120,119,L)
sprite('ReclaimThreshold','reclaim_portal',535,179,L)
tile('Slab','landing_section',451,256,189,33,L)
sign('ToReclaim',L,525,151,'行李提取　→','Baggage claim')
sprite('ParkedBaggageTrolley','trolley',39,263,E)
group('Descent',E);D=E+'/Descent'
sprite('EscalatorTreadsAndFarRail','machine',88,75,D)
node('MovingStepsAndLandingCombs','AnimatedSprite2D',D,position=v(89,104),centered='false',sprite_frames='SubResource("step_motion")',autoplay='&"default"')
node('DepthTraveller','Node2D',D,script=res('traveller'))
sprite('NearGlassAndRubber','near_balustrade',90,83,D)
tile('UpperGuard','guard',0,91,90,28,D)
node('Footpath','Path2D','.',curve='SubResource("walk_axis")')
for g in ['NPCs','Collisions','SpawnPoints','Objectives','Exits']:group(g,'.')
node('balcony','Marker2D','SpawnPoints',position=v(60,112))
node('LandingStudy','Marker2D','Objectives',position=v(526,264),**{'metadata/walk_through_size':v(12,18)})
node('Next','Marker2D','Exits',position=v(594,264),**{'metadata/walk_through_size':v(16,22)})
dest.write_text('\n'.join(scene)+'\n')
