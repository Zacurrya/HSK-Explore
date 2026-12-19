# NPC dialogue, learning and scene ownership

Status: version 2 catalogue migration. The content move preserves existing payloads and IDs. See Validation below for the scope of tests; a full game regression is still required before merging.

## Editing dialogue

All registered authored text now lives in 10 canonical files: `assets/data/chapter_01_arrival/dialogue.json` through `chapter_09_chongqing/dialogue.json`, plus `assets/data/shared/dialogue.json`. The manifest `assets/data/dialogue_catalog.json` lists these files only. Each has `version: 2` and a `records` array. Every record has `id`, `kind`, `status`, and `data`.

| Kind | Purpose |
| --- | --- |
| encounter | NPC with its existing dialogue_id; active entries resolve by dialogue_id |
| resident | Required road contact, retaining its existing id and dedicated lesson/progress behavior |
| line | Named authored string retrieved by text_line(id), for bespoke cinematic/feature controllers |
| table | Named route, lesson or feature data; access with document(key), omitting the table/ prefix |

Draft encounters use status `draft`, an internal `draft/<dialogue_id>` record ID, and the unchanged original dialogue_id. Drafts may describe a promoted encounter but are never dispatched as live dialogue. A table can reference an encounter or resident via `{"$record":"stable-id"}`; it must not contain a second editable copy. The catalogue materializes copies for existing controllers; changing a returned dictionary cannot change the canonical registry.

Example: the hotel content is record `table/chapter_02_shanghai/hotel_dialogue` in `chapter_02_shanghai/dialogue.json`. The airport and Shanghai optional contacts are indexed by their existing IDs; edits belong to the encounter records, not the reference in the shared neighbours table.

The original Act 1 scripted curriculum (`table/curriculum_act1`), later chapter clue proposal (`table/hsk1_chapters_04_07_plan`, draft), Hanzi teaching prompts, written-route examples, radical notes, shape contrasts and compound explanations also live in the shared dialogue file. Dictionaries, character glyph/illustration catalogues, audio clip manifests (including transcript lookup keys), written inventories, room ordering and geography references remain independent because they are not authored conversations or lesson sequences. Do not add playable dialogue to those files.

Keep the existing beat dispatch and save ownership unchanged. The shared catalogue is a data owner, not a new game-session or grading owner. Specialized payloads still use their existing controller-specific fields for now; do not put new authored text into those controllers.

## Single ownership

- The catalogue loads all chapter records once. It exposes only active encounter records to the optional NPC dispatcher. Draft, required resident, line and feature table records are distinct semantic types in the same schema; there are no separate legacy source lists. Existing scene IDs, lesson sequence arrays and save keys remain unchanged.
- Node2D NPCs and fixture children in the saved .tscn own positions. Nodes have dialogue_id metadata. LocationHost resolves the node and supplies the world-space feet position (including world origin). JSON coordinates are retained temporarily for compatibility/editor recipes and must not be treated as authoritative for migrated encounters.
- WordBook owns introductions, grade history, spacing, context, HSK-core coverage and the new dialogue_completed section. Existing street and visited_suzhou sections retain compatibility and narrative flags. IDs are fixed strings; do not regenerate them from coordinates or reorder them. A conversation completion is not a correct recall. Optional reviews may be repeated. New prompts get a new token; retry uses the same token. The legacy Chapter 1 summary remains separate.
- Scene actors use the existing traveller sheets and shared renderer style; existing native Suzhou locals retain their sprite nodes. Animated crowd actors have native starting transforms, route metadata, speed and lane; WalkingPassenger animates an existing node rather than drawing a duplicate. Movement and path-following are runtime behaviour, not placement.
- Native NPC placement changes cover link walk, terminal/baggage, night street, Hongqiao, hotel corridor, Yu Garden and East Nanjing Road, immigration and checkpoint locations. 40 moving crowd actors plus 23 stationary immigration guests are authored. Three checkpoint bosses and named Shanghai story characters use scene actors.

## Remaining migration

- Some old airport optional NPCs are scene-authored interaction anchors over an existing visual in a background/fixture, not independently editable full character sprites. Move those visuals into the actor nodes when replacing the old background. Preserve alignment of marker and visual.
- Lin Tao's companion initial placement and legacy cinematic/boat actors, seated cabin figures, and some renderer fallback figures still use old runtime paths. Immigration's two moving counter/exit guests already follow native markers but their rendering is legacy. Complete these in a visual regression pass; do not delete the only visible actor. All new NPCs must be native scene nodes.
- Some bespoke text callbacks and chapter-specific challenges still construct text or beats in scripts. Their authored tables use the catalogue now; remaining inline text should be migrated into named line/sequence records when editing those stories, without changing pacing or answer acceptance. Existing distinct controller payloads are preserved rather than pretending to run all text through LessonSequence. Existing one-shot grading paths still use the WordBook API without prompt IDs; migrate retries to prompt IDs. Some old chapter/object progress is stored in separate narrative save sections by design.
- Native scenes are authoritative and the editor generator is non-destructive. The older editor recipe files do not include all newly authored actors; restoring an absent scene from its old recipe requires reapplying NPC nodes from the committed scene. Do not regenerate an existing native scene to erase them.

## Validation

Run Godot import, tests/native_locations.gd, tests/npc_dialogue_tracking.gd and the existing Pudong/Shanghai/Suzhou/checkout/travel tests in separate disposable saves. Verify that moving an NPC moves its bubble and interaction, no double sprites, no stuck orange bubble, collision/foreground ordering, crowd path/visibility on reload, skipped optional encounters, and correct first-attempt stats. Run `python tools/audit_dialogue_catalog.py` and `godot --headless --script tests/dialogue_registry.gd` for data/lookup regressions. The registry smoke test and static written curriculum audits run without imported gameplay assets. Full gameplay and desktop/mobile visual parity require the complete project and imports.

## Editable interaction bubble component

Drag scenes/shared/interaction_bubble.tscn from the FileSystem into the scene tree as a child of an NPC or prop. Set kind (white/blue/orange), dialogue_id for an authored optional encounter or vocabulary_word for an object, and interaction_offset and interaction_radius for the object's feet anchor. NPC dialogue lookup prefers the actor's metadata ID and falls back to the component's parent. Existing optional encounters (47), checkpoint bosses (3), selected required NPC prompts and 33 object markers are saved component instances. Move the actor or object parent in the editor to move its child bubble. Object markers are under Discoveries and may be reparented to the fixture while retaining their world position. The airport floors are native TileMapLayer nodes using airport_native.tres. Story room keys drive the selected orange prompts; immigration queue markers remain separate. Special moving/cinematic and other legacy story prompts still use renderer fallbacks. No runtime static placement is added.

Officer Xu uses only five short rehearsed sentence patterns. WordBook records sentence practice separately from vocabulary hits, and older saves receive a worked example and an unscored reconstruction for each unpractised pattern before the first checkpoint. The immigration dialogue and baggage/counting sequence teach component phrases before their full sentence. Tests cover the restored floor layer and scene-bound interaction positions; Godot execution is still required.
