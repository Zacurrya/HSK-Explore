#!/usr/bin/env python3
"""Read-only index of Godot location/landmark text candidates.

Usage: python3 tools/audit_location_labels.py <repo> <existing output directory>
The classifier is triage only. Check actual editor/viewport attachment and
lesson/exit needs before omitting any visible UI.
"""
import csv,json,re,sys
from collections import Counter,defaultdict
from pathlib import Path
ROOT=Path(sys.argv[1]).resolve()
OUT=Path(sys.argv[2]).resolve()
assert OUT.is_dir(), OUT
rows=[]
transport=re.compile(r'(?:station|s09|maglev|line_10|rail|pudong|terminal|baggage|depart|airp|gate|queue|immigration|transfer|east_nanjing|longyang|liziba|platform|carriage|express|concourse|checkin)',re.I)
safety=re.compile(r'(?:tap\s+(?:in|out)|reader|walk|exit|stairs|lift|upstairs|arrivals?|departures?|boarding|platform|immigration|transfer|tickets?|line\s*\d|baggage|elevator|toilet|information desk|↑|↓|←|→|出口|进口|入口|安全|候车|楼梯|站台|出发)',re.I)
uis=re.compile(r'(?:Overlay|HUD|UI|Card|Dialogue|CourtMenu|Panel/|Health|Result|GameOver|Pause|Launcher|Picker|Button)',re.I)
traditional=re.compile(r'(?:堂|楼|楼|内园|飛|廊|园|亭|楼|橋|桥|temple|ancient|stone forest|arch|garden hall|Pavilion|Chamber|pagoda|Hall)',re.I)
props=defaultdict(list)

def group(path):
    return path.split('/')[1] if '/' in path else path

def records(path):
    sections=[]
    for match in re.finditer(r'^\[node ([^\n]+)\]\n(.*?)(?=^\[|\Z)',path.read_text(),re.M|re.S):
        header,body=match.groups()
        name=(re.search(r'name="([^"]+)"',header) or ["","?"])[1]
        parent=(re.search(r'parent="([^"]+)"',header) or ["",""])[1]
        t=(re.search(r'type="([^"]+)"',header) or ["",""])[1]
        path_key=(((parent+"/") if parent not in ("",".") else "")+name) if parent else "."
        line=match.string.count("\n",0,match.start(2))+1
        sections.append((line,path_key,t,body))
    invisible={node for _,node,_,body in sections if re.search(r'^visible = false$',body,re.M)}
    for ln,node,t,body in sections:
        for prop in ("text","metadata/title","metadata/room_label"):
            for field in re.finditer(r'^'+prop+r' = ("(?:\\.|[^"\\])*")$',body,re.M):
                raw=field[1]
                try:
                    v=json.loads(raw.replace("\n","\\n").replace("\r","\\r").replace("\t","\\t"))
                except json.JSONDecodeError:
                    v=raw[1:-1]
                hidden=any(node==n or node.startswith(n+"/") or n=="." for n in invisible)
                if v:
                    yield ln+body.count("\n",0,field.start()),node,t,v,hidden,prop


def rule(path,node,t,text):
    if ("yu_garden_expansion" in path and node.split("/")[-1] in {"Sign1","Sign3","Sign4"}) or ("yu_garden_expansion" in path and text in {"Grand Rockery","Dragon Wall","Exquisite Jade Rock"}):
        return "remove_decoration"
    if ("yu_garden_expansion" in path and node.split("/")[-1] in {"Sign0","Sign2","Sign5","Sign6"}):
        return "localized_door_plaque"
    if path.startswith("scenes/ui/") or path.startswith("scenes/dev/") or "cinematic" in path or uis.search(node) or t.endswith("Button"):
        return "screen_or_interaction"
    if transport.search(path) or safety.search(text):
        return "wayfinding_or_safety"
    if traditional.search(text):
        return "landmark_context_verify_in_scene"
    if re.search(r'Sign|Plaque|Caption|Destination|ShopName|NameBoard|Title',node,re.I):
        return "authored_world_sign_check_attachment"
    return "other_scene_text"

for p in sorted(ROOT.glob("scenes/**/*.tscn")):
    name=p.relative_to(ROOT).as_posix()
    for ln,node,t,v,hidden,prop in records(p):
        tag="hidden_editor_or_conditional" if hidden else rule(name,node,t,v)
        if prop!="text":
            tag="runtime_objective_preserve"
            node+=" @"+prop
        rows.append(("scene",name,ln,node,tag,v))
        props[group(name)].append(tag)

for p in sorted(ROOT.glob("scripts/**/*.gd")):
    path=p.relative_to(ROOT).as_posix()
    function=""
    for i,line in enumerate(p.read_text().splitlines(),1):
        m=re.match(r"^(?:static )?func ([^ (]+)",line)
        if m:
            function=m[1]
        if re.search(r'\b(?:Label|RichTextLabel)\.new\(',line):
            if re.search(r'locat|sign|caption|hud|chapter|showcase|story|wayfind|note|ruby|title|card|screen|intro|board',function,re.I):
                rows.append(("dynamic_label",path,i,function,"runtime_label_verify_context",line.strip()))
        if re.search(r'(?<![A-Za-z])(?:_sign|_location_bar|_location_tag|_draw_location|_room_label|_set_location)\s*\(',line):
            found=re.findall(r'"((?:\\.|[^"\\])*)"',line)
            literal=" | ".join(found) if found else line.strip()
            category=("screen_or_interaction" if "_location_" in line else ("wayfinding_or_safety" if safety.search(literal) or transport.search(path) else "runtime_world_fallback_review"))
            rows.append(("renderer",path,i,"location/sign call",category,literal))

def route_fields(tree,p,key=""):
    if isinstance(tree,dict):
        for field,value in tree.items():
            if field in ("room","objective","title","location_label") and isinstance(value,str):
                rows.append(("route_hud",p,"",key+"/"+field,"runtime_objective_preserve",value))
            elif isinstance(value,(list,dict)):
                route_fields(value,p,key+"/"+field)
    elif isinstance(tree,list):
        for i,value in enumerate(tree):
            route_fields(value,p,key+"/"+str(i))


for p in sorted((ROOT/"assets/data").rglob("*.json")):
    if "route" in p.stem or "preview" in p.stem:
        route_fields(json.loads(p.read_text()),p.relative_to(ROOT).as_posix())

for p in sorted((ROOT/"tools/recipes").rglob("*.json")):
    name=p.relative_to(ROOT).as_posix()
    text=p.read_text()
    data=json.loads(text)
    def recipe(item,path="$"):
        if isinstance(item,dict):
            if item.get("kind")=="label" and isinstance(item.get("text"),str):
                rows.append(("recipe",name,"",path+f" [{item.get('name','label')}]","editor_recipe_review",item["text"]))
            for k,v in item.items():
                if k=="signs" and isinstance(v,list):
                    for i,s in enumerate(v):
                        if isinstance(s,list) and s and isinstance(s[0],str):
                            rows.append(("recipe",name,"",f"{path}.signs[{i}]","editor_recipe_review",s[0]))
                else:
                    recipe(v,path+"."+k)
        elif isinstance(item,list):
            for i,v in enumerate(item):
                if isinstance(v,(dict,list)): recipe(v,path+f"[{i}]")
    recipe(data)

with (OUT/"authored-location-text-inventory.tsv").open("w",encoding="utf-8",newline="") as f:
    writer=csv.writer(f,delimiter="\t")
    writer.writerow(("source","path","line","selector","classification","text"))
    for item in rows:
        writer.writerow([str(x).replace("\n","\\n") for x in item])
print("sources:",dict(Counter(r[0] for r in rows)))
print("classifications:",dict(Counter(r[4] for r in rows)))
for chapter,tags in sorted(props.items()):
    print(chapter,dict(Counter(tags)))
for tag in ["landmark_context_verify_in_scene","authored_world_sign_check_attachment","runtime_world_fallback_review"]:
    print("\n",tag)
    for r in rows:
        if r[4]==tag:
            print(r[1]+":"+str(r[2]),r[3],r[5])
