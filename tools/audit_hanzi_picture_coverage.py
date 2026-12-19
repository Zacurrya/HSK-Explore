"""Rebuild docs/HANZI_PICTURE_INVENTORY.tsv from the live game data.
Each row is one exact codepoint, never one word or one path. Generating a row
does not create a picture. Dictionary-only rows are *not* claims of teaching.
No course data, grades, or assets are changed by this audit.
"""
from argparse import ArgumentParser
from collections import Counter, defaultdict
import json
from pathlib import Path
from dialogue_data import read_data
from PIL import Image

ROOT=Path(__file__).resolve().parents[1]
A=ROOT/"assets/data"
DOC=ROOT/"docs/HANZI_PICTURE_INVENTORY.tsv"

def data(name):
    return read_data(name)

def chars(text):
    return (c for c in text if 0x3400<=ord(c)<=0x9fff or 0x2e80<=ord(c)<=0x2fff)

def audit():
    catalog=data("hanzi_mnemonics")
    atlas=Image.open(ROOT/catalog["art_atlas"].removeprefix("res://")).convert("RGBA")
    glyphs=Image.open(ROOT/catalog["glyph_atlas"].removeprefix("res://")).convert("RGBA")
    index=data("classic_hsk1/written_index")
    tags=defaultdict(set); contexts=defaultdict(list)
    def take(text,tag,context):
        for c in chars(text):
            tags[c].add(tag)
            if context and context not in contexts[c]:
                contexts[c].append(context)
    for row in index["entries"]:
        for w in row["forms"]:take(w,"classic150",w)
    assert set(index["rs_by_character"])=={k for k in tags}
    for c in data("road_residents/reading_forms"):take(c,"travel_notebook","")
    for item in data("hanzi_lessons")["hanzi_lessons"].values():
        for e in item["examples"]:take(e["char"],"written_examples","")
    for shape in index["radical_ideographs"].values():take(shape,"radical_head","")
    for r in data("classic_hsk1/radical_teaching").values():
        take(r["shape"],"radical_shape","")
        take(r["anchor"],"radical_example","")
    for v in data("classic_hsk1/shape_contrasts").values():
        for g,_ in v["examples"]:take(g,"shape_contrast","")
    act=data("curriculum_act1");bank={i["word"] for s in act["scenes"] for i in s["new_words"]}
    bank.update(data("vocabulary")["supplement"])
    bank.update(data("road_residents/words"))
    bank.update(row["word"] for row in data("neighbours")["encounters"] if "word" in row)
    for w in sorted(bank,key=lambda t:(len(t),t)):
        take(w,"wordbook_dictionary",w)
    for ch,entry in catalog["entries"].items():
        take(ch,"picture","")
        for anchor in entry.get("inspect_also",[]):take(anchor,"picture_anchor","")
    seen=set()
    for ch,e in catalog["entries"].items():
        assert e["codepoint"]==f"U+{ord(ch):04X}"
        x,y,w,h=e["region"]; assert (w,h)==(96,96) and (x,y) not in seen
        seen.add((x,y))
        assert 0<=x<=atlas.width-w and 0<=y<=atlas.height-h
        for layer in [atlas,glyphs]:
            assert layer.crop((x,y,x+w,y+h)).getchannel("A").getbbox()
    lines=["glyph\tcodepoint\tscope\tstatus\tsources\texample_words"]
    counts=Counter()
    for ch,t in sorted(tags.items()):
        group=next(label for key,label in [("classic150","classic_150"),("travel_notebook","additional_notebook"),("written_examples","other_written"),("radical_shape","radical_or_contrast"),("radical_head","radical_or_contrast"),("shape_contrast","radical_or_contrast"),("radical_example","radical_or_contrast"),("wordbook_dictionary","dictionary_only"),("picture_anchor","picture_anchor"),("picture","picture_only")] if key in t)
        ready=ch in catalog["entries"];counts[group,ready]+=1
        lines.append("\t".join([ch,f"U+{ord(ch):04X}",group,"illustrated" if ready else "pending",",".join(sorted(t)),",".join(contexts[ch][:3]) or "—"]))
    return "\n".join(lines)+"\n",counts

if __name__=="__main__":
    parser=ArgumentParser(description=__doc__);parser.add_argument("--write",action="store_true");a=parser.parse_args()
    body,counts=audit()
    if a.write:DOC.write_text(body)
    elif not DOC.exists() or DOC.read_text()!=body:raise SystemExit("Stale inventory: run with --write")
    for group in sorted({g for g,_ in counts}):
        have=counts[group,True];print(f"{group}: {have}/{have+counts[group,False]} illustrated")
