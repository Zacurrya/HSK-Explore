"""Explicit, one-time editor migration; saved scenes remain authoritative.
--apply adds native terrain and physically grounded fixtures, never recalculates
any NPC, objective, save, dialogue or transport route at runtime."""
from pathlib import Path
import re,base64,struct,argparse
ROOT=Path(__file__).resolve().parents[1];DIR=ROOT/'scenes/chapter_07_wuhan'
def bytes64(cells):
    return base64.b64encode(b'\0\0'+b''.join(struct.pack('<6h',x,y,0,u,v,0) for (x,y),(u,v) in sorted(cells.items(),key=lambda p:(p[0][1],p[0][0])))).decode()
def native(name,cells):
    return f'[node name="{name}" type="TileMapLayer" parent="Environment"]\ntile_map_data = PackedByteArray("{bytes64(cells)}")\ntile_set = ExtResource("WestParkTiles")\ncollision_enabled = false\n\n'
def split(scene):return re.split(r'(?=\[node )',scene)
def head(n):return n.splitlines()[0]
def transform_nodes(scene,fun):
    pre,*nodes=split(scene);return pre+''.join(fun(n) for n in nodes)
def append_res(s,res):
    return s.replace('[sub_resource',res+'\n[sub_resource',1)
def tex(id,name):
    return f'[ext_resource type="Texture2D" path="res://assets/art/props/wuhan/{name}.png" id="{id}"]\n'
def sprite(name,id,x,y,w,h,sy=1.0):
    return f'[node name="{name}" type="Sprite2D" parent="OverheadFixtures"]\nposition = Vector2({x}, {y})\ntexture = ExtResource("{id}")\ncentered = false\noffset = Vector2({-w//2}, {-h})\nscale = Vector2({sy}, {sy})\n\n'
def addbox(s,n,x1,y1,x2,y2):
    a,b=x2-x1,y2-y1;i=s.index('[node ')
    s=s[:i]+f'[sub_resource type="RectangleShape2D" id="Foot_{n}"]\nsize = Vector2({a}, {b})\n\n'+s[i:]
    return s+f'\n[node name="{n}" type="StaticBody2D" parent="Collisions"]\nposition = Vector2({(x1+x2)/2}, {(y1+y2)/2})\ncollision_mask = 0\n\n[node name="Shape" type="CollisionShape2D" parent="Collisions/{n}"]\nshape = SubResource("Foot_{n}")\n'
ts='[ext_resource type="TileSet" path="res://assets/tilesets/snake_hill_terraces.tres" id="WestParkTiles"]\n'
def park():
    p=DIR/'yellow_crane_approach.tscn';s=p.read_text()
    if 'WestParkTiles' in s:raise ValueError('Already authored')
    s=append_res(s,ts+''.join(tex(k,v) for k,v in {'RiverBridge':'snake_hill_first_bridge','Arch':'wuchang_memorial_arch','Stupa':'shengxiang_lotus_stupa','Pool':'bronze_crane_watercourt',**{'Grove'+str(i):'sheshen_canopy_'+str(i) for i in range(3)},**{'Bed'+str(i):'west_gate_pebble_bed_'+str(i) for i in range(3)}}.items()))
    def edit(n):
        h=head(n)
        if any(x in h for x in ['TerraceTree','EastCourtyardCanopy','PorcelainAzalea02','BronzeLamp03','BronzeLamp04','ApproachStoneRailing','WestCourtPavingInlay']):return ''
        if '"LiveYellowCraneTower"' in h:return n.replace('Vector2(488, -7)','Vector2(260, -289)')
        # The new terrain supplies complete native surfaces; old layers retain their historic bank and metadata for editor compatibility only.
        if any(f'"{x}"' in h for x in ['WuhanPaving','WuhanRoofsAndFacades','WuhanStepsAndVerge','FloorInlays']):return n.replace('\ntile_','\nvisible = false\ntile_',1)
        if 'name="Porcelain" type="StaticBody2D"' in h:return n.replace('Vector2(640, 604)','Vector2(641, 600)')
        if 'name="WestPlinthWing" type="StaticBody2D"' in h:return n.replace('Vector2(667, 235)','Vector2(560, 239)')
        if 'name="EastPlinthWing" type="StaticBody2D"' in h:return n.replace('Vector2(877, 235)','Vector2(935, 239)')
        return n
    s=transform_nodes(s,edit)
    s=s.replace('[node name="WuhanPaving"', '[node name="FirstBridgeOverlook" type="Sprite2D" parent="Environment"]\nposition = Vector2(0, 24)\ntexture = ExtResource("RiverBridge")\ncentered = false\n\n[node name="WuhanPaving"')
    cells={};details={};grass=set()
    for y in range(3,24):
        for x in range(32):
            v=(x*7+y*11+x*y*5)%8
            g=(x<2 or x>=30 or y>=21 or (4<=x<=5 and 5<=y<=7) or (9<=x<=11 and y in (8,9)) or (11<=x<=13 and y in (17,18)) or (9<=x<=13 and y==14) or (20<=x<23 and 8<=y<12))
            if g:grass.add((x,y))
            cells[x,y]=(v,4 if g else 1 if y<=11 else 2 if y in (13,14) or x in (6,7) and y in (15,16) else 0)
    for x,y in grass:
        cells[x,y]=((x*13+y*7)%4+(4 if (11<=x<=13 and y in (17,18)) else 0),4)
    for x,y in cells:
        if (x,y) in grass:continue
        for ax,ay,k in ((0,-1,0),(0,1,1),(-1,0,2),(1,0,3)):
            if (x+ax,y+ay) in grass:details[x,y]=(k,5);break
    # Two broad inhabited terraces, not a random diamond pattern and isolated stairs.
    # Main stair bays and the side passages meet the actual collision openings.
    for y,runs in [(15,[(4,7),(14,18),(24,27)]),(10,[(4,7),(13,15),(22,27)])]:
        for x in range(3,29):
            run=next(((a,b) for a,b in runs if a<=x<=b),None)
            if run:
                a,b=run;details[x,y]=(3 if x==a else 5 if x==b else 4,3)
            else:
                details[x,y]=(x%3,3)
    # Light stone landings above and below the steps make the vertical direction readable.
    for x in (14,15,16,17,18):
        for y in (16,17):cells[x,y]=(x%8,1)
    for x in (22,23,24,25,26,27):
        for y in (11,12):cells[x,y]=(x%8,1)
    s=s.replace('[node name="LocalFixtures"',native('WestParkPaving',cells)+native('TerraceStepsAndMasonry',details)+'[node name="LocalFixtures"')
    # Grounded landmarks. Each sorts at its feet and has a contact footprint.
    fixtures=sprite('ShengxiangCourt','Stupa',399,588,88,118)+sprite('ThreeChuMemorialArch','Arch',531,560,220,150)+sprite('ReturnedCranesPool','Pool',607,461,104,85)
    fixtures+=sprite('UpperHillPlanting','Bed1',692,564,136,42,.88)
    fixtures+=sprite('WestGateParkingGarden','Bed2',640,605,136,42,.8)+sprite('LandingGarden','Bed0',896,445,96,44,.74)
    for j,(x,y,sz) in enumerate([(30,116,.85),(15,189,.77),(978,197,.86),(308,103,.8),(1000,86,.87),(25,264,.86),(30,401,1.1),(25,559,.88),(26,687,1),(993,358,1),(991,508,1.03),(989,653,1.1),(71,747,1.1),(156,760,.85),(726,754,1.08),(842,754,1.1),(954,774,1.18),(165,233,.8),(326,302,.7)]):
        fixtures+=sprite(f'SnakeHillCanopy{j:02d}','Grove'+str(j%3),x,y,128,125,sz)
    for j,(x,y,n) in enumerate([(300,464,2),(395,467,1),(316,294,0),(699,367,0),(404,594,1)]):
        if j in (2,3,4):continue # pagoda, pool and lower bed already occupy these locations
        fixtures+=sprite(f'GravelDrift{j}',f'Bed{n}',x,y,136 if n else 96,42,.76)
    s=s.replace('[node name="DepthTraveller"',fixtures+'[node name="DepthTraveller"')
    # Closed retaining-wall segments. Leave the eastern and western touring lanes intact.
    for tag,box in [('MiddleWest',(256,491,447,508)),('MiddleEast',(610,491,767,508)),('UpperWest',(65,330,119,344)),('UpperMid',(258,330,410,344)),('UpperEast',(515,330,640,344)),('CranesBasin',(565,439,651,463)),('ArchWestPier',(473,551,489,562)),('ArchEastPier',(569,551,585,562)),('PagodaSkirt',(360,563,438,588)),('MetricTowerBack',(350,93,957,209)),('MetricTowerWestWing',(352,209,637,258)),('MetricTowerEastWing',(907,209,952,258))]:
        s=addbox(s,tag,*box)
    p.write_text(s)
def city():
    # Reduce the bright grid of giant blue crosses which overwhelmed both
    # the Euro-themed street and the department store. Leave original decorative
    # motifs and each shop bay in place; these are walking surfaces, not a backdrop.
    for name in ('optics_valley_pedestrian_street','dream_plaza_ground_floor'):
        p=DIR/(name+'.tscn');s=p.read_text()
        if 'WestParkTiles' in s:raise ValueError('Already authored')
        s=append_res(s,ts);cells={}
        m=re.search('"GallerySurfaces"[^\\n]*\\ntile_map_data = PackedByteArray\\("([^"]+)',s)
        for x,y,_,u,v,_a in struct.iter_unpack('<6h',base64.b64decode(m[1])[2:]):
            if x<2 or y<3 or u<0:continue
            k=(x*11+y*7+x*y)%8
            if name.startswith('optics'):
                # Contiguous materials per precinct, threshold bands only at real side lanes.
                if v==5 and u in (4,5):cells[x,y]=(k,2 if x in (11,12,30,31) else 0)
                elif v==1 and u in (4,5) and x<18:cells[x,y]=(k,0)
                elif v==5 and u in (6,7):cells[x,y]=(k,1 if y in (17,18) else 0)
            else:
                if v in (1,5):cells[x,y]=(k%4+(4 if y in (10,18) else 0),6)
        s=s.replace('[node name="FloorInlays"',native('PedestrianFinish',cells)+'[node name="FloorInlays"')
        if name=='dream_plaza_ground_floor':
            s=append_res(s,tex('AtriumSeat','dream_plaza_atrium_seats'))
            def interior(n):
                if re.search(r'name="(?:Camphor|Cherry)Seat',head(n)):
                    n=re.sub(r'texture = ExtResource\("[^"]+"\)', 'texture = ExtResource("AtriumSeat")',n)
                    n=re.sub(r'offset = Vector2\([^)]*\)', 'offset = Vector2(0, -64)',n)
                return n
            s=transform_nodes(s,interior)
        p.write_text(s)
if __name__=='__main__':
    if argparse.ArgumentParser().parse_known_args()[1]==['--apply']:park();city()
