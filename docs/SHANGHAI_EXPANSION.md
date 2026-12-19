# Chapter 2 expansion proposal — Two sides of Shanghai

Status: initial playable expansion authored in native scenes; Godot import and playtesting pending. Original proposal below is retained as design context. Read AGENTS.md and DESIGN_RULES.md. Preserve the current Chapter 1 arrival and Chapter 2 hotel/night shop, the dream of Lin Tao, and the later Hongqiao/Suzhou route. The player and Lin Tao have not physically met until Suzhou. No boss clue, passport reveal or stamp book until the Suzhou finale. The Oriental Pearl Tower is a reflective Shanghai landmark finale, not an HSK major boss.

## Current curriculum assessment

Read the chapter_routes, crossings, curriculum_act1, language and hsk1_chapters_04_07_plan tables in assets/data/shared/dialogue.json; the Suzhou story table in assets/data/chapter_03_suzhou/dialogue.json; and assets/data/vocabulary.json. Current morning sequence: hotel breakfast (面条、吃、碗), receptionist (早上好), East Nanjing Road to Yuyuan via Line 10 (去、豫园、入口、站、出口), pond (鱼、看、正在), koi (游泳), departure (外滩), bike, Bund (河、船), return and Line 10 to Hongqiao (要、张、火车). Preserve existing recall and exact word boundaries. Do not teach 看见 early: reserve the contrast with 看 for the Suzhou boat challenge as planned. The project uses a 300-item HSK 1 ledger; prior coverage is static evidence, not mastery. The existing plan has 215 later allocations and 85 earlier-evidence recovery items. Some records (e.g. 和, 那, 里) appear in the older playable material despite their later allocations; audit fresh-save introductions before counting new targets.

## Geographic design references

- The native Yuyuan Bazaar scene uses one continuous street-level market backdrop, `assets/art/backgrounds/yuyuan_bazaar_street.png`. Its shop arcades, dark layered roofs and warm storefronts draw on [Shanghai's municipal Yuyuan Bazaar guide](https://english.shanghai.gov.cn/en-PlanANightOut/20231206/04f4626499ef46cab5a5862e577e3c68.html); the foreground teahouse and zigzag bridge reference [Huxinting and the Jiuqu Bridge](https://english.shanghai.gov.cn/en-Latest-WhatsNew/20250815/6ff634b100c642ccaefed811cf08d659.html). The art is an original, compressed streetscape, not a photographic reconstruction.
- Yu Garden is a walled classical garden distinct from the public bazaar and Nine-Turn Bridge/Huxinting teahouse area. Use Grand Rockery, dragon walls, moon gates, Exquisite Jade Rock, koi water and covered walkways as distinct motifs; paths compressed and fictionalized, not a survey map. https://www.shanghaitourism.org/yu-garden-shanghai/ and https://www.yuyuantm.com.cn/brand/business.html
- Huangpu River divides Puxi (west, historic Bund) and Pudong (east, Lujiazui). The Dongjin pedestrian ferry links East Jinling Road pier to Dongchang Road pier; take it during daytime and return the rental bicycle first. Ferry and river crossing are not a bridge or sightseeing cruise. https://english.shanghai.gov.cn/en-Individuals-Transportation-PublicTransport/20260813/474fc35ff5a54d51aeeb68b2cb981088.html
- Oriental Pearl Tower is in Lujiazui, with 263m observation deck and 259m glass corridor. Main cinematic looks west across the Huangpu towards the Bund, not towards the exterior of the tower itself. https://www.meet-in-shanghai.net/en/pudong-new-area/the-oriental-pearl-tv-tower-341119/
- Line 2 runs west from Lujiazui via East Nanjing Road to Hongqiao Railway Station. To preserve the existing playable Line 10 branch, proposed route is Line 2 one stop to East Nanjing Road then change to Line 10; optional future direct Line 2 alternative. Do not buy a second physical ticket inside a paid transfer. Preserve existing 要/张 lesson as initial Lujiazui ticket purchase; station readers and gates must reflect the chosen route. https://www.metroman.cn/en/cities/shanghai/lines/line-2 and https://www.metroman.cn/en/cities/shanghai/guide
- No real-time fares, opening hours or rail schedules are asserted by the game. Move the fictional train booking to evening so that a late-afternoon/golden-hour observation scene can coexist with arriving in Suzhou that evening.

## Route and story

1. Morning hotel and existing Line 10 journey remain. Tao asks for pictures from both banks of the Huangpu, teasing that the view changes when you cross. He is a friend, not openly teaching; his messages are English except learned Mandarin where appropriate.
2. Yu Garden Bazaar: outdoor lanes, snack vendors, Huxinting, Nine-Turn Bridge and ticket gate. A visitor is trying to locate the garden entrance. The player helps read a sign and points to the correct side. Teach 找、这边、那边 in separate natural encounters, with independent recall. Use known 入口/出口、哪儿、在.
3. Paid garden: retain original pond and koi story with Mr Wu. Expand into contiguous courtyards, covered paths, dragon walls, Grand Rockery and Jade Rock. Find viewpoints shown on a tourist's photo card. Teach 好看 at Jade Rock and 漂亮 at the garden pavilion; use known 很、大、小、看、正在、鱼、游泳. No 看见 yet. Optional cultural dialogue on garden design, no required extra vocabulary. Revisit spatial pointing on a second path.
4. Garden exit and street: preserve 外滩, reuse cycle system with clear bike lanes and docking area; walk the historic Bund. Keep existing 河、船 and 我正在看船 photo. Tao replies that his grandfather rode the ferry, then asks what the Bund looks like from the other side. Return bike before boarding.
5. East Jinling Road ferry pier: ask for a pedestrian ticket; review 买、票、钱、块、几、张 (teach 张 here if not learned; retain old west_hall as review). A local points out the ferry. Use 我坐船去浦东 after introducing 浦东 if absent. Teach 到 on arrival (船到了 after 了 is established), not every movement synonym at once.
6. Ferry deck: short animated crossing, walkable deck if feasible, river and boats move as scenery. Reuse 河、船、坐、去、在 and earlier pointing phrases. Find the west bank on the return-looking side. Introduce proper name 陆家嘴 with signage at Dongchang Road pier. Do not use 看见 as a teaching target.
7. Lujiazui riverside path and pedestrian elevated walkways: explore contemporary plazas and towers, with an optional photograph of the three skyscrapers. Teach 今天 and 下午 in a visitor's plans; teach 现在 from phone/clock interaction at a separate stop; recall existing 点/分钟 if known or provide short contextual recovery. Tao asks whether the player still has time before the train.
8. Oriental Pearl Tower entrance: proper name 东方明珠塔, review ticket purchase and numbers. At elevator panel, teach 上 and 下 (and optional supplementary 楼 as needed for signage, not a required HSK target). Use 263 on signs as location information rather than testing unintroduced large-number grammar. Show brief elevator transition.
9. Observation deck: read west-facing picture/map, point to 外滩 and say 外滩在那边。 / 上海很漂亮。 Return to actual window viewpoint and trigger cinematic from player eye level. Optional 259m glass walkway with safe solid-floor alternative. Offer first-person west-facing sunset-inspired shot, no player hand/face, no tower exterior in its own view. The generated concept art is illustrative, not a geometrically exact view from 263m; final asset should use steeper downward perspective and small-scale boats/buildings. Target asset path assets/art/cinematics/shanghai/pearl_tower_observation_west.png (not committed). Tao receives the photo and responds: “You actually went across? Not bad. Don't miss the train — I'll see you in Suzhou.” Teach 回 as player heads back west, not 去/回 as exact synonyms.
10. Leave tower, Line 2 to East Nanjing Road, transfer to Line 10 for Hongqiao; reuse existing station and train tasks with correct direction and no second fare. Preserve 火车, passport, numbers and ticket/seat recall at Hongqiao. Keep original Suzhou arrival/night and subsequent challenge.

## Planned required stops and recall

| Stop | New or recovery targets (max 3 at a stop) | Independent use |
| --- | --- | --- |
| Bazaar visitor | 找 | Find a requested entrance or person |
| Bridge approach | 这边、那边 | Point to correct gate from a visitor's request |
| Existing garden pond / koi | existing 鱼、看、正在 then 游泳 | Keep original recall and sentence order |
| Jade Rock | 好看 | Describe a rock or pavilion |
| Pavilion | 漂亮 | Describe view, reuse 很 |
| Garden exit and Bund | existing 外滩、河、船 in original stops | Match river/boat and send photo |
| Ferry ticket | 张 if not known; review 买、票、钱、块、坐 | Build ticket request or select fare |
| Ferry arrival | 到 | Identify arrival from announcement |
| Lujiazui visitor | 今天、下午 | Choose when a visitor plans to go |
| Clock/phone | 现在 | Ask or read current time; distinguish 正在 + action |
| Tower lift | 上、下 | Choose up/down based on sign, do not require memorizing actual floor plan |
| Observation deck | review only | Describe the view and point to the correct bank |
| Tower exit | 回 | Choose return route in a short exchange |
| Metro and Hongqiao | existing 要、张、火车, 护照, number and carriage checks | Keep required old tasks and spaced recall |

New place names (陆家嘴、东方明珠塔、黄浦江) are map/sign proper names, not core targets; support pinyin and optional audio. 河、船、鱼、游泳、桥、外滩 are existing story vocabulary outside the exact 300-word list. Do not count them as core progress. Retain pinyin above Hanzi, separate dialogue/flashcard/recall, literal and natural gloss only on teaching cards, not on future clue cards. Immediate first-attempt recall plus later recall at ferry/deck/Hongqiao, corrections nonblocking. Introduce no more than three genuinely unseen targets per encounter. Character formation: 辶 in 到? No — 到 is not a 辶 character; do not infer etymology. Teach 上/下 as position diagrams, 氵 in 河 as a common water component, and existing 看 component note in context; avoid inventing etymology. Teach 这边/那边 as demonstrative + side, while 这/那 and 边 have distinct word uses. Character note on 边 is optional unless it becomes an explicit target; do not count it as an introduced core word automatically.

## Ledger proposal (pending implementation)

These 12 exact core entries would move from their planned later first required encounter to Chapter 2 if the fresh-save audit confirms they are not already taught. The later encounters stay as spaced review. No change to the canonical 300 count; this draft does not modify the current ledger until route implementation. Do not make all 12 mandatory new cards in one visit; distribute at stops as above.

| Word | Current ledger allocation | Proposed allocation |
| --- | --- | --- |
| 这边 | 4 · Station & clue recovery | Chapter 2 first required introduction if not previously known; retain later encounter as review |
| 那边 | 4 · Station & clue recovery | Chapter 2 first required introduction if not previously known; retain later encounter as review |
| 找 | 4 · Station & clue recovery | Chapter 2 first required introduction if not previously known; retain later encounter as review |
| 好看 | 4 · Lakeside & neighbours | Chapter 2 first required introduction if not previously known; retain later encounter as review |
| 漂亮 | 4 · Lakeside & neighbours | Chapter 2 first required introduction if not previously known; retain later encounter as review |
| 今天 | 4 · Guesthouse check-in | Chapter 2 first required introduction if not previously known; retain later encounter as review |
| 下午 | 4 · Breakfast & household routine | Chapter 2 first required introduction if not previously known; retain later encounter as review |
| 现在 | 5 · Lodge schedule | Chapter 2 first required introduction if not previously known; retain later encounter as review |
| 上 | 5 · Trail signs and paths | Chapter 2 first required introduction if not previously known; retain later encounter as review |
| 下 | 5 · Trail signs and paths | Chapter 2 first required introduction if not previously known; retain later encounter as review |
| 到 | 6 · Delivery & phone | Chapter 2 first required introduction if not previously known; retain later encounter as review |
| 回 | 6 · Delivery & phone | Chapter 2 first required introduction if not previously known; retain later encounter as review |

The first Suzhou clue requires 找; this earlier introduction improves it, but keep the luggage-search recovery if missed. Do not shift 看见 from Suzhou or 想/要 restaurant focus out of its planned story. Review 在、他、她 and 们 in the existing subsequent contexts rather than preempting their character notes. The later ledger still accounts for all 300; when implementing, atomically update allocations, chapter-group lists and counts and add earlier evidence references.

## Implementation notes

Expand existing day_garden as an editor-authored contiguous native location, keeping original pond and entry/exit markers. Separate bazaar, ticketed garden, ferry pier if physically transitioned, ferry deck, Pudong outdoor district and tower interior/deck only when there is an actual transition; connected outdoor areas remain a single location with subassemblies. Native 32px tiles, 640×360 presentation, no runtime static geometry creation. Prefer descriptive scene filenames for new assets. Add chapter-specific route JSON, reusable ferry transit component and tower cinematic controller; avoid adding story branches to game_session.gd. Preserve old route IDs pond/koi/leave_garden/bund/return/west_hall/west_train/rail and migrate existing checkpoint behavior deliberately. Existing saves at return or later can opt to revisit new landmarks; do not force a replay or reset vocabulary. No permanent gates on incorrect recall, and provide a no-cost story fallback for budget-sensitive tickets. Add test covering fresh/migrated saves, wrong answers, all exit paths, return bike, ticket purchase once, ferry/deck loading, tower viewpoint, metro transfer, final station handoff and coverage ledger. No runtime implementation or Godot testing in this draft.

## Implemented first pass

The bazaar, ticketed garden, Bund promenade, ferry deck, Lujiazui, tower lobby and observation deck are committed. Garden and Bund retain their original first screen and expand into 1920-wide native locations with deeper courtyards/terraces. Native scene subassemblies have saved TileMapLayers, collision rectangles, NPC sprites, stage-bound interaction bubbles and editable markers. The waterfront cell atlas reuses the existing PNG, preserving the existing larger atlas tiles. Rockery/Jade Rock are provisional editable pixel-cluster props. The garden layout and Bund skyline are stylized, not surveyed. The ferry scene uses a static scenic deck rather than a moving shoreline, and the tower view uses the existing river panorama as a placeholder: replace with accurate elevated west-facing cinematic art. Ferry and tower ticket dialogue is simulated; lift animation, real ferry animation and playable Line 2 transfer remain follow-up work. Existing saves at the old return stage retain their path; new play follows the expanded route. No Godot runtime/visual test has yet been executed.

Grammar: model noun association (豫园的鱼), adjective modifier (漂亮的鱼) versus predicate (鱼很漂亮), and destination modifier (去浦东的票). Model subject + 正在 + verb, then 今天下午 before the verb and 现在 before the progressive action; accept time-first or subject-first variants. Use the same lesson sequence and WordBook practice records; no parallel learning tracker.

The expanded route bypasses the old second metro ticket purchase through the new `west_transfer` stop; existing `return` saves retain the original route. Ticket-destination phrases are reviewed at the Hongqiao rail desk before the conductor assessment. The new maps and scene-bound stage prompts have static regression assertions, including movable NPCs and actual tile layers.


## Bund inland loop

The playable shore remains one native scene. Two marked crossings lead down-screen into a compressed loop inspired by Hankou Road, Middle Jiangxi Road and Fuzhou Road. The old Municipal Council, Metropole Hotel and Fuzhou Mansion inform the façades, while the bookseller offers one optional fact. The actual street plan is not to scale. [Shanghai heritage reference](https://english.shanghai.gov.cn/en-CultureHeritage/20250801/e239e090258a4420a8506557f9c17d9a.html)

The native 1920 × 1235 map uses one uninterrupted 1920 × 211 gameplay panorama. Looking east across the Huangpu, the northern port gives way to the convention hall sphere and Oriental Pearl, the gold Aurora façade and the Jin Mao, World Financial Center and Shanghai Tower cluster, then the southern bend. [Photographic sightline reference](https://commons.wikimedia.org/wiki/File:Shanghai_Skyline_from_the_Bund.jpg). The game art is an original illustration, not a photograph or surveyed map.

- The shore and inland subassemblies use one 32 × 32 TileSet, `assets/tilesets/bund_streets.tres`. All 112 atlas cells have zero margin and spacing; each name and coordinate is in `assets/art/tilesets/bund_streets_index.json`. Terrain, curbs, bicycle markings, traffic islands, lane markings and decorative overlays are independently paintable. The saved TileMapLayer cells in each native scene own the layout.
- Accessible kerb cuts lead past the two-way green track, a planted refuge and four traffic lanes to the second pavement. The track is a stylized game feature, not real-world cycling guidance. Day-cycle riding and the pedestrian ferry remain separate. The vehicles are static at the crossings. The 24 promenade walkers have passing room; 8 more walk the southern pavement and book court.
- Edit `scenes/chapter_02_shanghai/parts/bund_city.tscn` directly; restore its tracked version if the file is lost. Recreate the atlas with `python3 tools/build_bund_streets.py NEW_DIR`. The game needs only the committed PNGs, not external art sources. To re-import the optional full-resolution three-sheet source pack, run `python3 tools/draw_bund_panorama.py SOURCE_DIR NEW_DIR`; compare the output before replacing anything.
- Run `PUDONG_TEST=1 XDG_DATA_HOME=$(mktemp -d) godot --headless --script tests/bund_city.gd` to verify curb-to-curb movement, the book fact, crowd passing, panorama and ferry. Review native 640 × 360 views centered on x = 640 and 1280 along the quay, track, road and historic blocks.
