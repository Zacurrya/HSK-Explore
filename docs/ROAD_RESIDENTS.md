# HSK 1 on the road: Hangzhou to Chongqing

The Orange resident is someone you can actually walk up to. Follow their current objective before using that room’s **forward** exit. Previous exits, optional blue conversations, sightseeing, and existing chapter checkpoints still work. Once their local turns are complete, speakers with an original blue conversation return to it. More than one turn can belong to a single speaker; there are **116 authored conversations**, not 116 unique people. At most four story turns in any one room, each with one to three focal words. No word is awarded at a room transition.

## Which HSK 1?

The game pins the **2025 Chinese Proficiency Test syllabus**. We compared all the headwords in the existing `table/curriculum_act1` with the publisher’s actual Level 1 word tables: 300 exact matches after removing printed sense superscripts. We separately compared the 246 character-recognition targets (printed pp. 353–354); grammar is a separate section (pp. 383–385). This is **not** the older 150-word syllabus or the 500-word Grade 1 standards list. [Chinese Tests Service’s exam and syllabus page](https://www.chinesetest.cn/hsk?lang=cn) and [the official exam syllabus PDF](https://hsk.cn-bj.ufileos.com/3.0/%E6%96%B0%E7%89%88HSK%E8%80%83%E8%AF%95%E5%A4%A7%E7%BA%B21219.pdf). The repository’s existing lexical-source attribution to HSKStory and CC-CEDICT (CC BY-SA 4.0) is retained. New prompts and learner-facing English explanations are authored for the game.

## Required route and actual progression

| Chapter | Example of a real encounter | Authored turns | Turns on progressed save | Core words introduced / attempted by chapter end |
|---|---|---:|---:|---:|
| 4 Hangzhou | Answer a fellow guest’s question about where you are going; order tea with Fang Lin. | 18 | 18 | 128 / 110 |
| 5 Huangshan | Ask permission to sit with the shelter host; describe the conditions on the mountain. | 19 | 18 | 163 / 149 |
| 6 Jingdezhen | Talk with Liu Jing about working at the workshop and compare porcelain with its vendors. | 18 | 17 | 196 / 186 |
| 7 Wuhan | Choose a book in Qiu Wen’s reading corner; speak with residents on the approach and tower floors. | 22 | 20 | 239 / 233 |
| 8 Zhangjiajie | Use words on the ascent, stream and ridge; check directions and travel plans with locals. | 21 | 21 | 280 / 279 |
| 9 Chongqing | Answer a neighbour at the hotpot table using 正在…呢; return to the painter at the river. | 18 | 17 | 300 / 300 |

These are actual Godot card-state results using a disposable copy of a player save made at Suzhou’s moped repair shop: **145 total book entries, of which only 89 were on the official list**. No progress was added to that save to improve those numbers. The route audit checks authored pathfinding, the real NPC contact, and actual lesson UI in chapters 4–7; for 8–9 it checks the native scene anchor plus the same actual lesson UI. The separate native campaign-adapter test covers movement, chapter transitions and credits through Hongyadong. Starting a scene preview does not complete campaign lessons.

Over 38 eligible rooms the progressed save needed 111 contacts and traversed 1,188 UI states (including automatic feedback, the opening line and word introductions; **not** 1,188 exercises). Hangzhou required three or four turns per room. When three unstudied targets reach one person, three words are explicitly taught, not a page containing the whole unit. The study, answer and feedback timings are player-controlled; these automated results are **not a human play-time or retention measurement**. An empty-book stress fixture needed 117 contacts including recovery, and still reached all targets. Recovery on an especially incomplete save can add brief river-side replays, rather than silently passing missed patterns.

### What is assessed, and what is optional?

* **Words:** a word enters the individual’s record on acknowledging its study card. A prior encounter elsewhere counts; dictionary membership alone never does. The first response to a prompt alone is graded. An assisted correction is not recorded as a new unassisted hit. One eligible earlier-room item is mixed into a room’s first encounter when available.
* **Sentences:** people model a phrase before asking for a construction. All required tokens must already be introduced, and valid provided alternatives are accepted. Forty-eight named grammar applications cover questions, particles, classifiers, time, negation, modifiers and word order. Incomplete earlier saves defer a pattern until suitable prerequisite words are available; the earlier speaker is identified. By the final milestone all 48 must have been attempted. This is authored game coverage, not a claim to independently assess every subcase in the official grammar specification.
* **Reading:** the original Hanzi lessons remain. **Practice → Hanzi Shapes → Travel notebook** adds the 246 official recognition forms in familiar word contexts. Looking at a word, an illustration or the notebook does not prove a character; study and recognition have their own counters. All forms are eligible after the route; actually practicing every form is **optional**, and no handwriting assessment is claimed.
* **Listening:** cards offer Listen when the project can resolve an exact utterance. At verification, 163/300 distinct word forms and 15/115 distinct model lines resolved to an audio clip. That includes native or authored/synthesized entries already in the game; it is **not** an all-native or complete audio bank. [Recording queue](mandarin_recording_queue.json) lists the 137 words and 100 entire modeled lines that still lack exact audio. No fabricated clips or word splicing. The silent written exercises remain playable.
* **Milestones:** the Wuhan tower checkpoint is scored and retained, not renamed or overwritten. Chongqing distinguishes attempted coverage from correct recall. Seeing all the words, succeeding in this run, and lasting real-world fluency are different claims. An outstanding earlier dated or omitted encounter on an older save must be completed properly; it isn't compensated with fabricated grades. Lin Tao is still waiting in Beijing’s Forbidden City.

## Reproducing checks

Run `python tools/audit_road_curriculum.py` for an offline pinned-set/actor/group audit. Add `--map` to see every room, resident, word, and grammar key. Optionally pass `--official-pdf /path/to/publisher.pdf` with PyMuPDF installed to verify the actual pinned primary-source pages.

Use a **new disposable** XDG_DATA_HOME per run, set PUDONG_TEST=1 and run Godot headless with `--script tests/road_residents.gd` and `--script tests/travel_reading.gd` separately. The former deliberately makes a wrong answer to check retry/scoring. For a progressed pacing test, **copy**, never move, a genuine Suzhou repair-shop save into the disposable game's user-data directory and also set ROAD_PACING_FIXTURE=1. Capture at 640×360 and 844×390 using HSK_RESIDENT_SHOTS and ROAD_WIDE=1. The real-device experience and unaided player outcomes require human testing.
