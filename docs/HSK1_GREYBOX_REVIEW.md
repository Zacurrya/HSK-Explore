# Seven-chapter HSK 1 greybox pass

Chapters 1–3 retain their existing native scenes and art; their live lesson arrays were revised rather than replaced. Chapters 4–7 are asset-free native scene drafts (not connected to the story runtime). All 90 authored draft encounters are mapped to scene NPCs, with repeated actors consolidated per scene and every dialogue ID retained. Rail arrival placeholders are ambient and ungraded. No real-world interior or mountain route is represented; these are fictional floor plans. Existing art is not referenced by the new scenes.

Open the saved .tscn files in the Godot Local editor. Each scene contains native editable floor geometry, collision and walkable regions, spawn and exit markers, and placeholder NPCs. Exit markers are planning links, not functional transitions; the shared host resolves the new keys but the existing route has not been changed. Floors 1–5 of the tower are separate transition scenes. Contiguous rooms, paths, courtyards and corridors remain in the same scene. The draft layouts use different topology families with two-axis circulation, central obstacles and alternative routes; rooms are intentionally untextured. This describes the original greybox milestone. Recover lost native scenes from version control. Recipe coordinates are not loaded at runtime.

## Curriculum audit

- Arrival: early component recognition (country, person, mouth), question-word recall before full question, independent possession phrase. Existing first boss is already restricted to rehearsed one-clause patterns. Clarify the single-word water prompt.
- Shanghai: the dream already teaches optional de with close relations; add independent waiting/location construction. Garden and Bund already teach descriptive/associative de, time placement and ongoing actions; add transfer recalls. Model the ticket classifier phrase before the longer ticket construction.
- Suzhou: written he/she component contrast and a separate pronoun sentence; explicit plural suffix teaching and look/see contrast; add a complete restaurant sentence after fill-in practice. Clarify single-word blank prompts in the finale. The current live finale still names Hong Kong; changing it safely requires cinematic, stamp-book, clue and travel-state migration, so the drafted Beijing/Hangzhou route is not linked prematurely.
- Chapters 4–7: reviewed all 90 encounters. Their target groups contain 0–3 entries; however new target count must be calculated against WordBook. Original independent-context prompts were design activities, not reliably gradeable, sometimes containing the answer. Keep these as designer_activity, add explicitly scoped production drafts and accepted token arrays when possible, and retain the variable boss activities as ungraded design until their fixtures and validators exist. Added focused character/grammar notes and early cross-chapter delayed review pools. Some production drafts rehearse the model rather than transfer to a new context; these need fixture-driven variants. Do not claim all 300 words have runtime exposure or recall. The existing 85-word recovery ledger is still required. Validate every token and compound, alternative word order, and every meaning before runtime registration. Model/recall cards must remain separate; unknown compounds must be taught before they appear in a graded sentence. Never display designer_activity or English clue solutions to the learner.

## Native location index

| Chapter | Scene | NPC placeholders | Draft encounter IDs |
|---|---|---:|---:|
| 4 | hangzhou_station | 3 | 3 |
| 4 | hangzhou_guesthouse_lane | 1 | 1 |
| 4 | hangzhou_guesthouse | 10 | 15 |
| 4 | west_lake_walk | 3 | 3 |
| 4 | longjing_tea_village | 5 | 6 |
| 4 | longjing_tea_shop | 6 | 8 |
| 5 | huangshan_rail_arrival | 1 | 0 |
| 5 | huangshan_lodge | 6 | 7 |
| 5 | huangshan_trailhead | 4 | 4 |
| 5 | huangshan_shelter | 5 | 7 |
| 5 | huangshan_clinic | 1 | 1 |
| 5 | huangshan_summit | 1 | 1 |
| 6 | jingdezhen_station | 1 | 0 |
| 6 | ceramics_district | 3 | 3 |
| 6 | porcelain_workshop | 5 | 5 |
| 6 | porcelain_showroom | 2 | 2 |
| 6 | jingdezhen_lunch_shop | 3 | 3 |
| 6 | kiln_courtyard | 2 | 2 |
| 7 | wuhan_station | 1 | 0 |
| 7 | wuhan_campus | 4 | 4 |
| 7 | campus_cafe | 1 | 2 |
| 7 | campus_classroom | 1 | 2 |
| 7 | wuhan_library | 1 | 1 |
| 7 | wuhan_lakeside | 2 | 3 |
| 7 | campus_cinema | 1 | 1 |
| 7 | yellow_crane_approach | 1 | 1 |
| 7 | yellow_crane_floor_01 | 1 | 1 |
| 7 | yellow_crane_floor_02 | 1 | 1 |
| 7 | yellow_crane_floor_03 | 1 | 1 |
| 7 | yellow_crane_floor_04 | 1 | 1 |
| 7 | yellow_crane_floor_05 | 1 | 1 |

## Verification

Generator-time flood fill checked the connected walkable cells of every new scene; each actor and exit was assigned a distinct clear interior tile. Native Godot import, editor visual inspection, actual collision/player movement, transitions, dialogue adapter, voice/audio, and runtime tests have not been executed. Current chapter 1–3 save keys and scene geometry are unchanged. Run native_locations and chapter regressions before merging into a release. No new asset dependencies or runtime drawing code are introduced.

### Follow-up vocabulary coverage

All 215 distinct assigned core targets in chapters 4–7 have an immediate vocabulary recall and at least one later draft review-pool entry. The largest target group contains three items. This is coverage of authored opportunities, not proof of actual exposure, scheduling, grading or mastery. Added four previously missing delayed targets (再、一下、做、老师) and fifteen additional worked examples with separate production prompts. Prerequisite checks are still required before runtime assessments.

## Wuhan modern commercial districts

Added five optional, asset-free locations: Dream Plaza ground floor, upper gallery and food/leisure floor; Optics Valley pedestrian streets and elevated skybridge. The campus contains two optional metro destination markers, with reciprocal return markers; no physical adjacency is implied. Mall upper gallery has a non-walkable central atrium and two independent routes around it; the street has multiple plazas, cross lanes and two stair connections to the elevated level. These are compressed fictional layouts, not a surveyed reproduction or actual floor-directory information. Wushang Dream Plaza (武商梦时代) is reported at about 800,000 square metres total commercial building area by Wuhan government (https://www.wuhan.gov.cn/wwwz/ywwz_1/H_1/NWP/202205/t20220506_1966457.shtml); the city's official reporting also identifies World City Optics Valley Pedestrian Street (https://english.wuhan.gov.cn/H_1/NWP/202610/t20261010_2858464.shtml).

- dream_plaza_ground_floor: 4 optional review NPCs, 3 planned exits.
- dream_plaza_upper_gallery: 3 optional review NPCs, 3 planned exits.
- dream_plaza_food_entertainment: 3 optional review NPCs, 1 planned exits.
- optics_valley_pedestrian_street: 4 optional review NPCs, 3 planned exits.
- optics_valley_skybridge: 2 optional review NPCs, 2 planned exits.

The 16 additional NPCs only review previously introduced vocabulary and grammar (prices, classifiers, directions, food, social plans and progressive actions), with explicit accepted-token arrays and prerequisite gating required before integration. No required syllabus targets, new purchases, story flags or boss prerequisites added. Flood fill validated all walkable cells and placements; Godot import and actual transitions/interaction are not tested or implemented. Restore-only editor generator uses the updated recipe.

### Geographic revision

See [WUHAN_GEOGRAPHY.md](WUHAN_GEOGRAPHY.md). Dream Plaza now has distinct A/B/C circulation, West/East Streets, a B-zone atrium and an additional L8 snow leisure draft; Optics Valley has the documented Modern–Spanish–Italian–German–French west-to-east sequence. The campus and tower approach use real geographical anchors. This supersedes the generic mall and street labels above. Exterior geography is source-backed; interiors and elevation connections remain compressed and fictional.

### Dialogue and bubble revision

All 37 chapters 4–7 greybox locations now include saved instances of the shared interaction bubble (orange required, blue optional, white ambient). Repeated encounters retain ordered IDs on the actor and bubble; no overlapping indicators. The restore-only generator preserves this setup. The location host supports proximity visibility when a greybox is selected. This is not a live story-route or dialogue dispatch integration: draft sequences remain separate from the main ChapterRoute until progression and known-token checks are implemented. The revised draft includes contextual production, explicit Hanzi component notes, and concrete review-only challenge prompts with accepted tokens. Run `godot --headless --script tests/hsk1_greybox_dialogue.gd` to validate the saved nodes and coverage; runtime lesson sequencing and audio remain untested.

The ferry and Oriental Pearl Tower concept sheets are visual composition references only, not gameplay tile atlases. Preserve the ferry deck, plaza, lobby and observation deck designs when authoring future modular art; do not import the rejected atlases.

### Ambient population pass

Added 115 authored greybox ambient characters across all 37 later locations and gave the 3 existing arrival staff actual dialogue. Each has a white native bubble and a stable fact ID registered in the shared dialogue catalog. Dialogue is optional, short, non-graded and mostly fictional local observations rather than unsourced historical claims. Placement uses collision-clear cells in the largest movement-connected area, spaced away from other actors and route markers. The restore-only editor generator retains the ambient IDs. Story progression into the later chapters remains unwired; normal fact interactions can run through the existing dialogue catalog when those locations are active. Godot rendering and gameplay tests remain unverified.
