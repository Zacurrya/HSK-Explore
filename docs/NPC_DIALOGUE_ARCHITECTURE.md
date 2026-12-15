# NPC dialogue, learning and scene ownership

Status: implemented migration in stages; runtime and visual checks remain outstanding. Reviewed the project-owned runtime scripts, editor generators and regression tests at the December 15 main baseline. Read AGENTS.md.

## Single ownership

- assets/data/dialogue_catalog.json registers the existing chapter/region content files. DialogueCatalog resolves stable IDs for 47 airport, street, Hongqiao and Suzhou local encounters. Chapter stories still use the authored beat arrays and LessonSequence dispatcher. Existing bespoke cutscene/callback controllers remain for story-specific actions; the catalogue lists those sources but does not yet index every line.
- Node2D NPCs and fixture children in the saved .tscn own positions. Nodes have dialogue_id metadata. LocationHost resolves the node and supplies the world-space feet position (including world origin). JSON coordinates are retained temporarily for compatibility/editor recipes and must not be treated as authoritative for migrated encounters.
- WordBook owns introductions, grade history, spacing, context, HSK-core coverage and the new dialogue_completed section. Existing street and visited_suzhou sections retain compatibility and narrative flags. IDs are fixed strings; do not regenerate them from coordinates or reorder them. A conversation completion is not a correct recall. Optional reviews may be repeated. New prompts get a new token; retry uses the same token. The legacy Chapter 1 summary remains separate.
- Scene actors use the existing traveller sheets and shared renderer style; existing native Suzhou locals retain their sprite nodes. Animated crowd actors have native starting transforms, route metadata, speed and lane; WalkingPassenger animates an existing node rather than drawing a duplicate. Movement and path-following are runtime behaviour, not placement.
- Native NPC placement changes cover link walk, terminal/baggage, night street, Hongqiao, hotel corridor, Yu Garden and East Nanjing Road, immigration and checkpoint locations. 40 moving crowd actors plus 23 stationary immigration guests are authored. Three checkpoint bosses and named Shanghai story characters use scene actors.

## Remaining migration

- Some old airport optional NPCs are scene-authored interaction anchors over an existing visual in a background/fixture, not independently editable full character sprites. Move those visuals into the actor nodes when replacing the old background. Preserve alignment of marker and visual.
- Lin Tao's companion initial placement and legacy cinematic/boat actors, Recall Guy's temporary appearance, seated cabin figures, and some renderer fallback figures still use old runtime paths. Immigration's two moving counter/exit guests already follow native markers but their rendering is legacy. Complete these in a visual regression pass; do not delete the only visible actor. All new NPCs must be native scene nodes.
- A few bespoke text callbacks (airport, hotel, taxi, cutscenes, grammar) and chapter-specific challenge flows still use their existing data formats. Consolidate into the common beat format when editing those stories, without changing pacing or answer acceptance. Existing one-shot grading paths still use the WordBook API without prompt IDs; migrate retries to prompt IDs. Some old chapter/object progress is stored in separate narrative save sections by design.
- Native scenes are authoritative and the editor generator is non-destructive. The older editor recipe files do not include all newly authored actors; restoring an absent scene from its old recipe requires reapplying NPC nodes from the committed scene. Do not regenerate an existing native scene to erase them.

## Validation

Run Godot import, tests/native_locations.gd, tests/npc_dialogue_tracking.gd and the existing Pudong/Shanghai/Suzhou/checkout/travel tests in separate disposable saves. Verify that moving an NPC moves its bubble and interaction, no double sprites, no stuck orange bubble, collision/foreground ordering, crowd path/visibility on reload, skipped optional encounters, and correct first-attempt stats. Godot was not run from the connector. Static catalogue IDs, scene metadata and references were checked; visual parity and parse/runtime behavior still require validation.
