"""Audit authored Mandarin vocabulary and complete utterances; bake export dependencies."""
import argparse
import hashlib
from collections import defaultdict
import json
from pathlib import Path
import re
from dialogue_data import read_data, active_tables

ROOT=Path(__file__).resolve().parents[1]
DATA=ROOT/"assets/data"
SOURCE=DATA/"audio/mandarin_sources.json"
RESOURCE=ROOT/"scripts/ui/mandarin_audio_resources.gd"
AREAS=("arrival","shanghai","suzhou","hangzhou","huangshan","jingdezhen","wuhan",
       "zhangjiajie","chongqing")
MERGE=("chapter_01_arrival/pudong","vocabulary","language","neighbours","services",
       "chapter_01_arrival/arrival_route","counters","hanzi_lessons","vocab_icons")
HAN=r"[\u3400-\u9fff\uf900-\ufaff]"
PUNCT=set("，。！？；：、…—《》「」『』“”‘’·,.!?;:()（）- ")
MAP=str.maketrans(",.!?;:","，。！？；：")

def read(path):
    return json.loads(path.read_text(encoding="utf-8"))

def key(s):
    return "".join(x for x in s if not x.isspace()).translate(MAP).rstrip("。")

def mandarin(s):
    return bool(re.search(HAN,s) and all(re.fullmatch(HAN,c) or c in PUNCT or c.isdigit() for c in s.strip()))

def vocab():
    words={v["word"]:v.get("pinyin","") for s in read(DATA/"curriculum_act1.json")["scenes"] for v in s["new_words"]}
    combined={}
    for src in MERGE:
        for k,v in read_data(src).items():
            combined.setdefault(k,v)
    words.update({k:v[0] for k,v in combined.get("supplement",{}).items() if v})
    words.update({x["word"]:x.get("pinyin","") for x in combined.get("encounters",[]) if "word" in x})
    return words

def chapter(area):
    area=str(area).lower()
    for name in AREAS:
        if name in area:
            return name
    for prefix,r in {"optics_valley":"wuhan","dream_plaza":"wuhan","yellow_crane":"wuhan",
                     "campus_":"wuhan","porcelain":"jingdezhen","ceramics":"jingdezhen",
                     "kiln_":"jingdezhen","longjing":"hangzhou","west_lake":"hangzhou",
                     "day_canal":"suzhou","day_dream":"suzhou","day_express":"suzhou",
                     "day_pingjiang":"suzhou","day_station_rank":"suzhou"}.items():
        if area.startswith(prefix):
            return r
    return "shanghai"

def inventory():
    words=vocab()
    routes={r:{"words":set(),"sentences":{}} for r in AREAS}
    def add(text, route, whole=False):
        if text in words:
            routes[route]["words"].add(text)
        if not mandarin(text):
            return
        if whole or (len(re.findall(HAN,text))>=2 and re.search(r"[。？！!?]",text)):
            if len(re.findall(HAN,text))>=2:
                store=routes[route]["sentences"]
                if len(text)>len(store.get(key(text),"")):
                    store[key(text)]=text
    def tokens(seq,route):
        if isinstance(seq,list) and seq and all(isinstance(x,str) for x in seq):
            add("".join(seq),route,True)
    def scan(v,route):
        if isinstance(v,dict):
            for k,x in v.items():
                if k in ("source","author","pinyin","reading","notes","reference","license","refs"):
                    continue
                if k in ("line","sentence","tokens","model","answer_tokens"):
                    tokens(x,route)
                if isinstance(x,str) and re.search(r"_(?:text|caption)_\d+$",k):
                    add(x.strip(),route,True)
                scan(x,route)
        elif isinstance(v,list):
            if len(v)>2 and isinstance(v[0],str):
                if v[0] in ("line","hear","compose","order"):
                    tokens(v[2],route)
                    if v[0] in ("compose","order") and len(v)>4 and isinstance(v[4],list):
                        for variant in v[4]:tokens(variant,route)
                if v[0]=="blank" and isinstance(v[1],str) and isinstance(v[2],str):
                    full=re.sub(r"[＿_]+",v[1],v[2])
                    if full!=v[2]:add(full,route,True)
                if v[0]=="say" and isinstance(v[2],str):
                    add(v[2],route,True)
            for x in v:scan(x,route)
        elif isinstance(v,str):
            add(v.strip(),route)
    for name in ("chapter_routes.json","moped_journey.json","crossings.json"):
        for stop,d in read_data(name.removesuffix(".json")).items():
            if isinstance(d,dict):
                scan(d,chapter(d.get("area",stop)))
    # Shared language/encounter data also owns live lessons outside the
    # chapter folders (e.g. baggage cues and the shop checkout responses).
    for filename,group in (("language","arrival"),("services","shanghai"),
                           ("neighbours","shanghai"),("counters","arrival")):
        scan(read_data(filename),group)
    for folder in sorted(DATA.glob("chapter_[0-9][0-9]_*")):
        route=AREAS[int(folder.name.split("_")[1])-1]
        for p in folder.glob("*.json"):
            if "manifest" not in p.name and "draft" not in p.name and p.name != "dialogue.json":
                scan(read(p),route)
    for source in active_tables():
        if source.startswith("chapter_") and source[8:10].isdigit():
            scan(read_data(source), AREAS[int(source[8:10])-1])
    for s in read(DATA/"curriculum_act1.json")["scenes"]:
        for v in s["new_words"]:add(v["word"],"arrival")
    return words,routes

def valid(path):
    p=ROOT/path
    if not p.is_file() or p.stat().st_size<120:return False
    with p.open("rb") as f:header=f.read(12)
    return header.startswith(b"OggS") or (header[:4]==b"RIFF" and header[8:12]==b"WAVE")

def characters():
    out={}
    for p in read(DATA/"character_voice_manifests.json"):
        file=ROOT/p.removeprefix("res://")
        if not file.is_file():continue
        for c in read(file).get("clips",[]):
            if c["speaker"]!="vocabulary" and valid(c["path"]): out[key(c["text"])]=c["path"]
    return out

def validate():
    d=read(SOURCE)
    used=set()
    for clip in d["clips"]:
        source=d["sources"][clip["source"]]
        assert source["license"] and source["license_url"]
        assert clip["scope"] in ("word","sentence") and clip["voice"] in ("female","male")
        assert mandarin(clip["text"]) and not re.search(r"[＿_]",clip["text"])
        assert clip["path"].startswith("assets/audio/voice/additional/") and ".." not in clip["path"]
        label=(clip["scope"],key(clip["text"]),clip["voice"])
        assert label not in used,label
        assert valid(clip["path"]),clip["path"]
        if source["kind"]=="native":assert clip.get("url","").startswith("https://")
        if clip.get("sha256"):
            assert hashlib.sha256((ROOT/clip["path"]).read_bytes()).hexdigest()==clip["sha256"],label
        used.add(label)
    return d

def report():
    words,routes=inventory()
    d=validate()
    lists={s:{} for s in ("word","sentence")}
    for c in d["clips"]:
        lists[c["scope"]][key(c["text"])]=d["sources"][c["source"]]["kind"]
    legacy=characters()
    def word_status(word):
        k="-".join(f"{ord(c):x}" for c in word)
        if word in lists["word"]:return lists["word"][word]
        for folder,prefix in (("vocab",""),("suzhou","word_")):
            if any(valid(f"assets/audio/voice/{folder}/{prefix}{k}_{v}.wav") for v in ("female","male")):return "legacy"
        return "missing"
    statuses={w:word_status(w) for w in sorted(words)}
    out={}
    for route,d in routes.items():
        sentences={s:("character" if k in legacy else lists["sentence"].get(k,word_status(k)))
                   for k,s in sorted(d["sentences"].items())}
        out[route]={"words":len(d["words"]),"missing_words":sorted(w for w in d["words"] if statuses[w]=="missing"),
                    "sentences":len(sentences),"sentence_statuses":sentences,
                    "missing_sentences":[s for s,i in sentences.items() if i=="missing"]}
    return {"word_statuses":statuses,"routes":out}

def resources():
    d=validate()
    names={s:defaultdict(dict) for s in ("word","sentence")}
    for c in d["clips"]:
        names[c["scope"]][key(c["text"])][c["voice"]]=c["path"]
    lines=["extends RefCounted","## Generated by tools/mandarin_audio.py for offline scene exports.",""]
    for typ,table in names.items():
        lines.append(f"const {typ.upper()}S := {{")
        for text,voices in sorted(table.items()):
            assets=", ".join(f'"{v}": preload("res://{p}")' for v,p in sorted(voices.items()))
            lines.append(f'\t{json.dumps(text,ensure_ascii=False)}: {{{assets}}},')
        lines+=["}",""]
    for typ in names:
        caps={key(c["text"]):d["sources"][c["source"]]["caption"] for c in d["clips"]
              if c["scope"]==typ and d["sources"][c["source"]]["kind"]=="native"}
        lines.append(f"const NATIVE_{typ.upper()}_CAPTIONS := {{")
        for text,caption in sorted(caps.items()):
            lines.append(f"\t{json.dumps(text,ensure_ascii=False)}: {json.dumps(caption,ensure_ascii=False)},")
        lines+=["}",""]
    lines.append("const CHARACTERS := {")
    for text,path in sorted(characters().items()):
        lines.append(f'\t{json.dumps(text,ensure_ascii=False)}: preload("res://{path}"),')
    lines+=["}",""]
    RESOURCE.write_text("\n".join(lines),encoding="utf-8")

def markdown(data):
    print("| Route | Vocab with audio | Full lines with audio | Existing character | New synthesized full line |")
    print("| --- | ---: | ---: | ---: | ---: |")
    for route,row in data["routes"].items():
        vals=list(row["sentence_statuses"].values())
        print(f"| {route.title()} | {row['words']-len(row['missing_words'])}/{row['words']} | {row['sentences']-len(row['missing_sentences'])}/{row['sentences']} | {vals.count('character')} | {vals.count('synthetic')} |")
    vals=list(data["word_statuses"].values())
    print(f"\nAll active words: {len(vals)-vals.count('missing')}/{len(vals)} ({vals.count('native')} new native, {vals.count('synthetic')} new synthetic). Route sets overlap.")

if __name__=="__main__":
    p=argparse.ArgumentParser(description=__doc__)
    p.add_argument("command",choices=("report","validate","generate-resources"))
    p.add_argument("--format",choices=("json","markdown"),default="json")
    args=p.parse_args()
    if args.command=="report":
        if args.format=="markdown":markdown(report())
        else:print(json.dumps(report(),ensure_ascii=False,indent=2))
    elif args.command=="validate":validate()
    else:resources()
