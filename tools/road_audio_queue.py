"""List missing recordings for required Chapters 4–9 without counting syllable splices.

The clip-first ordering mirrors CharacterSpeech.clip / Pronunciation.clip. Use the
source manifest for added recordings; do not label legacy entries native merely
because a file exists. With --write, refresh the recording queue and its location
cues; no files are changed by default.
"""
import argparse
from collections import Counter
import json
from pathlib import Path

import mandarin_audio as audio

QUEUE = audio.ROOT / "docs/mandarin_recording_queue.json"

def build():
    db=audio.validate()
    source={scope:{} for scope in ("word","sentence")}
    for c in db["clips"]:
        key=audio.key(c["text"])
        source[c["scope"]].setdefault(key,set()).add(db["sources"][c["source"]]["kind"])
    actors=audio.characters()
    def status(text,scope):
        text=audio.key(text)
        if scope=="sentence" and text in actors:
            return "existing character"
        kinds=source[scope].get(text)
        if kinds:return "+".join(sorted(kinds))
        if scope=="sentence":return status(text,"word")  # The entire line as ONE existing phrase.
        token="-".join(f"{ord(c):x}" for c in text)
        for folder,prefix in (("vocab",""),("suzhou","word_")):
            if any(audio.valid(f"assets/audio/voice/{folder}/{prefix}{token}_{v}.wav") for v in ("female","male")):
                return "legacy"
        return "missing"
    root=audio.DATA/"road_residents"
    words=audio.read(root/"words.json")
    locations=audio.read(root/"room_order.json")
    lessons=audio.read_data("road_residents/encounters")
    word_queue={}; line_queue={}; word_stats={}; line_stats={}
    def enqueue(target,store,ctx,pinyin,meaning):
        if target not in store:store[target]={"pinyin":pinyin,"meaning":meaning,**ctx}
    for chapter,room in locations:
        for e in lessons[room]:
            ctx={"chapter":chapter,"room":room,"speaker":e["speaker"],"encounter":e["id"]}
            for w in e["targets"]:
                word_stats[w]=status(w,"word")
                if word_stats[w]=="missing":enqueue(w,word_queue,ctx,*words[w])
            line="".join(e["model"])
            line_stats[line]=status(line,"sentence")
            if line_stats[line]=="missing":
                pinyin=" ".join(words[t][0] for t in e["model"])
                enqueue(line,line_queue,ctx,pinyin,e["gloss"])
    def totals(entries):
        counts=Counter(entries.values())
        return {"total":len(entries),"available":len(entries)-counts["missing"],"sources":dict(sorted(counts.items()))}
    return {"scope":"Missing exact isolated target words and entire modeled lines in the Chapters 4–9 resident route. Entries are in first encountered room order. Missing means no exact clip in the game, not evidence of an absent corpus recording. Existing unclassified voices are not counted as verified native.",
            "coverage":{"words":totals(word_stats),"model_lines":totals(line_stats)},
            "missing_words":word_queue,"missing_model_lines":line_queue}

if __name__=="__main__":
    p=argparse.ArgumentParser(description=__doc__)
    p.add_argument("--write",action="store_true")
    p.add_argument("--check",action="store_true")
    args=p.parse_args(); data=build()
    if args.write:QUEUE.write_text(json.dumps(data,ensure_ascii=False,indent=2)+"\n")
    if args.check and audio.read(QUEUE)!=data:raise SystemExit("The recording queue needs refreshing with --write.")
    print(json.dumps(data["coverage"],ensure_ascii=False,indent=2))
