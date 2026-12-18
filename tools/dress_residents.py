"""Editor migration for existing scenes. Run after bake_cast.gd and new scene recipes."""
import re,zlib
from pathlib import Path
roles={7:'barista',8:'server vendor',9:'cook',10:'janitor',11:'construction workshop_assistant',12:'florist',13:'delivery courier',14:'gardener pondkeeper tea_picker',15:'room_attendant housekeeping',16:'porter lodge_host receptionist',17:'station_ railstaff conductor ferry_ ticket officer managerqiao captain',19:'tea_server tea_vendor tea_master'}
def row(identity):
 for n,terms in reversed(list(roles.items())):
  if any(word in identity.lower() for word in terms.split()):return n
 return 20+zlib.crc32(identity.encode())%12
for path in Path('scenes').rglob('*.tscn'):
 s=path.read_text()
 crowds=re.findall(r'pudong_people.png" id="([^"]+)"',s)
 if not crowds and 'type="Polygon2D" parent="NPCs/' not in s:continue
 chunks=s.split('[node ')
 out=[chunks[0]]
 for block in chunks[1:]:
  head=block.splitlines()[0]
  name=re.search(r'name="([^"]+)"',head)[1]
  parent=re.search(r'parent="([^"]+)"',head)
  who=parent[1].split('/')[-1] if parent and name in ['Sprite','Body','Head'] else name
  identity=path.stem+'_'+who if who.startswith('ambient') else who
  n=row(identity)
  crowd=next(([None,key] for key in crowds if f'ExtResource("{key}")' in block),None)
  if 'parent="NPCs/' in head and 'type="Polygon2D"' in head and name in ['Body','Head']:
   if name=='Head':continue
   block=f'''name="Sprite" type="Sprite2D" parent="NPCs/{who}"]
position = Vector2(0, -26)
scale = Vector2(0.546875, 0.546875)
texture = ExtResource("Residents")
region_enabled = true
region_rect = Rect2(0, {96*n}, 64, 96)

'''
  elif crowd and 'type="Sprite2D"' in head and f'texture = ExtResource("{crowd[1]}")' in block:
   region=re.search(r'region_rect = Rect2\((\d+), (\d+), 128, 192\)',block)
   if region and 'scale = Vector2(' in block:
    if name=='Barista' and path.stem=='day_tea':n=19
    manager=path.stem=='hotel_lobby' and who=='ManagerQiao'
    if manager:n=14 # capless hotel jacket on local_residents.png
    if int(region[2])==576 and n>=20 and int(region[1])<256:n=17
    block=block.replace(region[0],f'region_rect = Rect2({int(region[1])//2}, {96*n}, 64, 96)')
    block=re.sub(r'scale = Vector2\(([-.0-9]+), ([-.0-9]+)\)',lambda m:f'scale = Vector2({2*float(m[1])}, {2*float(m[2])})',block)
    block=block.replace(f'ExtResource("{crowd[1]}")','ExtResource("ManagerCast")' if manager else 'ExtResource("Residents")')
  out.append('[node '+block)
 new=''.join(out)
 if new==s:continue
 if 'ExtResource("ManagerCast")' in new and 'id="ManagerCast"' not in s:
  new=new.replace('\n','\n\n[ext_resource type="Texture2D" path="res://assets/art/characters/crowds/local_residents.png" id="ManagerCast"]\n',1)
 if 'ExtResource("Residents")' in new and 'id="Residents"' not in s:
  new=new.replace('\n','\n\n[ext_resource type="Texture2D" path="res://assets/art/characters/crowds/residents.png" id="Residents"]\n',1)
 for key in crowds:
  if f'ExtResource("{key}")' in new:continue
  new=re.sub(rf'^\[ext_resource .*pudong_people.png.*id="{key}"\]\n' ,'',new,flags=re.M)
 path.write_text(new)
