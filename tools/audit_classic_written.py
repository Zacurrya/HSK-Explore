"""Audit the classic written inventory, independently of spoken-course progress.

Offline by default. --sources checks the checked-in selection against
the numbered publisher PDF and official Unicode 15.1.0 sources (described in docs/CLASSIC_WRITTEN.md).
"""
import argparse
import hashlib
import json
import re
import subprocess
import zipfile
from pathlib import Path
from dialogue_data import document

ROOT = Path(__file__).resolve().parents[1]
SOURCE = ROOT / "assets/data/classic_hsk1/written_index.json"


def verify_upstream(doc, pdf, archive, radicals):
    for path, field in [(pdf,"pdf_sha256"),(archive,"unihan_sha256"),(radicals,"radicals_sha256")]:
        assert hashlib.sha256(path.read_bytes()).hexdigest() == doc["sources"][field], f"Wrong source: {path}"
    output = subprocess.check_output(["pdftotext", "-layout", "-f", "1", "-l", "4", str(pdf), "-"], text=True)
    found = [(int(n), term.split("（")[0], re.findall("（([^）]+)）", term)) for n, term in
             re.findall(r"(?m)^\s*(\d+)[．.]\s*([^\s]+)\s*$", output)]
    assert [{"id":n, "forms":[term,*others]} for n,term,others in found] == doc["entries"]
    selected = doc["rs_by_character"]
    seen = {}
    with zipfile.ZipFile(archive) as z, z.open("Unihan_IRGSources.txt") as lines:
        for raw in lines:
            if b"\tkRSUnicode\t" not in raw: continue
            cp, _, value = raw.decode().strip().split("\t")
            glyph = chr(int(cp[2:],16))
            if glyph in selected: seen[glyph] = value.split()
    assert seen == selected
    forms = {}
    for line in radicals.read_text().splitlines():
        if line and not line.startswith("#"):
            idx, _, ideograph = (x.strip() for x in line.split(";"))
            if idx in doc["radical_ideographs"]:
                forms[idx] = chr(int(ideograph,16))
    assert forms == doc["radical_ideographs"]


def audit(doc):
    terms = json.loads((ROOT/"assets/data/road_residents/words.json").read_text())
    entries = doc["entries"]
    assert [e["id"] for e in entries] == list(range(1,151))
    assert len({e["forms"][0] for e in entries}) == len(entries)
    assert [(e["id"],e["forms"]) for e in entries if len(e["forms"])>1] == [
        (70,["哪","哪儿"]), (71,["那","那儿"]), (142,["这","这儿"])]
    forms = [w for e in entries for w in e["forms"]]
    glyphs = {g for w in forms for g in w}
    assert len(glyphs) == 178 and set(doc["rs_by_character"]) == glyphs
    assert set(forms)-set(terms) == set(doc["reading_only"])
    assert len(doc["reading_only"]) == 7
    keys = {rs.split(".")[0] for values in doc["rs_by_character"].values() for rs in values}
    assert keys == set(doc["radical_ideographs"])
    first = {int(values[0].split(".")[0].strip("'")) for values in doc["rs_by_character"].values()}
    assert len(first) == 81
    # Dictionary indexing and visible component shapes are not interchangeable.
    assert doc["radical_ideographs"][doc["rs_by_character"]["那"][0].split(".")[0]] == "邑"
    assert doc["radical_ideographs"][doc["rs_by_character"]["院"][0].split(".")[0]] == "阜"
    assert len(doc["rs_by_character"]["习"]) > 1
    return f"{len(entries)} numbered entries / {len(forms)} printed forms / {len(glyphs)} glyphs / {len(first)} primary radical indices / 7 reading-only spellings"



def audit_route(doc):
    """Exercise schedule invariants independently of the Godot ledger."""
    directory = SOURCE.parent
    read = lambda p: json.loads(p.read_text())
    schedule = read(directory / "road_plan.json")
    radicals = read(directory / "radical_teaching.json")
    pairs = read(directory / "shape_contrasts.json")
    residents = document("road_residents/encounters")
    rooms = read(directory.parent / "road_residents" / "room_order.json")
    route = [(int(chapter), room, item["id"]) for chapter, room in rooms for item in residents[room]]
    assert len(route) == len({item[2] for item in route}) == 116
    assert len(rooms) == 38 and {item[0] for item in route} == set(range(4, 10))
    assert set(schedule["contacts"]) == {item[2] for item in route}
    forms = {w for e in doc["entries"] for w in e["forms"]}
    glyphs = set(doc["rs_by_character"])
    contexts = schedule["glyph_contexts"]
    assert set(contexts) == {"g:" + g for g in glyphs}
    assert all(w in forms and k[2:] in w for k, w in contexts.items())
    first_index = lambda g: doc["rs_by_character"][g][0].split(".")[0].strip("'")
    assert set(radicals) == {first_index(g) for g in glyphs}
    for n, r in radicals.items():
        assert first_index(r["anchor"]) == n and len(r["shape"]) == 1 and r["label"] and r["note"]
    assert len(pairs) == 20
    for example in pairs.values():
        labels = [e[0] for e in example["examples"]]
        assert len(labels) == len(set(labels)) >= 2 and example["answer"] in labels
        assert example["note"] and example["question"]
    expect_study = {"w:"+w for w in forms} | {"r:"+n for n in radicals} | {"v:"+k for k in pairs}
    # A one-character printed spelling recognises both its headword and its glyph.
    expect_review = expect_study | {"g:"+g for g in glyphs if g not in forms}
    studied, reviewed = {}, {}
    for i, (_, room, item) in enumerate(route):
        block = schedule["contacts"][item]
        assert len(block["study"]) <= 3 and len(block["review"]) <= 4
        assert 0 < len(block["study"]) + len(block["review"]) <= 6, item
        for task, records in [("study", studied), ("review", reviewed)]:
            for k in block[task]:
                assert k not in records, f"Duplicate {task}: {k}"
                records[k] = (i, room)
    assert set(studied) == expect_study
    assert set(reviewed) == expect_review and len(reviewed) == 349
    for k, (i, room) in reviewed.items():
        model = "w:" + contexts[k] if k.startswith("g:") else k
        at, first_room = studied[model]
        assert i >= at + 2 and first_room != room, f"No subsequent separate room for {k}"
    return f"{len(studied)} scheduled models, {len(reviewed)} required retrievals over {len(route)} resident contacts in {len(rooms)} rooms (maximum 6 written actions/contact)."


if __name__ == "__main__":
    ap = argparse.ArgumentParser(description=__doc__)
    ap.add_argument("--sources", nargs=3, metavar=("PDF","UNIHAN_ZIP","CJKRADICALS"), type=Path)
    args = ap.parse_args()
    data = json.loads(SOURCE.read_text())
    print(audit(data))
    print(audit_route(data))
    if args.sources:
        verify_upstream(data,*args.sources)
        print("Published headwords, every selected kRSUnicode value, and every radical form match the pinned sources.")
