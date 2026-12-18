"""Stage three editor-native CR400AF spaces, following the published 12306 plan.
The command never changes a checked-in scene unless that directory is explicitly named.
"""
from pathlib import Path
import argparse,struct,base64
p=argparse.ArgumentParser();p.add_argument("--output",type=Path,required=True);out=p.parse_args().output;out.mkdir(exist_ok=True,parents=True)
class S:
 def __init__(self,kind):
    self.kind=kind;self.lines=[];self.refs={};self.sub=[];self.groups=set()
 def res(self,key,typ,path):
    self.refs[key]=f'[ext_resource type="{typ}" path="res://{path}" id="{key}"]';return f'ExtResource("{key}")'
 def tex(self,id):
    p="assets/art/props/express_coach/"
    return self.res(id,"Texture2D",p+("" if id=="player_case" else "bay/")+id+".png")
 def node(self,name,t,parent=None,**kw):
    self.lines.append(f'[node name="{name}" type="{t}"'+(f' parent="{parent}"' if parent is not None else '')+']')
    self.lines.extend(f'{key} = {v}' for key,v in kw.items());self.lines.append("")
 def group(self,id,parent="."):self.node(id,"Node2D",parent)
 def spr(self,name,tex,x,y,parent="Environment",**kw):self.node(name,"Sprite2D",parent,position=f"Vector2({x}, {y})",texture=self.tex(tex),centered="false",**kw)
 def rect(self,id,x,y,w,h,col,parent="Environment"):
    self.node(id,"ColorRect",parent,offset_left=x,offset_top=y,offset_right=x+w,offset_bottom=y+h,color="Color("+", ".join(str(round(int(col[i:i+2],16)/255,4)) for i in (0,2,4))+", 1)",mouse_filter=2)
 def label(self,id,x,y,w,title,size=10,parent="Environment"):
    self.rect(id+"Plaque",x,y,w,15,"445a62",parent)
    self.node("Legend","Label",parent+"/"+id+"Plaque",offset_right=w,offset_bottom=15,mouse_filter=2,horizontal_alignment=1,vertical_alignment=1,**{"theme_override_fonts/font":self.res("Type","FontFile","assets/art/ui/fonts/noto_sc.otf"),"theme_override_font_sizes/font_size":size,"theme_override_colors/font_color":"Color(0.94,0.91,0.76,1)","text":'"'+title+'"'})
 def mark(self,group,name,x,y):self.node(name,"Marker2D",group,position=f"Vector2({x},{y})")
 def obstacle(self,name,x,y,w,h):
    self.sub.append(f'[sub_resource type="RectangleShape2D" id="Box{name}"]\nsize = Vector2({w},{h})\n')
    self.node(name,"StaticBody2D","Collisions",position=f"Vector2({x+w/2},{y+h/2})");self.node("Shape","CollisionShape2D","Collisions/"+name,shape=f'SubResource("Box{name}")')
 def cast(self,id,x,y,index,part=False,parent="Environment"):
    tex=self.res("Cast","Texture2D","assets/art/characters/crowds/residents.png")
    self.node(id,"Sprite2D",parent,position=f"Vector2({x},{y})",centered="false",texture=tex,scale="Vector2(0.64,0.64)",region_enabled="true",region_rect=f"Rect2(0,{index*96},64,{65 if part else 96})",region_filter_clip_enabled="true")
 def sit(self,id,x,y,idx=None,parent="Environment",player=False):
    self.spr(id,"facing_seat",x,y,parent)
    if idx is not None:
        self.spr(id+"Lap","lap",x+9,y+28,parent);self.cast(id+"Guest",x+1,y-11,idx,True,parent)
    if idx is not None or player:self.spr(id+"Arms","facing_arms",x,y,"Foreground" if player else parent)
 def tile(self,h):
    ref=self.res("Tiles","TileSet","assets/tilesets/express_bays.tres");data=bytearray(2)
    for y in range((h+31)//32):
      for x in range(3,17):
        row=2 if x<4 or x>15 else (1 if 9<=x<=11 else 0)
        data+=struct.pack("<6H",x,y,0,(x+2*y)%3,row,0)
    self.node("Floor","TileMapLayer","Environment",tile_set=ref,tile_map_data='PackedByteArray("'+base64.b64encode(data).decode()+'")')
 def car(self,h):
    self.node("Fuxing"+self.kind,"Node2D",None,texture_filter=1,**{"metadata/native_chunks":'PackedStringArray("airport_floor", "native_express")',"metadata/native_region":"true","metadata/world_width":640,"metadata/world_height":h,"metadata/scroll_x":"false"})
    self.group("Environment");self.tile(h)
    # Camera stays inside: outside both cut edges is the same neutral matte.
    self.rect("PortMatte",0,-64,118,h+128,"151b22")
    self.rect("StarboardMatte",522,-64,118,h+128,"151b22")
    for x,flip in [(118,False),(522,True)]:
        for y in range(0,h,64):
            self.spr(f"Liner{x}_{y}","liner",x,y,scale="Vector2(-1,1)" if flip else "Vector2(1,1)")
    for xx in (288,384):
        self.rect("RunnerEdge"+str(xx),xx,36,2,h-66,"a9ac9a")
        self.rect("RunnerPiping"+str(xx),xx+2,36,1,h-66,"81968d")
    self.spr("FarBulkhead","bulkhead",118,0);self.spr("NearBulkhead","bulkhead",522,h,scale="Vector2(-1,-1)")
    self.label("Gangway",271,14,101,"过道  ·  "+({"Seats":"餐车 ›","Vest":"餐车 ›","Buffet":"05"}[self.kind]))
    self.group("Foreground");self.node("DepthTraveller","Node2D",".",script=self.res("Traveller","Script","scripts/chapter_03_suzhou/express_traveller.gd"));self.group("Collisions");self.group("NPCs");self.group("Interactions");self.group("SpawnPoints");self.group("Objectives");self.group("Exits")
    # End rooms widen locally, but the central runner never becomes blocked.
    self.obstacle("LeftShell",0,0,132,h);self.obstacle("RightShell",511,0,129,h)
 def finish(self,file,uid):
    self.sub.append("");header=f'[gd_scene format=3 uid="{uid}"]\n'
    (out/file).write_text(header+"\n".join(self.refs.values())+"\n\n"+"\n".join(self.sub)+"\n"+"\n".join(self.lines).rstrip()+"\n")
def marker(s,group,name,pos):s.mark(group,name,*pos)
def common(s,stage,markers,spawn,target):
    for id,point in markers.items():marker(s,"Interactions",id,point)
    marker(s,"SpawnPoints",stage,spawn);marker(s,"Objectives",stage,target)
s=S("Seats");s.car(640)
# Long north-south service aisle. Native world coordinates match the route; all
# banks face the player, seated guests' feet rest in their own row pitch.
cols={"A":139,"B":188,"C":237,"D":391,"F":440}
guests={(3,"F"):4,(4,"B"):6,(5,"A"):5,(5,"D"):1,(6,"B"):3,(7,"F"):0,(8,"C"):5,(9,"A"):2,(9,"D"):6}
for i in range(7):
    num=3+i;y=71+i*77;parent=f"Environment/Row{num:02}";s.group(f"Row{num:02}","Environment")
    for letter,x in cols.items():
        s.sit("Seat"+letter,x,y,guests.get((num,letter)),parent,(num,letter)==(6,"D"))
    s.label("Number",285,y+15,24,f"{num:02}",9,parent)
    if num==6:s.label("SeatTag",389,y+55,32,"06D",9,parent)
s.obstacle("PortSeatBank",132,47,152,538);s.obstacle("StarboardSeatBank",391,47,121,538)
s.label("CoachThree",145,13,106,"03  ·  二等座");s.label("Destination",398,13,108,"上海虹桥 › 苏州")
common(s,"express",{"Seat":(378,335),"SeatPose":(391,302),"ToVestibule":(337,44)},(336,576),(337,44))
s.group("Discoveries");ref=s.res("Bubble","PackedScene","scenes/shared/interaction_bubble.tscn")
for i,y in enumerate((120,425,512)):
    s.lines += [f'[node name="Chair{i}" parent="Discoveries" instance={ref}]',f'position = Vector2(265,{y-29})','vocabulary_word = "椅子"','interaction_offset = Vector2(34,29)','room_keys = PackedStringArray("day_express")','']
s.finish("day_express.tscn","uid://bsi03ogm4mqpd")
s=S("Vest");s.car(392)
s.spr("WCBulkhead","inner_wall",141,48);s.spr("RackBulkhead","inner_wall",398,48)
s.label("LavLabel",155,54,89,"洗手间  ·  WC");s.group("Lavatory","Environment")
s.spr("Interior","wc_open",164,78,"Environment/Lavatory");s.spr("DoorLeaf","wc_leaf",164,78,"Environment/Lavatory")
s.spr("Rack","rack",415,84);s.spr("PlayerCase","player_case",432,151,scale="Vector2(0.75,0.75)")
s.label("RackLabel",406,54,94,"大件行李")
s.spr("ExitBulkhead","inner_wall",140,181);s.spr("BoardingLeaf","platform_leaf",151,213);s.label("DoorLabel",147,197,84,"站台  ·  出口")
s.obstacle("WcBay",139,48,111,136);s.obstacle("RackBay",407,63,101,119);s.obstacle("PlatformWall",140,204,83,94)
common(s,"express_vestibule",{"ToSeats":(336,347),"ToDiner":(336,46),"Toilet":(264,148),"Luggage":(390,155),"PlatformDoor":(239,260)},(336,323),(239,260));s.finish("express_vestibule.tscn","uid://cmxhibj2uw3by")
s=S("Buffet");s.car(384)
s.label("BarLabel",140,52,127,"05  ·  餐吧");s.label("TableLabel",410,52,92,"用餐区")
s.spr("GalleyBulkhead","inner_wall",141,48,scale="Vector2(1.20,1)");s.spr("ServiceShelf","galley",146,70);s.spr("Urn","urn",236,88)
s.cast("Attendant",211,112,6);s.spr("Counter","bar",146,159)
s.spr("WindowBooth","booth",409,66);s.sit("MotherSeat",416,110,2);s.spr("FamilyTable","table",415,170);s.spr("OrderTray","tray",434,171,visible="false")
s.spr("ChildSeat","facing_seat",463,110);s.spr("ChildLap","lap",474,139,scale="Vector2(0.8,0.8)");s.node("Daughter","Sprite2D","Environment",position="Vector2(470,108)",texture=s.res("Cast","Texture2D","assets/art/characters/crowds/residents.png"),centered="false",scale="Vector2(0.50,0.50)",region_enabled="true",region_rect="Rect2(0,480,64,67)");s.spr("ChildArms","facing_arms",463,110);s.spr("ViewBooth","booth",409,225);s.sit("SingleSeat",419,252,4);s.spr("SingleTable","table",422,303)
s.spr("LowCabinet","low_cabinet",145,278);s.obstacle("LowReturn",140,275,126,51);s.obstacle("ServiceArea",138,49,147,151);s.obstacle("FamilyBooth",409,73,98,131);s.obstacle("SingleBooth",408,242,98,89)
common(s,"express_dining",{"ToVestibule":(336,338),"Server":(298,185),"Passenger":(393,178),"Window":(391,270)},(336,314),(393,178));s.finish("express_dining.tscn","uid://cce3gqwd2s36m")
