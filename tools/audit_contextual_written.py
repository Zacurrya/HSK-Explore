"""Check Ch4–6 reading sources against actual conversations and the classic route."""
import json
from collections import Counter
from pathlib import Path
from audit_classic_written import audit_route

DATA = Path(__file__).resolve().parents[1] / "assets/data"
def load(name):
    return json.loads((DATA / (name + ".json")).read_text())

def audit():
    index = load("classic_hsk1/written_index")
    audit_route(index)  # all study/review keys retained and spaced, also on old saves.
    plan = load("classic_hsk1/road_plan")["contacts"]
    contacts = load("road_residents/encounters")
    words = load("road_residents/words") | index["reading_only"]
    results = Counter()
    for chapter, room in load("road_residents/room_order"):
        if chapter not in (4, 5, 6):
            continue
        for speaker in contacts[room]:
            key = speaker["id"]
            tasks = plan[key]
            source = speaker["written_source"]
            assert source["caption"] and source["title"] and source["lines"], key
            assert not speaker.get("written_objective",speaker["objective"]).startswith("Read with"), key
            spoken = set(speaker["model"] + speaker["answer"] + speaker["targets"])
            source_terms = set()
            for tokens, gloss in source["lines"]:
                assert tokens and gloss and all(t in words for t in tokens), (key,tokens)
                source_terms.update(tokens)
            for assignment in tasks["study"]:
                if assignment.startswith("w:"):
                    word = assignment[2:]
                    assert word in source_terms | spoken, (key,word)
                    results["local word models"] += 1
            for question_key, question in speaker.get("written_questions",{}).items():
                assert question_key in tasks["review"] and question, (key,question_key)
                assert question_key[2:] not in question, (key,"printed answer appears in recall")
                results["local retrieval prompts"] += 1
            results["contacts"] += 1
    return results
if __name__ == "__main__":
    print(audit())
