# Classic 150: compulsory written course

This is the numbered classic HSK 1 inventory, **not** the game's 300-word spoken route, a current HSK exam specification, or a list of 150 different characters. The first four pages of [the publisher's original numbered list](https://www.chinesetest.cn/userfiles/file/cihui.pdf) are the source. Keep its numbering; 哪/哪儿, 那/那儿 and 这/这儿 are distinct readings/forms, but each pair is one printed entry. The 153 printed forms contain 178 distinct glyphs. Seven spellings absent verbatim from the game's road word bank carry local reading glosses. These entries are not an instruction to add spoken words or marks.

The data retain every `kRSUnicode` value for each glyph: [the Unicode 15.1 release](https://www.unicode.org/versions/components-15.1.0.html), [the versioned radical index](https://github.com/unicode-org/unicodetools/blob/main/unicodetools/data/ucd/15.1.0/Unihan/kRSUnicode.txt) and [radical-to-ideograph map](https://github.com/unicode-org/unicodetools/blob/main/unicodetools/data/ucd/15.1.0/CJKRadicals.txt). Git blob identifiers in the data pin both input files. An index such as `140.6` is an index and residual stroke count, **not** a decomposition, an etymology or a standalone reading. For 习 and 睡 the upstream data carry more than one value. Choosing the first index for counting gives 81 distinct dictionary indices. A dictionary head such as 邑 or 阜 is not necessarily the drawn component: the right-hand 阝 of 那 and left-hand 阝 of 院 must be taught in context. Never synthesize a pinyin reading for a component. Unicode data terms accompany the selected records.

Run `python3 tools/audit_classic_written.py` offline, or add `--sources cihui.pdf Unihan.zip CJKRadicals.txt` to compare every numbered headword and value to the complete pinned inputs. The source PDF and the [official Unihan archive](https://www.unicode.org/Public/15.1.0/ucd/Unihan.zip) and [CJKRadicals.txt](https://www.unicode.org/Public/15.1.0/ucd/CJKRadicals.txt) are checksum-verified and are not packaged in the game. This checks both the source inventory and the scheduled spacing, **not** a player’s progress or a played route. Do not award credit from installed content, a visited room, an old story score, or the optional Practice notebook.

## What the player actually does

The complete recovery itinerary is woven into the existing orange-bubble residents from Hangzhou through Hongyadong. The same written course starts on the main route in Pudong, Shanghai and Suzhou; see the nine-chapter schedule below. A contact presents zero to three brief models and zero to four reviews, at most six written actions in total. Each ordinary first encounter and its retrieval are separated by at least one intervening resident and a different room. Pause here closes the conversation; talking to the resident again resumes the unfinished work. The ordinary room exit does not open simply because the player dismissed a card.

* Every printed spelling shows Hanzi, established pinyin and meaning on the shared Hanzi card. Meaning-to-form recognition or ordered reconstruction checks all 153 spellings, requiring **both** forms of each of the three printed doublets to count their one headword. The 83 single-glyph word answers also test those 83 characters. Another 95 character clozes retrieve the other glyphs from the words in which they were taught.
* Each of the 81 primary lookup groups has a concrete character, dictionary head and teaching note. Questions show the full anchor character rather than asking about a bare ambiguous shape. The data retain alternate indices; an alternate valid index cannot be a distractor. Twenty separately modelled shape contrasts include 氵/冫, 刀/刂, 口/囗, and left/right 阝. They are visual comparisons, not invented pronunciations or an etymology test. See [Unicode UAX #38](https://www.unicode.org/reports/tr38/) for what a radical-stroke index represents.
* The independent versioned WordBook ledger distinguishes an acknowledged model, first retrieval response and eventual correct retrieval. A correction leaves the first miss intact. Seeing a new contact, completing a minigame, or opening the optional workbook never awards written success. The course does not change the established 300-word/48-pattern spoken ledger or a prior Wuhan boss score. Finishing the itinerary now requires genuine written and spoken completion. A player with a previously awarded Chongqing ending retains it without receiving retroactive learning marks, and can return for the reading route.
* Resuming a sparse older save at a later resident shows missing models before that resident’s review, including enough modelled distractors for a genuine choice. This is catch-up, not a new progress award. Repeated conversations skip already completed material.

## Verification boundaries

Run with a separate empty `XDG_DATA_HOME` for each test and `PUDONG_TEST=1`.
* `tests/road_residents.gd`: answers real shared cards across the 116 mapped encounters plus the deferred grammar recovery. Chapters 4–7 use the resident interaction in the game map; Chapters 8–9 use real panels by ID. Tests all written counts and preserves the separate spoken counts. This is not a continuous New Game-to-ending walk.
* `tests/onward_campaign.gd`: the physical Wuhan-to-mountain handoff, 39 late-chapter resident stops, summit, Chongqing and return. Explicitly distinguishes seeded earlier coverage from the played late route.
* `tests/qa_classic_written_adversary.gd`: pause/resume, forward gate, sparse late save, wrong-then-right, optional notebook isolation, preview-file immutability and legacy ending. `tests/hangzhou_resident_activities.gd` checks all four physical minigames still enter the canonical resident, without learning credits; the full resident test checks the subsequent lessons.

## Nine-chapter reading progression

The 116 road contacts are still the complete, backward-compatible catch-up route. A new journey now starts the **same course** at 46 earlier story interactions: the arrivals guide and baggage claim; Shanghai's hotel, garden, ferry and railway; and Suzhou's reunion, meals, garden, canal and departure. Reading a sign or talking to someone does not give marks: learners acknowledge models, and only correct retrievals clear requirements. No need to find an optional notebook, no second set of completion flags, no retroactive rewards. The unchanged v1 keys mean a late resident skips a model or test already completed in the airport, and still teaches a player who arrived on an older save without it.

| Chapter | Story reading stops | First models | Distinct required retrievals | Of these, word assemblies |
|---|---:|---:|---:|---:|
| 1 · Pudong | 10 | 16 | 9 | 1 |
| 2 · Shanghai | 25 | 34 | 36 | 2 |
| 3 · Suzhou | 11 | 12 | 14 | 2 |
| 4 · Hangzhou | 18 | 37 | 29 | 1 |
| 5 · Huangshan | 19 | 36 | 48 | 4 |
| 6 · Jingdezhen | 18 | 30 | 53 | 1 |
| 7 · Wuhan | 22 | 43 | 52 | 2 |
| 8 · Zhangjiajie | 21 | 38 | 47 | 2 |
| 9 · Chongqing | 18 | 8 | 61 | 3 |
| **Total** | **162** | **254** | **349** | **18** |

This is the authored first-delivery distribution when all linked conversations are played, not a quota imposed by entering a chapter. Players can visit Suzhou's market and garden in either order. No turn on one branch requires study on the other. A skipped encounter is still covered downstream, without a bonus mark. Early turns have one to three study/retrieval targets; later contacts retain their original cap. Chongqing emphasizes consolidation rather than a large packet of previously unseen characters.

At the airport, for example, the arrivals guide shows 水 and 中国; the documents desk later asks the player to recognise 水, and at immigration the player reconstructs 中国 in order. A wrong second character is a first miss for the **word**, not halfway credit. Eighteen selected words now use character-by-character reconstruction on the established Hanzi card instead of whole-word recognition. It is written production from a character bank, **not** freehand handwriting or stroke-order assessment. Choices contain only modelled glyphs. Twenty-four contextual word/grammar examples supplement the reading model only when the surrounding vocabulary is already known. Pinyin and translations stay on the model; they do not reveal the answer during recall. The existing 83 resident rule-and-model frames now also keep their worked example, pinyin and English on the rule card itself. A rule is still shown only after its model words are known; it creates no additional scored turn.

Reproduce the matrix with `python3 tools/audit_spaced_written.py`. Run `tests/early_written_spread.gd` with a disposable empty `XDG_DATA_HOME` and `PUDONG_TEST=1`; `PHONE_VIEW=1` uses simulated touch. The test opens the first contact in its real scene, then dispatches the actual early beats in order. It checks partial words, wrong-then-right, persisted first attempts, no double marks and no changes to spoken scores. It is not a continuous full-game walk.

### Contextual written sources (Hangzhou, Huangshan and Jingdezhen)

These three chapters contain 55 resident encounters. Their 84 scheduled word models occur in the local conversation or in a short, authored reading source tied to its action. Examples: the Longjing packet tags use 元, while Fang Lin quotes the same prices using 块; a hiker seeking a doctor meets 医生, which the player recognises again at the clinic; the family reads the sample book in the porcelain showroom, while the lunch customer talks about 菜. The spoken targets, Wen's photograph and onward story gates are unchanged.

Each source has a brief heading, a situational caption and one or more short Chinese excerpts with English glosses. The existing Hanzi card can show a worked excerpt only if its other words are known. Quotes are not new spoken targets. A few relevant, delayed recognition prompts refer to the object currently in use; other delayed prompts belong to the player's travel notes, not to a new demand by an NPC. If the original model was acknowledged after this update, ordinary recognition can recall its saved source. Legacy results keep their original keys; no source or grade is inferred from visiting a room.

Run `python3 tools/audit_contextual_written.py` for contact-by-contact source membership and blind-prompt checks, together with the full schedule audit above. Run `tests/contextual_written_encounters.gd` on desktop and with `PHONE_VIEW=1` to exercise a returning learner's real controls in Longjing, Huangshan and Jingdezhen.
