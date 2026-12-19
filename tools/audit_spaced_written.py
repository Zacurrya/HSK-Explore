"""Offline audit: count FIRST classic models / actual distinct assessment keys by chapter.
The later itinerary remains complete on its own as a recovery route for older players.
This is a schedule audit, not simulated or inferred player mastery.
"""
import json
from collections import Counter
from pathlib import Path
from audit_classic_written import audit, audit_route
from dialogue_data import read_data
D = Path(__file__).resolve().parents[1] / 'assets/data'
def read(path):
    return read_data(path)
def beats(node):
    if isinstance(node, dict):
        for value in node.values(): yield from beats(value)
    if isinstance(node, list):
        if len(node) == 2 and node[0] == 'reading_stop': yield node[1]
        else:
            for value in node: yield from beats(value)

def rows():
    index = read('classic_hsk1/written_index')
    audit(index); audit_route(index)
    plan = read('classic_hsk1/road_plan')
    early = read('classic_hsk1/early_walk')
    canonical = plan['contacts']
    rooms = read('road_residents/room_order')
    residents = read('road_residents/encounters')
    model = lambda k: 'w:'+plan['glyph_contexts'][k] if k.startswith('g:') else k
    expect = [set(k for contact in canonical.values() for k in contact[action]) for action in ['study','review']]
    # Validate each early turn is actually embedded in a shipped player-facing beat list.
    sources = ['chapter_routes','crossings','moped_journey','chapter_01_arrival/arrival_route','chapter_01_arrival/airport_dialogue','chapter_02_shanghai/hotel_dialogue','chapter_03_suzhou/suzhou','counters']
    wired = Counter(k for p in sources for k in beats(read(p)))
    assert wired == Counter({c['id']:1 for c in early}) and len(wired)==len(early)
    assert set(e['chapter'] for e in early) == {1,2,3}
    prior = {}; done = set()
    for n, turn in enumerate(early):
        assert 1 <= len(turn['study'])+len(turn['review']) <= 3 and turn['speaker']
        for key in turn['study']:
            assert key in expect[0] and key not in prior
            prior[key] = (n,turn['room'])
        for key in turn['review']:
            assert key in expect[1] and key not in done
            i, room = prior[model(key)]
            assert n-i>=2 and room!=turn['room'],(turn['id'], key)
            done.add(key)
    # No optional/alternate Suzhou branch supplies a prerequisite to another.
    branches = [{'ink.suzhou_garden','ink.suzhou_pond'}, {'ink.suzhou_market','ink.suzhou_market:followup'}]
    for i, branch in enumerate(branches):
        models = {k for c in early if c['id'] in branch for k in c['study']}
        tests = {model(k) for c in early if c['id'] in branches[1-i] for k in c['review']}
        assert not models & tests
    # A single ledger means the same key is not assessed again at its recovery anchor.
    allturns = early + [dict(chapter=ch,room=name,id=e['id'],**canonical[e['id']]) for ch,name in rooms for e in residents[name]]
    seen, done = set(), set()
    assemble = read('classic_hsk1/word_assembly')
    assert len(assemble)==len(set(assemble)) and all(len(set(w))>=2 and 'w:'+w in expect[0] for w in assemble)
    examples = read('classic_hsk1/reading_examples')
    assert all(k in expect[0] and k[2:] in v[0] and len(v)==3 and all(v)
               and len(''.join(v[0]))==len(v[1].split()) for k,v in examples.items())
    tips = read('classic_hsk1/reading_tips')
    assert all('w:'+w in expect[0] and tip for w,tip in tips.items())
    frames = [r for group in residents.values() for r in group if r.get('rule')]
    assert all(r['model'] and r['gloss'] for r in frames)
    result = []
    for chapter in range(1,10):
        batch = [c for c in allturns if c['chapter']==chapter]
        introduced, assessed = set(),set()
        for turn in batch:
            introduced.update(set(turn['study'])-seen)
            seen.update(turn['study'])
            for key in turn['review']:
                assert model(key) in seen
                if key not in done: assessed.add(key)
                done.add(key)
        result.append((chapter,len(batch),len(introduced),len(assessed),
                       sum('w:'+w in assessed for w in assemble)))
    assert seen==expect[0] and done==expect[1] and all(r[2]>0 and r[3]>0 for r in result)
    assert sum(r[-1] for r in result)==len(assemble)
    return result
if __name__=='__main__':
    print('Chapter | written stops | first models | first required retrievals | whole words assembled')
    for row in rows():print(*row, sep=' | ')
