#!/usr/bin/env python3
"""Audit main-path coverage offline. --official-pdf additionally checks the publisher's actual tables."""
import argparse
from collections import Counter
import hashlib
import json
from pathlib import Path
from dialogue_data import read_data
import re

ROOT = Path(__file__).resolve().parents[1]
DATA = ROOT / "assets/data/road_residents"
def read(name): return read_data("road_residents/" + name)
def digest(values): return hashlib.sha256("\n".join(sorted(values)).encode()).hexdigest()

def verify_pdf(path, words, forms):
    import fitz  # optional PyMuPDF; the source is not redistributed
    assert hashlib.sha256(path.read_bytes()).hexdigest() == "d8b6646599bc9a0c9616a4cb06d4b37461f8792f70a3171016d00fcd8eda09ad"
    doc = fitz.open(path)
    rows = [re.sub(r"[^一-鿿]", "", w[4]) for page in doc[79:87] for w in page.get_text("words")
            if 225 < w[0] < 232 and w[1] >= 90 and re.search("[一-鿿]", w[4])]
    assert set(rows[:300]) == words
    actual = re.findall(r"\b\d+\.\s*([一-鿿])", "\n".join(doc[i].get_text() for i in (355,356)))
    assert len(actual) == 246 and set(actual) == forms
    print("Publisher word and recognition-character tables match exactly.")

def main():
    parser=argparse.ArgumentParser(description=__doc__)
    parser.add_argument("--official-pdf",type=Path)
    parser.add_argument("--map",action="store_true",help="print each resident's room, word, and grammar")
    args=parser.parse_args()
    catalogue=json.loads((ROOT / "assets/data/curriculum_act1.json").read_text())
    words={entry["word"] for entry in catalogue["hsk1_words"]}
    terms=read("words"); forms=set(read("reading_forms")); encounters=read("encounters"); order=read("room_order")
    assert catalogue["meta"]["level"]=="HSK 1 (2025 syllabus)" and words==terms.keys()
    assert digest(words)=="3a32a82ff434ae27f3f7766a309a2372a6197b3b019ad78e58edf892f3e651b5"
    assert digest(forms)=="96c98add69039a447e4a7615fe2be8dfc008d4e675e6d812cda1b52e84de6c4f"
    assert set("".join(words))>=forms and all(len(t)==2 and all(t) for t in terms.values())
    if args.official_pdf:verify_pdf(args.official_pdf,words,forms)
    assert [pair[0] for pair in order]==sorted(pair[0] for pair in order)
    assert {room for chapter,room in order}==set(encounters) and len(order)==len(encounters)
    covered=set(); ids=set(); grammar=set(); counts=Counter()
    for chapter,room in order:
        scene,=(ROOT/"scenes").glob(f"chapter_0{chapter}_*/{room}.tscn")
        text=scene.read_text()
        assert 1<=len(encounters[room])<=4,(room,"too many consecutive turns")
        for entry in encounters[room]:
            assert entry["id"] not in ids and entry["room"]==room
            ids.add(entry["id"]);counts[chapter]+=1
            assert entry["actor"].startswith("NPCs/") and f'name="{entry["actor"].split("/")[1]}"' in text, (room,entry["actor"])
            assert 1<=len(entry["targets"])<=3 and set(entry["targets"])<=words
            covered.update(entry["targets"])
            for key in ("opening","speaker","objective","model","gloss","reply_context","prompt","answer"):
                assert entry[key],(entry["id"],key)
            # Validate the split without guessing a translation from the model gloss:
            # e.g. a model might order one cup but the actual answer orders two.
            assert entry["reply_context"] != entry["prompt"], entry["id"]
            assert not re.search(r"[一-鿿]", entry["prompt"]), ("Leaked Mandarin in English source", entry["id"])
            assert not re.match(r"(Ask |Tell |Say |Type |Build |Give |React |Greet )",entry["prompt"]), ("Instruction instead of source",entry["id"])
            if "skill" in entry:
                assert entry["rule"] and entry["skill"] not in grammar and set(entry["answer"]+entry["model"])<=words,(room,entry)
                grammar.add(entry["skill"])
            if args.map:print(f'{chapter:2d} {room:32} {entry["speaker"]}: {" / ".join(entry["targets"])}; {entry.get("skill","context")}')
    assert covered==words,sorted(words-covered)
    assert len(grammar)==48
    print(f"{len(covered)} required-route targets, {len(forms)} optional reading forms, {len(grammar)} named grammar applications, {len(ids)} authored local conversations in {len(encounters)} rooms.")
    print("Authored contacts by chapter:", dict(counts))
    print("Encounter flags or dictionary presence alone do not establish successful recall.")

if __name__=="__main__":main()
