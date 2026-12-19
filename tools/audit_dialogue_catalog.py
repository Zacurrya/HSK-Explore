"""Validate the canonical dialogue schema without launching Godot or touching saves."""
from collections import Counter
from pathlib import Path
import json
import re

from dialogue_data import DATA, records, document

# Explicit inventory of independent non-dialogue data. A new JSON file must
# either be registered as a chapter dialogue file or be reviewed and listed
# here with a non-dialogue purpose; avoid recreating silent side channels.
NON_DIALOGUE = {
    "audio/mandarin_sources.json",  # provenance and text-to-clip lookup
    "character_voice_manifests.json",
    "chapter_03_suzhou/suzhou_voice_manifest.json",
    "chapter_07_wuhan/geography_reference.json",
    "classic_hsk1/road_plan.json",  # written retrieval schedule, not prompts
    "classic_hsk1/word_assembly.json",
    "classic_hsk1/written_index.json",
    "hanzi_mnemonics.json",  # glyph/illustration cues and asset regions
    "hanzi_structure.json",
    "object_words.json",
    "road_residents/reading_forms.json",
    "road_residents/room_order.json",
    "road_residents/words.json",
    "vocab_icons.json",
    "vocabulary.json",
}

# Minimum arity of current common and story-specific playable beats. New
# dispatch types must be added here alongside the chapter controller.
MIN_ARGS = {"say": 3, "thought": 2, "words": 2, "line": 5, "recall": 3,
            "blank": 3, "order": 4, "ticket": 8, "if_known": 3,
            "compose": 4, "tower_rehearsal": 2, "direction": 4,
            "vocab_recall": 3, "reading_stop": 2, "hanzi": 2,
            "hanzi_review": 3, "hanzi_required": 2, "hanzi_required_review": 3,
            "hanzi_offer": 3, "hanzi_offer_review": 4, "listen": 2, "written": 2}


def beats(items, owner):
    assert isinstance(items, list), owner
    for beat in items:
        assert isinstance(beat, list) and beat, (owner, beat)
        assert beat[0] in MIN_ARGS and len(beat) >= MIN_ARGS[beat[0]], (owner, beat)
        if beat[0] == "if_known":
            beats(beat[2], owner)


def references(value):
    if isinstance(value, dict):
        if set(value) == {"$record"}:
            yield value["$record"]
        else:
            for node in value.values():
                yield from references(node)
    elif isinstance(value, list):
        for node in value:
            yield from references(node)


def audit():
    manifest = json.loads((DATA / "dialogue_catalog.json").read_text(encoding="utf8"))
    assert set(manifest) == {"version", "chapters"} and manifest["version"] == 2
    assert len(manifest["chapters"]) == len(set(manifest["chapters"]))
    registered = {path.removeprefix("res://assets/data/") for path in manifest["chapters"]}
    assert all(path.endswith("/dialogue.json") for path in registered), registered
    actual = {path.relative_to(DATA).as_posix() for path in DATA.rglob("*.json")}
    unexpected = actual - registered - NON_DIALOGUE - {"dialogue_catalog.json"}
    assert not unexpected, f"Unreviewed data files: {sorted(unexpected)}"
    rs = records()
    counts = Counter()
    used = Counter()
    for key, record in rs.items():
        assert set(record) == {"id", "kind", "status", "data"}, key
        kind, status, data = record["kind"], record["status"], record["data"]
        assert key == record["id"] and key and status in {"active", "draft"}, key
        counts[(kind, status)] += 1
        if kind == "encounter":
            assert isinstance(data, dict) and data.get("dialogue_id"), key
            expected = data["dialogue_id"] if status == "active" else "draft/" + data["dialogue_id"]
            assert key == expected, key
            if status == "active":
                beats(data.get("beats", []), key)
            else:
                assert isinstance(data["sequence"], list), key
        elif kind == "resident":
            assert status == "active" and key == data["id"] and data["room"], key
        elif kind == "line":
            assert status == "active" and key.startswith("line/") and isinstance(data, str) and data, key
        elif kind == "table":
            assert key.startswith("table/"), key
            for ref in references(data):
                assert ref in rs and rs[ref]["kind"] in {"encounter", "resident"}, (key, ref)
                assert rs[ref]["status"] == status, (key, ref)
                used[ref] += 1
            # A removed source must not return as a competing editable copy.
            assert not (DATA / (key.removeprefix("table/") + ".json")).exists(), key
            document(key.removeprefix("table/"))
        else:
            raise AssertionError((key, kind))
    for key, record in rs.items():
        if record["kind"] in {"encounter", "resident"}:
            assert used[key] == 1, (key, used[key])
    # Literal script references resolve; dynamic sources (WordBook and chapter
    # trials) are exercised by the Godot and curriculum regressions.
    root = DATA.parent.parent
    for script in (root / "scripts").rglob("*.gd"):
        text = script.read_text(encoding="utf8")
        for method, key in re.findall(r'\.(document|text_line)\("([^"]+)"\)', text):
            record_id = "table/" + key if method == "document" else key
            assert record_id in rs, (script, record_id)
        for key in re.findall(r'res://assets/data/([^"\n]+)\.json', text):
            assert "table/" + key not in rs, (script, key)
    print("Catalogue validated:", ", ".join(f"{n} {s} {k} records" for (k, s), n in sorted(counts.items())))
    return counts


if __name__ == "__main__":
    audit()
